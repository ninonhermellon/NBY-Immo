-- Dossier de l'employé, contrats, primes et salaires. Salaires et travaux deviennent des décaissements.

create table public.dossiers (
  id text primary key default gen_random_uuid()::text,
  employe_id text not null unique references public.employes(id) on delete cascade,
  naissance date check (naissance between '1900-01-01' and current_date), lieu_naissance text, nationalite text, adresse text,
  piece text, cnss text, situation text, enfants integer check (enfants >= 0),
  urgence_nom text, urgence_tel text,
  demo boolean not null default false, cree timestamp not null default now()
);
create table public.contrats (
  id text primary key default gen_random_uuid()::text,
  employe_id text not null references public.employes(id) on delete restrict,
  type text not null check (type in ('Stage','CDD','CDI')),
  poste text, debut date not null, fin date, rupture date,
  salaire bigint not null check (salaire >= 0), notes text,
  demo boolean not null default false, cree timestamp not null default now(),
  check (rupture >= debut)
);
-- Une prime court de son premier à son dernier mois ; sans dernier mois, elle dure autant que le contrat
create table public.primes (
  id text primary key default gen_random_uuid()::text,
  employe_id text not null references public.employes(id) on delete restrict,
  libelle text not null, montant bigint not null check (montant > 0),
  debut text not null check (debut ~ '^\d{4}-(0[1-9]|1[0-2])$'),
  fin text check (fin ~ '^\d{4}-(0[1-9]|1[0-2])$' and fin >= debut),
  demo boolean not null default false, cree timestamp not null default now()
);
create table public.pieces (
  id text primary key default gen_random_uuid()::text,
  employe_id text not null references public.employes(id) on delete restrict,
  nature text not null, nom text not null, fichier text not null unique, taille bigint,
  demo boolean not null default false, cree timestamp not null default now()
);
create index on public.contrats (employe_id); create index on public.primes (employe_id); create index on public.pieces (employe_id);

create function prive.verifie_contrat() returns trigger language plpgsql security definer set search_path = '' as $$
begin
  perform 1 from public.employes where id = new.employe_id for update;
  if new.type = 'CDI' then new.fin := null;
  elsif new.fin is null then raise exception 'Indiquez la date de fin de ce contrat.';
  elsif new.type = 'Stage' and new.fin < (new.debut + interval '2 months' - interval '1 day') then raise exception 'Un stage dure au minimum 2 mois.';
  elsif new.type = 'CDD' and new.fin < (new.debut + interval '1 year' - interval '1 day') then raise exception 'Un CDD dure au minimum 1 an.';
  end if;
  if exists (select 1 from public.contrats c where c.employe_id = new.employe_id and c.id <> new.id
      and daterange(c.debut, coalesce(c.rupture, c.fin), '[]') && daterange(new.debut, coalesce(new.rupture, new.fin), '[]')) then
    raise exception 'Cet employé a déjà un contrat sur cette période. Terminez-le d''abord.';
  end if;
  update public.employes set embauche = new.debut where id = new.employe_id and (embauche is null or embauche > new.debut);
  return new;
end $$;
create trigger verifie before insert or update on public.contrats for each row execute function prive.verifie_contrat();

/* Dépenses automatiques */
alter table public.mouvements
  add column employe_id text references public.employes(id) on delete restrict,
  add column travaux_id text unique references public.travaux(id) on delete cascade,
  add column beneficiaire text,
  add column detail jsonb;
alter table public.travaux add column mode text not null default 'Espèces' check (mode in ('Espèces','MTN MoMo','Airtel Money','Chèque','Virement bancaire'));
create index on public.mouvements (employe_id);
create unique index mouvements_salaire on public.mouvements (employe_id, mois) where categorie = 'Salaire';

create function prive.verifie_depense() returns trigger language plpgsql security definer set search_path = '' as $$
declare a text;
begin
  if new.categorie = 'Salaire' then
    if new.sens <> 'Décaissement' or new.employe_id is null or new.mois is null then raise exception 'Indiquez l''employé et le mois de ce salaire.'; end if;
    select nom, agence_id into new.beneficiaire, a from public.employes where id = new.employe_id;
    if a <> new.agence_id then raise exception 'Cet employé dépend d''une autre agence.'; end if;
  elsif new.employe_id is not null then raise exception 'Seul un salaire se rattache à un employé.';
  end if;
  -- Le montant d'une dépense de travaux se corrige sur les travaux eux-mêmes
  if tg_op = 'UPDATE' then new.travaux_id := old.travaux_id;
    if old.travaux_id is not null and pg_trigger_depth() = 1 then new.montant := old.montant; new.bien_id := old.bien_id; new.categorie := old.categorie; end if;
  elsif new.travaux_id is not null and pg_trigger_depth() = 1 then raise exception 'Cette dépense se crée depuis les travaux.';
  end if;
  return new;
end $$;
create trigger c_depense before insert or update on public.mouvements for each row execute function prive.verifie_depense();

-- Des travaux terminés, avec un coût, deviennent un décaissement ; il suit ensuite leurs corrections
create function prive.depense_travaux() returns trigger language plpgsql security definer set search_path = '' as $$
begin
  if new.statut = 'Terminé' and new.cout > 0 then
    update public.mouvements set montant = new.cout, libelle = new.titre, beneficiaire = new.prestataire, bien_id = new.bien_id,
      agence_id = (select agence_id from public.biens where id = new.bien_id), mode = case when old.mode is distinct from new.mode then new.mode else mode end where travaux_id = new.id;
    if not found then
      insert into public.mouvements (sens, agence_id, date, montant, mode, categorie, libelle, beneficiaire, bien_id, travaux_id, demo)
      select 'Décaissement', b.agence_id, coalesce(new.fin, current_date), new.cout, new.mode, 'Travaux', new.titre, new.prestataire, b.id, new.id, new.demo from public.biens b where b.id = new.bien_id;
    end if;
  else delete from public.mouvements where travaux_id = new.id;
  end if;
  return null;
end $$;
create trigger depense after insert or update on public.travaux for each row execute function prive.depense_travaux();
-- Supprimer la dépense seule laisserait des travaux terminés sans dépense
create function prive.garde_depense() returns trigger language plpgsql security definer set search_path = '' as $$
begin
  if old.travaux_id is not null and pg_trigger_depth() = 1 then raise exception 'Cette dépense vient de travaux terminés. Corrigez ou supprimez les travaux.'; end if;
  return old;
end $$;
create trigger garde before delete on public.mouvements for each row execute function prive.garde_depense();

-- Le profil rempli par l'employé complète son dossier
create function prive.profil_dossier() returns trigger language plpgsql security definer set search_path = '' as $$
begin
  insert into public.dossiers as d (employe_id, naissance, lieu_naissance, nationalite, adresse)
  select id, new.naissance, new.lieu_naissance, new.nationalite, new.adresse from public.employes where user_id = new.user_id
  on conflict (employe_id) do update set naissance = coalesce(excluded.naissance, d.naissance), lieu_naissance = coalesce(excluded.lieu_naissance, d.lieu_naissance),
    nationalite = coalesce(excluded.nationalite, d.nationalite), adresse = coalesce(excluded.adresse, d.adresse);
  return new;
end $$;
create trigger dossier after update on public.profils for each row execute function prive.profil_dossier();

/* Accès : la paie est réservée à qui en a le droit ; chacun voit son propre contrat et ses salaires */
create function prive.employes_agence() returns setof text language sql stable security definer set search_path = '' as
$$ select id from public.employes where prive.est_membre() and (prive.est_responsable() or agence_id = prive.mon_agence()) $$;
do $$ declare t text; begin
  foreach t in array array['dossiers','contrats','primes','pieces'] loop
    execute format('alter table public.%I enable row level security', t);
    execute format('revoke all on public.%I from anon, authenticated', t);
    execute format('grant select, insert, update, delete on public.%I to authenticated', t);
    execute format('grant all on public.%I to service_role', t);
    execute format('alter publication supabase_realtime add table public.%I', t);
    execute format('create policy "lire" on public.%I for select to authenticated using (((select prive.droit(''paie'',''l'')) and employe_id in (select prive.employes_agence())) or ((select prive.est_membre()) and employe_id = (select prive.mon_employe())))', t);
    execute format('create policy "créer" on public.%I for insert to authenticated with check ((select prive.droit(''paie'',''c'')) and employe_id in (select prive.employes_agence()))', t);
    execute format('create policy "modifier" on public.%I for update to authenticated using ((select prive.droit(''paie'',''m'')) and employe_id in (select prive.employes_agence())) with check (employe_id in (select prive.employes_agence()))', t);
    execute format('create policy "supprimer" on public.%I for delete to authenticated using ((select prive.droit(''paie'',''s'')) and employe_id in (select prive.employes_agence()))', t);
  end loop;
end $$;
revoke update on public.pieces from authenticated;
create policy "lire son salaire" on public.mouvements for select to authenticated using (categorie = 'Salaire' and (select prive.est_membre()) and employe_id = (select prive.mon_employe()));

drop policy "documents : lecture selon les droits" on storage.objects;
drop policy "documents : suppression selon les droits" on storage.objects;
create policy "documents : lecture selon les droits" on storage.objects for select to authenticated using (bucket_id = 'documents'
  and (owner_id = (select auth.uid())::text or name in (select fichier from public.documents) or name in (select fichier from public.pieces)));
create policy "documents : suppression selon les droits" on storage.objects for delete to authenticated using (bucket_id = 'documents'
  and (owner_id = (select auth.uid())::text or ((select prive.droit('biens','m')) and name in (select fichier from public.documents)) or ((select prive.droit('paie','s')) and name in (select fichier from public.pieces))));

revoke all on function prive.verifie_contrat(), prive.verifie_depense(), prive.depense_travaux(), prive.garde_depense(), prive.profil_dossier(), prive.employes_agence() from public;
grant execute on function prive.employes_agence() to authenticated;

-- Le lien entre une fiche employé et un compte ouvre la lecture du salaire : seule la direction peut le changer à la main
create function prive.protege_lien() returns trigger language plpgsql security definer set search_path = '' as $$
begin
  if auth.uid() is not null and pg_trigger_depth() = 1 and not prive.est_responsable() then
    if tg_op = 'UPDATE' then new.user_id := old.user_id; else new.user_id := null; end if;
  end if;
  return new;
end $$;
create trigger c_lien before insert or update on public.employes for each row execute function prive.protege_lien();
revoke all on function prive.protege_lien() from public;

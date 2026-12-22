-- Ressources humaines : carrières, congés, présences, évaluations, formations, discipline, matériel, recrutement, avances et retenues.

/* ---------- 1. Un droit de plus : « rh ». Les salaires, contrats et carrières restent sous « paie ». ---------- */
create or replace function prive.droits_defaut(r text) returns jsonb language sql immutable set search_path = '' as $$
select case r
  when 'gestionnaire' then '{"biens":"lcms","clients":"lcms","locations":"lcms","visites":"lcms","messages":"lcms","ventes":"lcms","plaintes":"lcms","travaux":"lcms","employes":"lcm","factures":"l","rh":"lcm"}'
  when 'agent' then '{"biens":"lm","clients":"lcm","locations":"lcm","visites":"lcms","messages":"lcms","ventes":"lc","plaintes":"lcm","travaux":"lcm","employes":"l","factures":"l"}'
  when 'comptable' then '{"biens":"l","clients":"lcm","locations":"l","ventes":"lcms","travaux":"l","employes":"l","paie":"lcms","factures":"lcms","finances":"lcms"}'
  when 'caissier' then '{"biens":"l","clients":"lc","locations":"l","employes":"l","paie":"l","factures":"lcms","finances":"lcms"}'
  else '{}' end::jsonb $$;
update public.membres set droits = droits || '{"rh":"lcm"}' where role = 'gestionnaire' and not droits ? 'rh';

alter table public.reglages add column conges_an numeric not null default 26 check (conges_an between 0 and 60);
-- Jours non pris l'année d'avant : ils ne comptent que pour l'année où ils sont saisis
alter table public.dossiers add column report_conges numeric check (report_conges between 0 and 120), add column report_annee integer;
create function prive.annee_report() returns trigger language plpgsql set search_path = '' as $$
begin
  if tg_op = 'INSERT' or new.report_conges is distinct from old.report_conges then new.report_annee := case when new.report_conges is null then null else extract(year from current_date) end;
  else new.report_annee := old.report_annee; end if;
  return new;
end $$;
create trigger report before insert or update on public.dossiers for each row execute function prive.annee_report();
-- Une retenue se déduit du salaire chaque mois : cotisation, impôt, remboursement
alter table public.primes add column retenue boolean not null default false;

/* ---------- 2. Tables ---------- */
create table public.carrieres (
  id text primary key default gen_random_uuid()::text,
  employe_id text not null references public.employes(id) on delete restrict,
  type text not null check (type in ('Promotion','Changement de poste','Augmentation','Mutation','Départ')),
  date date not null, poste text, agence_id text references public.agences(id) on delete restrict, salaire bigint check (salaire > 0), motif text,
  ancien_poste text, ancienne_agence text references public.agences(id) on delete set null, applique boolean not null default false,
  demo boolean not null default false, cree timestamp not null default now(),
  check (type not in ('Promotion','Changement de poste') or poste is not null),
  check (type <> 'Augmentation' or salaire is not null), check (type <> 'Mutation' or agence_id is not null)
);
create table public.conges (
  id text primary key default gen_random_uuid()::text,
  employe_id text not null references public.employes(id) on delete restrict,
  type text not null check (type in ('Congé annuel','Maladie','Maternité','Paternité','Événement familial','Sans solde','Absence justifiée','Absence injustifiée')),
  debut date not null, fin date not null, jours numeric check (jours >= 0), motif text,
  statut text not null default 'Demandé' check (statut in ('Demandé','Approuvé','Refusé','Annulé')), reponse text, decide_par text, decide_le date,
  demo boolean not null default false, cree timestamp not null default now(), check (fin >= debut and fin < debut + 730)
);
create table public.presences (
  id text primary key default gen_random_uuid()::text,
  employe_id text not null references public.employes(id) on delete restrict,
  date date not null, statut text not null check (statut in ('Présent','En retard','Absent','En mission','À distance')),
  arrivee time, depart time, note text,
  demo boolean not null default false, cree timestamp not null default now(), unique (employe_id, date), check (depart > arrivee)
);
create table public.evaluations (
  id text primary key default gen_random_uuid()::text,
  employe_id text not null references public.employes(id) on delete restrict,
  type text not null check (type in ('Période d''essai','Semestrielle','Annuelle')), date date not null, prochaine date,
  qualite integer check (qualite between 1 and 5), objectifs integer check (objectifs between 1 and 5), ponctualite integer check (ponctualite between 1 and 5),
  relation integer check (relation between 1 and 5), equipe integer check (equipe between 1 and 5), forts text, axes text, suite text,
  demo boolean not null default false, cree timestamp not null default now()
);
create table public.formations (
  id text primary key default gen_random_uuid()::text,
  employe_id text not null references public.employes(id) on delete restrict,
  titre text not null, organisme text, debut date not null, fin date, cout bigint check (cout >= 0),
  statut text not null default 'Prévue' check (statut in ('Prévue','En cours','Terminée','Annulée')), resultat text,
  demo boolean not null default false, cree timestamp not null default now(), check (fin >= debut)
);
create table public.sanctions (
  id text primary key default gen_random_uuid()::text,
  employe_id text not null references public.employes(id) on delete restrict,
  type text not null check (type in ('Félicitations','Rappel à l''ordre','Avertissement','Blâme','Mise à pied')), date date not null,
  motif text not null, jours integer check (jours > 0), suite text,
  demo boolean not null default false, cree timestamp not null default now()
);
create table public.equipements (
  id text primary key default gen_random_uuid()::text,
  employe_id text not null references public.employes(id) on delete restrict,
  designation text not null, numero text, remis date not null, rendu date, etat text,
  demo boolean not null default false, cree timestamp not null default now(), check (rendu >= remis)
);
create table public.postes (
  id text primary key default gen_random_uuid()::text,
  titre text not null, agence_id text not null references public.agences(id) on delete restrict,
  contrat text not null check (contrat in ('Stage','CDD','CDI')), places integer not null default 1 check (places > 0), limite date, description text,
  statut text not null default 'Ouvert' check (statut in ('Ouvert','Pourvu','Fermé')),
  demo boolean not null default false, cree timestamp not null default now()
);
create table public.candidats (
  id text primary key default gen_random_uuid()::text,
  nom text not null, tel text, email text, poste_id text references public.postes(id) on delete restrict, agence_id text not null references public.agences(id) on delete restrict,
  etape text not null default 'Reçue' check (etape in ('Reçue','Présélection','Entretien','Retenue','Embauché','Refusée')),
  entretien date, source text, note integer check (note between 1 and 5), notes text, fichier text unique, employe_id text references public.employes(id) on delete set null,
  demo boolean not null default false, cree timestamp not null default now()
);
create table public.avances (
  id text primary key default gen_random_uuid()::text,
  employe_id text not null references public.employes(id) on delete restrict,
  date date not null, montant bigint not null check (montant > 0), mois text not null check (mois ~ '^\d{4}-(0[1-9]|1[0-2])$'),
  mode text not null default 'Espèces' check (mode in ('Espèces','MTN MoMo','Airtel Money','Chèque','Virement bancaire')), motif text,
  demo boolean not null default false, cree timestamp not null default now()
);
create index on public.carrieres (employe_id); create index on public.carrieres (agence_id); create index on public.carrieres (ancienne_agence);
create index on public.conges (employe_id); create index on public.evaluations (employe_id); create index on public.formations (employe_id);
create index on public.sanctions (employe_id); create index on public.equipements (employe_id); create index on public.avances (employe_id);
create index on public.postes (agence_id); create index on public.candidats (poste_id); create index on public.candidats (agence_id); create index on public.candidats (employe_id);

/* ---------- 3. Règles ---------- */
-- Un changement de carrière met à jour la fiche de l'employé le jour venu
create function prive.applique_carriere() returns trigger language plpgsql security definer set search_path = '' as $$
declare e public.employes;
begin
  if tg_op = 'UPDATE' and old.applique then
    if (new.employe_id, new.type, new.date) is distinct from (old.employe_id, old.type, old.date) or new.poste is distinct from old.poste or new.agence_id is distinct from old.agence_id then
      raise exception 'Ce changement est déjà appliqué. Supprimez-le puis enregistrez le bon.'; end if;
    new.applique := true; new.ancien_poste := old.ancien_poste; new.ancienne_agence := old.ancienne_agence; return new;
  end if;
  select * into e from public.employes where id = new.employe_id for update;
  if new.agence_id is distinct from e.agence_id and new.agence_id is not null and auth.uid() is not null and not prive.est_responsable() then raise exception 'Seule la direction peut changer un employé d''agence.'; end if;
  new.ancien_poste := e.fonction; new.ancienne_agence := e.agence_id; new.applique := new.date <= current_date;
  if new.applique then
    update public.employes set fonction = coalesce(new.poste, fonction), agence_id = coalesce(new.agence_id, agence_id), statut = case when new.type = 'Départ' then 'Inactif' else statut end where id = e.id;
    if new.agence_id is not null and e.user_id is not null then update public.membres set agence_id = new.agence_id where user_id = e.user_id; end if;
    if new.type = 'Départ' then update public.contrats set rupture = new.date where employe_id = e.id and debut <= new.date and rupture is null and (fin is null or fin > new.date); end if;
  end if;
  return new;
end $$;
create trigger applique before insert or update on public.carrieres for each row execute function prive.applique_carriere();
-- Supprimer le dernier changement remet la fiche comme avant
create function prive.annule_carriere() returns trigger language plpgsql security definer set search_path = '' as $$
declare u uuid;
begin
  if old.applique then
    if exists (select 1 from public.carrieres where employe_id = old.employe_id and applique and id <> old.id and (date, cree) > (old.date, old.cree)) and not old.demo then raise exception 'Supprimez d''abord les changements plus récents de cet employé.'; end if;
    if old.agence_id is distinct from old.ancienne_agence and old.agence_id is not null and auth.uid() is not null and not prive.est_responsable() then raise exception 'Seule la direction peut changer un employé d''agence.'; end if;
    update public.employes set fonction = case when old.poste is not null and fonction = old.poste then coalesce(old.ancien_poste, fonction) else fonction end,
      agence_id = case when old.agence_id is not null then coalesce(old.ancienne_agence, agence_id) else agence_id end, statut = case when old.type = 'Départ' then 'Actif' else statut end where id = old.employe_id returning user_id into u;
    if old.agence_id is not null and old.ancienne_agence is not null and u is not null then update public.membres set agence_id = old.ancienne_agence where user_id = u; end if;
    if old.type = 'Départ' then update public.contrats set rupture = null where employe_id = old.employe_id and rupture = old.date; end if;
  end if;
  return old;
end $$;
create trigger annule before delete on public.carrieres for each row execute function prive.annule_carriere();

-- Jours ouvrables : du lundi au samedi
create function prive.jours_ouvrables(d date, f date) returns integer language sql immutable set search_path = '' as
$$ select count(*)::int from generate_series(d::timestamp, f::timestamp, interval '1 day') j where extract(isodow from j) < 7 $$;
create function prive.verifie_conge() returns trigger language plpgsql security definer set search_path = '' as $$
declare decideur boolean := auth.uid() is null or prive.est_responsable() or (prive.droit('rh','m') and new.employe_id is distinct from prive.mon_employe());
begin
  perform 1 from public.employes where id = new.employe_id for update;
  if not decideur then
    if tg_op = 'INSERT' then new.statut := 'Demandé'; new.jours := null; new.reponse := null; new.decide_par := null; new.decide_le := null;
    elsif new.statut = 'Annulé' then new := jsonb_populate_record(old, '{"statut":"Annulé"}'); return new;
    else raise exception 'Seul un responsable peut répondre à cette demande.'; end if;
  end if;
  if new.jours is null or (tg_op = 'UPDATE' and (new.debut, new.fin) is distinct from (old.debut, old.fin) and new.jours is not distinct from old.jours) then new.jours := prive.jours_ouvrables(new.debut, new.fin); end if;
  if new.statut in ('Demandé','Approuvé') and exists (select 1 from public.conges c where c.employe_id = new.employe_id and c.id <> new.id and c.statut in ('Demandé','Approuvé')
      and daterange(c.debut, c.fin, '[]') && daterange(new.debut, new.fin, '[]')) then raise exception 'Une absence est déjà enregistrée sur ces dates.'; end if;
  if tg_op = 'INSERT' and new.statut in ('Approuvé','Refusé') or tg_op = 'UPDATE' and new.statut is distinct from old.statut then
    if new.statut in ('Approuvé','Refusé') then new.decide_par := (select nom from public.membres where user_id = auth.uid()); new.decide_le := current_date; else new.decide_par := null; new.decide_le := null; end if;
  end if;
  return new;
end $$;
create trigger verifie before insert or update on public.conges for each row execute function prive.verifie_conge();

-- Une avance sort de la caisse le jour même et se déduit du salaire du mois choisi
alter table public.mouvements add column avance_id text unique references public.avances(id) on delete cascade;
create function prive.verifie_avance() returns trigger language plpgsql security definer set search_path = '' as $$
declare a public.avances := case when tg_op = 'DELETE' then old else new end;
begin
  perform 1 from public.employes where id = a.employe_id for update;
  if (tg_op = 'INSERT' or not a.demo) and exists (select 1 from public.mouvements where categorie = 'Salaire' and employe_id = a.employe_id and mois = a.mois) then raise exception 'Le salaire de ce mois est déjà payé.'; end if;
  return a;
end $$;
create trigger verifie before insert or delete on public.avances for each row execute function prive.verifie_avance();
create function prive.depense_avance() returns trigger language plpgsql security definer set search_path = '' as $$
begin
  insert into public.mouvements (sens, agence_id, date, montant, mode, categorie, libelle, employe_id, mois, avance_id, demo)
  select 'Décaissement', e.agence_id, new.date, new.montant, new.mode, 'Avance sur salaire', 'Avance sur salaire : ' || e.nom, e.id, new.mois, new.id, new.demo from public.employes e where e.id = new.employe_id;
  return null;
end $$;
create trigger depense after insert on public.avances for each row execute function prive.depense_avance();
create or replace function prive.verifie_depense() returns trigger language plpgsql security definer set search_path = '' as $$
declare a text;
begin
  if new.categorie in ('Salaire','Commission agent','Avance sur salaire') then
    if new.sens <> 'Décaissement' or new.employe_id is null or (new.categorie = 'Salaire' and new.mois is null) then raise exception 'Indiquez l''employé et le mois de ce salaire.'; end if;
    if new.categorie = 'Commission agent' and new.vente_id is null then raise exception 'Une commission se paie depuis la page Ventes.'; end if;
    if new.categorie = 'Avance sur salaire' and new.avance_id is null then raise exception 'Une avance s''enregistre depuis Ressources humaines.'; end if;
    select nom, agence_id into new.beneficiaire, a from public.employes where id = new.employe_id;
    if a <> new.agence_id and new.categorie = 'Salaire' and (tg_op = 'INSERT' or new.agence_id is distinct from old.agence_id or new.employe_id is distinct from old.employe_id) then raise exception 'Cet employé dépend d''une autre agence.'; end if;
  elsif new.employe_id is not null then raise exception 'Seul un salaire se rattache à un employé.';
  end if;
  -- Le montant d'une dépense automatique se corrige là d'où elle vient
  if tg_op = 'UPDATE' then new.travaux_id := old.travaux_id; new.vente_id := old.vente_id; new.avance_id := old.avance_id;
    if (old.travaux_id is not null or old.vente_id is not null or old.avance_id is not null) and pg_trigger_depth() = 1 then new.montant := old.montant; new.bien_id := old.bien_id; new.categorie := old.categorie; new.employe_id := old.employe_id; end if;
  elsif new.travaux_id is not null and pg_trigger_depth() = 1 then raise exception 'Cette dépense se crée depuis les travaux.';
  elsif new.vente_id is not null and pg_trigger_depth() = 1 then raise exception 'Une commission se paie depuis la page Ventes.';
  elsif new.avance_id is not null and pg_trigger_depth() = 1 then raise exception 'Une avance s''enregistre depuis Ressources humaines.';
  end if;
  return new;
end $$;
create or replace function prive.garde_depense() returns trigger language plpgsql security definer set search_path = '' as $$
begin
  if old.travaux_id is not null and pg_trigger_depth() = 1 then raise exception 'Cette dépense vient de travaux terminés. Corrigez ou supprimez les travaux.'; end if;
  if old.vente_id is not null and pg_trigger_depth() = 1 then raise exception 'Cette dépense est une commission payée. Annulez son paiement dans Ventes.'; end if;
  if old.avance_id is not null and not old.demo and pg_trigger_depth() = 1 then raise exception 'Cette dépense est une avance sur salaire. Supprimez l''avance dans Ressources humaines.'; end if;
  return old;
end $$;

-- L'agence d'un poste ou d'un candidat
create function prive.agence_recrutement() returns trigger language plpgsql security definer set search_path = '' as $$
begin
  if tg_table_name = 'candidats' then
    if new.poste_id is not null then new.agence_id := (select agence_id from public.postes where id = new.poste_id); end if;
  end if;
  new.agence_id := coalesce(new.agence_id, prive.mon_agence(), 'principale'); return new;
end $$;
create trigger agence before insert or update on public.postes for each row execute function prive.agence_recrutement();
create trigger agence before insert or update on public.candidats for each row execute function prive.agence_recrutement();

/* ---------- 4. Accès ---------- */
-- Sauf la direction, personne n'écrit dans son propre dossier ; un congé se demande, puis un responsable répond
do $$ declare t text; m text; lire text; autre text; begin
  foreach t in array array['carrieres','conges','presences','evaluations','formations','sanctions','equipements','avances','postes','candidats'] loop
    execute format('alter table public.%I enable row level security', t);
    execute format('revoke all on public.%I from anon, authenticated', t);
    execute format('grant select, insert, update, delete on public.%I to authenticated', t);
    execute format('grant all on public.%I to service_role', t);
    execute format('alter publication supabase_realtime add table public.%I', t);
  end loop;
  foreach t in array array['carrieres','conges','presences','evaluations','formations','sanctions','equipements'] loop
    m := case t when 'carrieres' then 'paie' else 'rh' end;
    lire := case when t in ('conges','presences') then '((select prive.droit(''rh'',''l'')) or (select prive.droit(''paie'',''l'')))' else format('(select prive.droit(%L,''l''))', m) end;
    autre := 'employe_id in (select prive.employes_agence()) and ((select prive.est_responsable()) or employe_id is distinct from (select prive.mon_employe()))';
    execute format('create policy "lire" on public.%I for select to authenticated using ((%s and employe_id in (select prive.employes_agence())) or ((select prive.est_membre()) and employe_id = (select prive.mon_employe())))', t, lire);
    execute format('create policy "créer" on public.%I for insert to authenticated with check ((select prive.droit(%L,''c'')) and %s)', t, m, autre);
    execute format('create policy "modifier" on public.%1$I for update to authenticated using ((select prive.droit(%2$L,''m'')) and %3$s) with check (%3$s)', t, m, autre);
    execute format('create policy "supprimer" on public.%I for delete to authenticated using ((select prive.droit(%L,''s'')) and %s)', t, m, autre);
  end loop;
  foreach t in array array['postes','candidats'] loop
    execute format('create policy "lire" on public.%I for select to authenticated using ((select prive.droit(''rh'',''l'')) and ((select prive.est_responsable()) or agence_id = (select prive.mon_agence())))', t);
    execute format('create policy "créer" on public.%I for insert to authenticated with check ((select prive.droit(''rh'',''c'')) and ((select prive.est_responsable()) or agence_id = (select prive.mon_agence())))', t);
    execute format('create policy "modifier" on public.%I for update to authenticated using ((select prive.droit(''rh'',''m'')) and ((select prive.est_responsable()) or agence_id = (select prive.mon_agence()))) with check ((select prive.est_responsable()) or agence_id = (select prive.mon_agence()))', t);
    execute format('create policy "supprimer" on public.%I for delete to authenticated using ((select prive.droit(''rh'',''s'')) and ((select prive.est_responsable()) or agence_id = (select prive.mon_agence())))', t);
  end loop;
end $$;
create policy "demander pour soi" on public.conges for insert to authenticated with check ((select prive.est_membre()) and employe_id = (select prive.mon_employe()) and statut = 'Demandé');
create policy "annuler sa demande" on public.conges for update to authenticated using ((select prive.est_membre()) and employe_id = (select prive.mon_employe()) and statut = 'Demandé') with check (employe_id = (select prive.mon_employe()) and statut = 'Annulé');
create policy "lire" on public.avances for select to authenticated using (((select prive.droit('paie','l')) and employe_id in (select prive.employes_agence())) or ((select prive.est_membre()) and employe_id = (select prive.mon_employe())));
create policy "créer" on public.avances for insert to authenticated with check ((select prive.droit('finances','c')) and (select prive.droit('paie','l')) and employe_id in (select prive.employes_agence()));
create policy "supprimer" on public.avances for delete to authenticated using ((select prive.droit('finances','s')) and employe_id in (select prive.employes_agence()));
revoke update on public.avances from authenticated;

-- Le CV d'un candidat suit les droits de sa fiche
drop policy "documents : lecture selon les droits" on storage.objects;
drop policy "documents : suppression selon les droits" on storage.objects;
create policy "documents : lecture selon les droits" on storage.objects for select to authenticated using (bucket_id = 'documents'
  and (owner_id = (select auth.uid())::text or name in (select fichier from public.documents) or name in (select fichier from public.pieces) or name in (select fichier from public.candidats where fichier is not null)));
create policy "documents : suppression selon les droits" on storage.objects for delete to authenticated using (bucket_id = 'documents'
  and (owner_id = (select auth.uid())::text or ((select prive.droit('biens','m')) and name in (select fichier from public.documents)) or ((select prive.droit('paie','s')) and name in (select fichier from public.pieces))
    or ((select prive.droit('rh','m')) and name in (select fichier from public.candidats where fichier is not null))));

/* ---------- 5. Dossier complet en une fois : fiche, identité et contrat. Tout passe, ou rien. ---------- */
create function public.creer_dossier(p jsonb) returns text language plpgsql security invoker set search_path = '' as $$
declare i text := gen_random_uuid()::text; f jsonb := jsonb_strip_nulls(p -> 'employe'); d jsonb := jsonb_strip_nulls(p -> 'dossier'); c jsonb := jsonb_strip_nulls(p -> 'contrat');
begin
  if not prive.droit('employes','c') or not prive.droit('paie','c') then raise exception 'Vous n''avez pas le droit de créer un dossier d''employé.'; end if;
  insert into public.employes (id, nom, fonction, tel, email, embauche, statut, agence_id)
  values (i, f ->> 'nom', coalesce(f ->> 'fonction', 'Agent immobilier'), f ->> 'tel', f ->> 'email', coalesce((f ->> 'embauche')::date, (c ->> 'debut')::date), 'Actif', coalesce(f ->> 'agence_id', prive.mon_agence()));
  insert into public.dossiers (employe_id, naissance, lieu_naissance, nationalite, adresse, piece, cnss, situation, enfants, urgence_nom, urgence_tel)
  values (i, (d ->> 'naissance')::date, d ->> 'lieu_naissance', d ->> 'nationalite', d ->> 'adresse', d ->> 'piece', d ->> 'cnss', d ->> 'situation', (d ->> 'enfants')::int, d ->> 'urgence_nom', d ->> 'urgence_tel');
  if c is not null and c ? 'type' then
    insert into public.contrats (employe_id, type, poste, debut, fin, salaire) values (i, c ->> 'type', coalesce(f ->> 'fonction', 'Agent immobilier'), (c ->> 'debut')::date, (c ->> 'fin')::date, (c ->> 'salaire')::bigint);
  end if;
  if p ->> 'candidat' is not null then update public.candidats set etape = 'Embauché', employe_id = i where id = p ->> 'candidat'; end if;
  return i;
end $$;
revoke all on function public.creer_dossier(jsonb) from public, anon;
grant execute on function public.creer_dossier(jsonb) to authenticated;

revoke all on function prive.annee_report(), prive.applique_carriere(), prive.annule_carriere(), prive.jours_ouvrables(date, date), prive.verifie_conge(), prive.verifie_avance(), prive.depense_avance(), prive.agence_recrutement() from public;

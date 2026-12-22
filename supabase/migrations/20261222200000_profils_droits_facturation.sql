-- Agences, profils, droits par utilisateur, espace client, plaintes, travaux, factures et caisse.

/* ---------- 1. Agences ---------- */
create table public.agences (
  id text primary key default gen_random_uuid()::text,
  nom text not null, adresse text, ville text, tel text, email text,
  cree timestamp not null default now()
);
insert into public.agences (id, nom, ville, tel, email)
select 'principale', 'Agence de ' || coalesce(nullif(ville, ''), 'Brazzaville'), ville, tel, email from public.reglages;

/* ---------- 2. Comptes : un employé ou un client ---------- */
alter table public.membres
  add column agence_id text references public.agences(id) on delete restrict,
  add column client_id text unique references public.clients(id) on delete restrict,
  add column portee text not null default 'agence' check (portee in ('agence','affectes')),
  add column droits jsonb not null default '{}',
  add column actif boolean not null default true,
  add column photo text;
alter table public.membres drop constraint membres_role_check;
alter table public.membres add constraint membres_role_check
  check (role in ('responsable','dg','administrateur','gestionnaire','comptable','caissier','agent','client'));
alter table public.membres add constraint membres_client_check check ((role = 'client') = (client_id is not null));
update public.membres set agence_id = 'principale';

-- Droits de départ : l lire, c créer, m modifier, s supprimer
create function prive.droits_defaut(r text) returns jsonb language sql immutable set search_path = '' as $$
select case r
  when 'gestionnaire' then '{"biens":"lcms","clients":"lcms","locations":"lcms","visites":"lcms","messages":"lcms","ventes":"lcms","plaintes":"lcms","travaux":"lcms","employes":"lcm","factures":"l"}'
  when 'agent' then '{"biens":"lm","clients":"lcm","locations":"lcm","visites":"lcms","messages":"lcms","ventes":"lc","plaintes":"lcm","travaux":"lcm","employes":"l","factures":"l"}'
  when 'comptable' then '{"biens":"l","clients":"lcm","locations":"l","ventes":"lcms","travaux":"l","employes":"l","paie":"lcms","factures":"lcms","finances":"lcms"}'
  when 'caissier' then '{"biens":"l","clients":"lc","locations":"l","employes":"l","paie":"l","factures":"lcms","finances":"lcms"}'
  else '{}' end::jsonb $$;
update public.membres set droits = prive.droits_defaut(role), portee = case role when 'agent' then 'affectes' else 'agence' end;

create or replace function prive.est_membre() returns boolean language sql stable security definer set search_path = '' as
$$ select exists (select 1 from public.membres where user_id = (select auth.uid()) and actif and role <> 'client') $$;
create or replace function prive.est_responsable() returns boolean language sql stable security definer set search_path = '' as
$$ select exists (select 1 from public.membres where user_id = (select auth.uid()) and actif and role in ('responsable','dg')) $$;
create or replace function prive.est_gestion() returns boolean language sql stable security definer set search_path = '' as
$$ select exists (select 1 from public.membres where user_id = (select auth.uid()) and actif and role in ('responsable','dg','administrateur','gestionnaire')) $$;
create function prive.mon_agence() returns text language sql stable security definer set search_path = '' as
$$ select agence_id from public.membres where user_id = (select auth.uid()) and actif and role <> 'client' $$;
create function prive.mon_employe() returns text language sql stable security definer set search_path = '' as
$$ select id from public.employes where user_id = (select auth.uid()) $$;
-- Voit toute son agence, ou seulement les biens qui lui sont affectés
create function prive.toute_agence() returns boolean language sql stable security definer set search_path = '' as
$$ select exists (select 1 from public.membres where user_id = (select auth.uid()) and actif
     and (role in ('responsable','dg','administrateur') or (role <> 'client' and portee = 'agence'))) $$;
-- Factures et caisse : seuls le comptable, le caissier et la direction peuvent écrire, quels que soient les droits donnés
create function prive.droit(module text, action text) returns boolean language sql stable security definer set search_path = '' as $$
select exists (select 1 from public.membres m where m.user_id = (select auth.uid()) and m.actif and (
  m.role in ('responsable','dg')
  or (m.role <> 'client' and (module not in ('factures','finances') or action = 'l' or m.role in ('comptable','caissier'))
      and (m.role = 'administrateur' or strpos(coalesce(m.droits ->> module, ''), action) > 0)))) $$;

/* ---------- 3. Rattachement des fiches ---------- */
do $$ declare t text; begin
  foreach t in array array['biens','clients','visites','ventes','messages','employes'] loop
    execute format('alter table public.%I add column agence_id text references public.agences(id) on delete restrict', t);
    execute format('update public.%I set agence_id = ''principale''', t);
    execute format('alter table public.%I alter column agence_id set not null', t);
    execute format('alter table public.%I add column cree_par uuid references auth.users(id) on delete set null', t);
    execute format('create index on public.%I (agence_id)', t);
  end loop;
  foreach t in array array['clients','visites','ventes','locations'] loop
    execute format('alter table public.%I add column employe_id text references public.employes(id) on delete set null', t);
    execute format('update public.%I x set employe_id = (select min(e.id) from public.employes e where e.nom = x.agent having count(*) = 1)', t);
    execute format('create index on public.%I (employe_id)', t);
  end loop;
end $$;
alter table public.employes add column photo text;
alter table public.clients add column photo text;
alter table public.locations add column cree_par uuid references auth.users(id) on delete set null,
  -- Le cahier de loyer commence à ce mois ; le loyer est dû le jour d'échéance
  add column suivi date not null default date_trunc('month', now())::date,
  add column echeance smallint not null default 5 check (echeance between 1 and 28);

create function prive.tampon() returns trigger language plpgsql security definer set search_path = '' as $$
declare j jsonb := to_jsonb(new); a text;
begin
  if tg_op = 'UPDATE' then new.cree_par := old.cree_par;
  elsif auth.uid() is not null then new.cree_par := auth.uid(); end if;
  if j ? 'agence_id' then if new.agence_id is null then
    if j ->> 'bien_id' is not null then select agence_id into a from public.biens where id = j ->> 'bien_id'; end if;
    if a is null and tg_table_name = 'messages' then select agence_id into a from public.clients where id = j ->> 'client_id'; end if;
    new.agence_id := coalesce(a, prive.mon_agence(), 'principale');
  end if; end if;
  return new;
end $$;
-- Le nom d'agent saisi est relié à l'employé, pour que ses droits ne dépendent pas d'un simple texte
create function prive.renomme_agent() returns trigger language plpgsql security definer set search_path = '' as $$
declare t text;
begin
  foreach t in array array['clients','visites','ventes','locations'] loop
    execute format('update public.%I set agent = $1 where employe_id = $2', t) using new.nom, new.id;
  end loop;
  return new;
end $$;
-- Pendant un renommage, l'employé déjà relié est conservé
create function prive.relie_agent() returns trigger language plpgsql security definer set search_path = '' as $$
begin
  if tg_op = 'UPDATE' and (new.agent is not distinct from old.agent
      or exists (select 1 from public.employes where id = old.employe_id and nom = new.agent)) then
    new.employe_id := old.employe_id;
  else
    new.employe_id := (select min(id) from public.employes where nom = new.agent having count(*) = 1);
  end if;
  return new;
end $$;
do $$ declare t text; begin
  foreach t in array array['biens','clients','visites','ventes','messages','employes','locations'] loop
    execute format('create trigger a_tampon before insert or update on public.%I for each row execute function prive.tampon()', t);
  end loop;
  foreach t in array array['clients','visites','ventes','locations'] loop
    execute format('create trigger b_agent before insert or update on public.%I for each row execute function prive.relie_agent()', t);
  end loop;
end $$;
create trigger renomme after update of nom on public.employes for each row when (old.nom is distinct from new.nom) execute function prive.renomme_agent();

create function prive.mes_biens() returns setof text language sql stable security definer set search_path = '' as $$
select b.id from public.biens b where prive.est_membre() and (prive.est_responsable() or (b.agence_id = prive.mon_agence()
  and (prive.toute_agence() or b.cree_par = (select auth.uid())
    or exists (select 1 from public.affectations a where a.bien_id = b.id and a.employe_id = prive.mon_employe())))) $$;
create function prive.mes_clients() returns setof text language sql stable security definer set search_path = '' as $$
with b as (select prive.mes_biens() id)
select proprietaire_id from public.biens where id in (select id from b)
union select client_id from public.locations where bien_id in (select id from b)
union select id from public.clients where bien_id in (select id from b) $$;

/* ---------- 4. Profils ---------- */
create table public.profils (
  user_id uuid primary key references public.membres(user_id) on delete cascade,
  prenom text not null default '', nom text not null default '',
  naissance date check (naissance between '1900-01-01' and current_date), lieu_naissance text, nationalite text, adresse text,
  tel text, tel2 text, whatsapp text, whatsapp2 text, email text, email_pro text, photo text,
  check (photo is null or photo ~ ('^' || user_id::text || '/[0-9a-f-]{36}\.jpg$')),
  check (length(prenom || nom) between 1 and 160)
);
insert into public.profils (user_id, prenom, nom, email)
select user_id, split_part(nom, ' ', 1), trim(substr(nom, length(split_part(nom, ' ', 1)) + 1)), email from public.membres;

create function prive.profil_partage() returns trigger language plpgsql security definer set search_path = '' as $$
declare n text := trim(new.prenom || ' ' || new.nom);
begin
  update public.membres set nom = n, photo = new.photo where user_id = new.user_id;
  update public.employes set nom = n, photo = new.photo, tel = coalesce(new.tel, tel), email = coalesce(new.email_pro, new.email, email) where user_id = new.user_id;
  update public.clients set nom = n, photo = new.photo, tel = coalesce(new.tel, tel), email = coalesce(new.email, email), adresse = coalesce(new.adresse, adresse)
    where id = (select client_id from public.membres where user_id = new.user_id);
  return new;
end $$;
create trigger partage after update on public.profils for each row execute function prive.profil_partage();

create or replace function prive.employe_du_membre() returns trigger language plpgsql security definer set search_path = '' as $$
begin
  insert into public.profils (user_id, prenom, nom, email, tel, adresse)
  select new.user_id, split_part(new.nom, ' ', 1), trim(substr(new.nom, length(split_part(new.nom, ' ', 1)) + 1)), new.email, c.tel, c.adresse
  from (select 1) x left join public.clients c on c.id = new.client_id;
  if new.role = 'client' then return new; end if;
  update public.employes set user_id = new.user_id
  where id = (select id from public.employes where user_id is null and agence_id = new.agence_id and lower(email) = lower(new.email) order by cree limit 1);
  if not found then
    insert into public.employes (nom, email, user_id, agence_id, fonction) values (new.nom, new.email, new.user_id, new.agence_id,
      case new.role when 'agent' then 'Agent immobilier' when 'gestionnaire' then 'Gestionnaire d''agence' when 'administrateur' then 'Administrateur d''agence'
        when 'comptable' then 'Comptable' when 'caissier' then 'Caissier' when 'dg' then 'Directeur général' else 'Responsable d''agence' end);
  end if;
  return new;
end $$;
create function prive.membre_defaut() returns trigger language plpgsql security definer set search_path = '' as $$
begin
  if new.droits = '{}' then new.droits := prive.droits_defaut(new.role); end if;
  if new.role = 'agent' then new.portee := 'affectes'; end if;
  new.agence_id := coalesce(new.agence_id, 'principale');
  return new;
end $$;
create trigger defaut before insert on public.membres for each row execute function prive.membre_defaut();

/* ---------- 5. Plaintes et travaux ---------- */
create table public.plaintes (
  id text primary key default gen_random_uuid()::text,
  bien_id text not null references public.biens(id) on delete restrict,
  client_id text references public.clients(id) on delete set null,
  objet text not null check (length(objet) between 1 and 160), texte text not null check (length(texte) between 1 and 4000),
  urgence text not null default 'Normale' check (urgence in ('Normale','Urgente')),
  statut text not null default 'Reçue' check (statut in ('Reçue','En cours','Résolue','Rejetée')),
  reponse text, cree_par uuid references auth.users(id) on delete set null,
  demo boolean not null default false, cree timestamp not null default now()
);
create table public.travaux (
  id text primary key default gen_random_uuid()::text,
  bien_id text not null references public.biens(id) on delete restrict,
  plainte_id text references public.plaintes(id) on delete set null,
  titre text not null, description text, prestataire text,
  cout bigint not null default 0 check (cout >= 0),
  charge text not null default 'Propriétaire' check (charge in ('Propriétaire','Locataire','Agence')),
  statut text not null default 'Prévu' check (statut in ('Prévu','En cours','Terminé')),
  debut date, fin date, cree_par uuid references auth.users(id) on delete set null,
  demo boolean not null default false, cree timestamp not null default now()
);
create index on public.plaintes (bien_id); create index on public.plaintes (client_id);
create index on public.travaux (bien_id); create index on public.travaux (plainte_id);

/* ---------- 6. Factures, devis et caisse ---------- */
create table prive.compteurs (cle text primary key, n integer not null);
create function prive.numero(prefixe text, jour date) returns text language sql security definer set search_path = '' as $$
insert into prive.compteurs values (prefixe || '-' || extract(year from jour), 1)
on conflict (cle) do update set n = prive.compteurs.n + 1 returning cle || '-' || lpad(n::text, 4, '0') $$;

create table public.factures (
  id text primary key default gen_random_uuid()::text,
  numero text unique, type text not null default 'Facture' check (type in ('Facture','Devis')),
  agence_id text not null references public.agences(id) on delete restrict,
  client_id text not null references public.clients(id) on delete restrict,
  bien_id text references public.biens(id) on delete restrict,
  location_id text references public.locations(id) on delete restrict,
  mois text check (mois ~ '^\d{4}-(0[1-9]|1[0-2])$'),
  destinataire text not null, objet text not null,
  date date not null, echeance date check (echeance >= date),
  lignes jsonb not null, remise bigint not null default 0 check (remise >= 0), taxe numeric not null default 0 check (taxe between 0 and 100),
  total bigint not null default 0, paye bigint not null default 0,
  statut text not null default 'Envoyé' check (statut in ('Brouillon','Envoyé','Accepté','Refusé','Annulé')),
  note text, cree_par uuid references auth.users(id) on delete set null,
  demo boolean not null default false, cree timestamp not null default now(),
  check ((mois is null) or (location_id is not null))
);
create unique index factures_loyer on public.factures (location_id, mois) where type = 'Facture' and mois is not null and statut <> 'Annulé';
create index on public.factures (client_id); create index on public.factures (bien_id); create index on public.factures (agence_id);

create table public.mouvements (
  id text primary key default gen_random_uuid()::text,
  numero text unique, sens text not null check (sens in ('Encaissement','Décaissement')),
  agence_id text not null references public.agences(id) on delete restrict,
  date date not null, montant bigint not null check (montant > 0),
  mode text not null check (mode in ('Espèces','MTN MoMo','Airtel Money','Chèque','Virement bancaire')),
  reference text, categorie text not null, libelle text not null,
  facture_id text references public.factures(id) on delete restrict,
  location_id text references public.locations(id) on delete restrict,
  mois text check (mois ~ '^\d{4}-(0[1-9]|1[0-2])$'),
  client_id text references public.clients(id) on delete restrict,
  bien_id text references public.biens(id) on delete restrict,
  cree_par uuid references auth.users(id) on delete set null,
  demo boolean not null default false, cree timestamp not null default now()
);
create index on public.mouvements (facture_id); create index on public.mouvements (location_id); create index on public.mouvements (client_id);
create index on public.mouvements (bien_id); create index on public.mouvements (agence_id, date);

create function prive.calcule_facture() returns trigger language plpgsql security definer set search_path = '' as $$
declare s numeric;
begin
  if tg_op = 'UPDATE' then new.numero := old.numero; new.type := old.type;
  else new.numero := prive.numero(case new.type when 'Devis' then 'DEV' else 'FAC' end, new.date); new.paye := 0; end if;
  if new.location_id is not null then select bien_id into new.bien_id from public.locations where id = new.location_id; end if;
  if jsonb_typeof(new.lignes) <> 'array' or jsonb_array_length(new.lignes) not between 1 and 60 then raise exception 'Ajoutez au moins une ligne.'; end if;
  select sum(round((x ->> 'qte')::numeric * (x ->> 'prix')::numeric)) into s from jsonb_array_elements(new.lignes) x
    where (x ->> 'qte')::numeric > 0 and (x ->> 'prix')::numeric >= 0;
  if s is null or new.remise > s then raise exception 'La remise dépasse le montant des lignes.'; end if;
  new.total := round((s - new.remise) * (1 + new.taxe / 100));
  if new.total < new.paye then raise exception 'Le total ne peut pas être inférieur à ce qui est déjà payé.'; end if;
  if new.paye > 0 and new.statut in ('Brouillon','Annulé') then raise exception 'Cette facture a des paiements : elle ne peut pas être annulée.'; end if;
  return new;
end $$;
create trigger b_calcul before insert or update on public.factures for each row execute function prive.calcule_facture();

create function prive.prepare_mouvement() returns trigger language plpgsql security definer set search_path = '' as $$
declare f public.factures; deja bigint;
begin
  if tg_op = 'UPDATE' then new.numero := old.numero; new.sens := old.sens;
  else new.numero := prive.numero(case new.sens when 'Encaissement' then 'REC' else 'DEC' end, new.date); end if;
  if new.sens = 'Encaissement' and new.facture_id is null and new.location_id is not null and new.mois is not null then
    select id into new.facture_id from public.factures where location_id = new.location_id and mois = new.mois and type = 'Facture' and statut <> 'Annulé';
  end if;
  if new.facture_id is not null then
    select * into f from public.factures where id = new.facture_id for update;
    if new.sens <> 'Encaissement' or f.type <> 'Facture' or f.statut in ('Brouillon','Annulé') then raise exception 'Seule une facture envoyée peut être payée.'; end if;
    if f.agence_id <> new.agence_id then raise exception 'Cette facture dépend d''une autre agence.'; end if;
    select coalesce(sum(montant), 0) into deja from public.mouvements where facture_id = f.id and id <> new.id;
    if deja + new.montant > f.total then raise exception 'Ce paiement dépasse le reste à payer (% FCFA).', f.total - deja; end if;
    new.client_id := f.client_id; new.bien_id := f.bien_id; new.location_id := f.location_id; new.mois := f.mois;
  elsif new.location_id is not null then
    select client_id, bien_id into new.client_id, new.bien_id from public.locations where id = new.location_id;
    if new.sens = 'Encaissement' and new.categorie = 'Loyer' and new.mois is null then raise exception 'Indiquez le mois de loyer payé.'; end if;
  end if;
  return new;
end $$;
create trigger b_prepare before insert or update on public.mouvements for each row execute function prive.prepare_mouvement();
create function prive.solde_facture() returns trigger language plpgsql security definer set search_path = '' as $$
declare i text;
begin
  foreach i in array array[case when tg_op <> 'INSERT' then old.facture_id end, case when tg_op <> 'DELETE' then new.facture_id end] loop
    if i is not null then update public.factures set paye = (select coalesce(sum(montant), 0) from public.mouvements where facture_id = i) where id = i; end if;
  end loop;
  return null;
end $$;
create trigger solde after insert or update or delete on public.mouvements for each row execute function prive.solde_facture();
-- Un loyer encaissé avant sa facture s'y rattache dès qu'elle est envoyée
create function prive.rattache_paiements() returns trigger language plpgsql security definer set search_path = '' as $$
begin
  if new.type = 'Facture' and new.mois is not null and new.statut not in ('Brouillon','Annulé') then
    update public.mouvements set facture_id = new.id where location_id = new.location_id and mois = new.mois and facture_id is null and sens = 'Encaissement' and categorie = 'Loyer';
  end if;
  return null;
end $$;
create trigger rattache after insert or update of statut on public.factures for each row execute function prive.rattache_paiements();
-- « paye » ne se saisit jamais : il vient des encaissements
create function prive.protege_paye() returns trigger language plpgsql set search_path = '' as $$
begin
  if pg_trigger_depth() = 1 then new.paye := old.paye; end if; return new;
end $$;
create trigger a_paye before update on public.factures for each row execute function prive.protege_paye();
do $$ declare t text; begin
  foreach t in array array['plaintes','travaux','factures','mouvements'] loop
    execute format('create trigger a_tampon before insert or update on public.%I for each row execute function prive.tampon()', t);
  end loop;
end $$;

/* ---------- 7. Règles d'accès ---------- */
do $$ declare t text; p record; m text; portee text; act record; begin
  for p in select policyname, tablename from pg_policies where schemaname = 'public' loop
    execute format('drop policy %I on public.%I', p.policyname, p.tablename);
  end loop;
  foreach t in array array['agences','profils','plaintes','travaux','factures','mouvements'] loop
    execute format('alter table public.%I enable row level security', t);
    execute format('revoke all on public.%I from anon, authenticated', t);
    execute format('grant select, insert, update, delete on public.%I to authenticated', t);
    execute format('grant all on public.%I to service_role', t);
    if t <> 'profils' then execute format('alter publication supabase_realtime add table public.%I', t); end if;
  end loop;
  for t, m, portee in values
    ('biens','biens','agence_id = (select prive.mon_agence()) and ((select prive.toute_agence()) or cree_par = (select auth.uid()) or id in (select prive.mes_biens()))'),
    ('clients','clients','(agence_id = (select prive.mon_agence()) and ((select prive.toute_agence()) or cree_par = (select auth.uid()) or employe_id = (select prive.mon_employe()))) or id in (select prive.mes_clients())'),
    ('visites','visites','agence_id = (select prive.mon_agence()) and ((select prive.toute_agence()) or cree_par = (select auth.uid()) or employe_id = (select prive.mon_employe()) or bien_id in (select prive.mes_biens()))'),
    ('ventes','ventes','agence_id = (select prive.mon_agence()) and ((select prive.toute_agence()) or cree_par = (select auth.uid()) or employe_id = (select prive.mon_employe()) or bien_id in (select prive.mes_biens()))'),
    ('messages','messages','agence_id = (select prive.mon_agence()) and ((select prive.toute_agence()) or cree_par = (select auth.uid()) or client_id in (select prive.mes_clients()))'),
    ('locations','locations','bien_id in (select prive.mes_biens())'),
    ('plaintes','plaintes','bien_id in (select prive.mes_biens())'),
    ('travaux','travaux','bien_id in (select prive.mes_biens())'),
    ('factures','factures','agence_id = (select prive.mon_agence()) and ((select prive.toute_agence()) or bien_id in (select prive.mes_biens()) or client_id in (select prive.mes_clients()))'),
    ('mouvements','finances','agence_id = (select prive.mon_agence())'),
    ('employes','employes','agence_id = (select prive.mon_agence())')
  loop
    portee := '((select prive.est_responsable()) or ' || portee || ')';
    if t = 'employes' then
      execute format('create policy "lire" on public.%I for select to authenticated using ((select prive.est_membre()) and %s)', t, portee);
    elsif t = 'mouvements' then
      execute format('create policy "lire" on public.%I for select to authenticated using (((select prive.droit(''finances'',''l'')) and %s) or ((select prive.droit(''factures'',''l'')) and sens = ''Encaissement'' and bien_id in (select prive.mes_biens())))', t, portee);
    else
      execute format('create policy "lire" on public.%I for select to authenticated using ((select prive.droit(%L,''l'')) and %s)', t, m, portee);
    end if;
    execute format('create policy "créer" on public.%I for insert to authenticated with check ((select prive.droit(%L,''c'')) and %s)', t, m, portee);
    execute format('create policy "modifier" on public.%I for update to authenticated using ((select prive.droit(%L,''m'')) and %s) with check (%s)', t, m, portee, portee);
    execute format('create policy "supprimer" on public.%I for delete to authenticated using ((select prive.droit(%L,''s'')) and %s)', t, m, portee);
  end loop;
end $$;
-- Un client déjà rattaché à une autre agence peut être lu, mais pas déplacé ni modifié par elle
drop policy "modifier" on public.clients;
create policy "modifier" on public.clients for update to authenticated
  using ((select prive.droit('clients','m')) and ((select prive.est_responsable()) or (agence_id = (select prive.mon_agence()) and ((select prive.toute_agence()) or cree_par = (select auth.uid()) or employe_id = (select prive.mon_employe()) or id in (select prive.mes_clients())))))
  with check ((select prive.est_responsable()) or agence_id = (select prive.mon_agence()));
drop policy "créer" on public.clients;
create policy "créer" on public.clients for insert to authenticated with check ((select prive.droit('clients','c')) and ((select prive.est_responsable()) or agence_id = (select prive.mon_agence())));
drop policy "supprimer" on public.clients;
create policy "supprimer" on public.clients for delete to authenticated using ((select prive.droit('clients','s')) and ((select prive.est_responsable()) or (agence_id = (select prive.mon_agence()) and ((select prive.toute_agence()) or cree_par = (select auth.uid())))));

create policy "lire" on public.documents for select to authenticated using ((select prive.droit('biens','l')) and bien_id in (select prive.mes_biens()));
create policy "créer" on public.documents for insert to authenticated with check ((select prive.droit('biens','m')) and bien_id in (select prive.mes_biens()));
create policy "supprimer" on public.documents for delete to authenticated using ((select prive.droit('biens','m')) and bien_id in (select prive.mes_biens()));
revoke update on public.documents from authenticated;
create policy "lire" on public.affectations for select to authenticated using (bien_id in (select prive.mes_biens()));
create policy "créer" on public.affectations for insert to authenticated with check ((select prive.est_gestion()) and bien_id in (select prive.mes_biens())
  and employe_id in (select e.id from public.employes e));
create policy "supprimer" on public.affectations for delete to authenticated using ((select prive.est_gestion()) and bien_id in (select prive.mes_biens()));
revoke update on public.affectations from authenticated;
create policy "lire" on public.agences for select to authenticated using ((select prive.est_membre()));
create policy "écrire" on public.agences for all to authenticated using ((select prive.est_responsable())) with check ((select prive.est_responsable()));
create policy "lire" on public.reglages for select to authenticated using ((select prive.est_membre()));
create policy "modifier" on public.reglages for update to authenticated using ((select prive.est_responsable())) with check ((select prive.est_responsable()));

-- Qui peut gérer quel compte
create function prive.peut_gerer(cible uuid) returns boolean language sql stable security definer set search_path = '' as $$
select exists (select 1 from public.membres moi, public.membres c where moi.user_id = (select auth.uid()) and moi.actif and c.user_id = cible and c.user_id <> moi.user_id
  and (moi.role = 'responsable' or (moi.role = 'dg' and c.role <> 'responsable')
    or (moi.role = 'administrateur' and c.agence_id = moi.agence_id and c.role not in ('responsable','dg','administrateur')))) $$;
create function prive.peut_donner(r text, agence text) returns boolean language sql stable security definer set search_path = '' as $$
select exists (select 1 from public.membres moi where moi.user_id = (select auth.uid()) and moi.actif
  and (moi.role = 'responsable' or (moi.role = 'dg' and r <> 'responsable')
    or (moi.role = 'administrateur' and agence = moi.agence_id and r in ('gestionnaire','comptable','caissier','agent','client')))) $$;
create policy "lire" on public.membres for select to authenticated using (user_id = (select auth.uid()) or prive.peut_gerer(user_id));
create policy "lire" on public.profils for select to authenticated using (user_id = (select auth.uid()) or prive.peut_gerer(user_id));
create policy "modifier" on public.profils for update to authenticated using (user_id = (select auth.uid()) or prive.peut_gerer(user_id)) with check (user_id = (select auth.uid()) or prive.peut_gerer(user_id));
revoke insert, delete on public.profils from authenticated;

create function public.definir_acces(p_user uuid, p_role text, p_agence text, p_portee text, p_droits jsonb, p_actif boolean) returns void
language plpgsql security definer set search_path = '' as $$
begin
  if not prive.peut_gerer(p_user) or not prive.peut_donner(p_role, p_agence) then raise exception 'Vous ne pouvez pas modifier cet accès.'; end if;
  if (p_role = 'client') <> exists (select 1 from public.membres where user_id = p_user and role = 'client') then raise exception 'Un compte client ne peut pas devenir un compte employé.'; end if;
  update public.membres set role = p_role, agence_id = p_agence, portee = p_portee, droits = coalesce(p_droits, prive.droits_defaut(p_role)), actif = p_actif where user_id = p_user;
  update public.employes set agence_id = p_agence where user_id = p_user;
end $$;
-- Contrôles appelés par la fonction « equipe » avec le compte de l'appelant
create function public.verifier_creation(p_role text, p_agence text, p_client text, p_employe text) returns void
language plpgsql stable security definer set search_path = '' as $$
begin
  if not prive.peut_donner(p_role, p_agence) then raise exception 'Vous ne pouvez pas créer ce type de compte.'; end if;
  if (p_role = 'client') <> (p_client is not null) then raise exception 'Choisissez la fiche du client.'; end if;
  if p_client is not null and not exists (select 1 from public.clients where id = p_client and (prive.est_responsable() or agence_id = prive.mon_agence())) then raise exception 'Ce client dépend d''une autre agence.'; end if;
  if exists (select 1 from public.membres where client_id = p_client) then raise exception 'Ce client a déjà un compte.'; end if;
  if p_employe is not null and not exists (select 1 from public.employes where id = p_employe and user_id is null and agence_id = p_agence) then raise exception 'Cet employé a déjà un compte ou dépend d''une autre agence.'; end if;
end $$;
create function public.verifier_gestion(p_user uuid) returns void language plpgsql stable security definer set search_path = '' as $$
begin if not prive.peut_gerer(p_user) then raise exception 'Vous ne pouvez pas gérer ce compte.'; end if; end $$;

/* ---------- 8. Espace client : seulement ce qui le concerne, champ par champ ---------- */
create function prive.mon_client() returns text language sql stable security definer set search_path = '' as
$$ select client_id from public.membres where user_id = (select auth.uid()) and actif and role = 'client' $$;
create function prive.carte_bien(b public.biens) returns jsonb language sql stable security definer set search_path = '' as $$
select jsonb_build_object('id', b.id, 'titre', b.titre, 'type', b.type, 'operation', b.operation, 'statut', b.statut, 'etat', b.etat, 'surface', b.surface, 'pieces', b.pieces, 'chambres', b.chambres,
  'logements', b.logements, 'numero', b.numero, 'rue', b.rue, 'reference', b.reference, 'quartier', b.quartier, 'arrondissement', b.arrondissement, 'ville', b.ville, 'photo', b.photo, 'demo', b.demo,
  'agents', coalesce((select jsonb_agg(jsonb_build_object('nom', e.nom, 'tel', e.tel, 'photo', e.photo)) from public.affectations a join public.employes e on e.id = a.employe_id where a.bien_id = b.id and e.statut = 'Actif'), '[]')) $$;
create function public.mon_espace() returns jsonb language plpgsql stable security definer set search_path = '' as $$
declare moi text := prive.mon_client();
begin
  if moi is null then raise exception 'Ce compte n''a pas d''espace client.'; end if;
  return jsonb_build_object(
  'client', (select jsonb_build_object('id', id, 'nom', nom) from public.clients where id = moi),
  'agence', (select jsonb_build_object('nom', a.nom, 'adresse', a.adresse, 'ville', a.ville, 'tel', a.tel, 'email', a.email) from public.agences a join public.clients c on c.agence_id = a.id where c.id = moi),
  'biens', coalesce((select jsonb_agg(prive.carte_bien(b) || jsonb_build_object('prix', b.prix,
      'locations', coalesce((select jsonb_agg(jsonb_build_object('id', l.id, 'nom', c.nom, 'lot', l.lot, 'loyer', l.loyer, 'debut', l.debut, 'fin', l.fin, 'suivi', l.suivi, 'echeance', l.echeance) order by l.lot)
        from public.locations l join public.clients c on c.id = l.client_id where l.bien_id = b.id), '[]'),
      'revenus', coalesce((select jsonb_agg(jsonb_build_object('locationId', m.location_id, 'mois', m.mois, 'date', m.date, 'montant', m.montant) order by m.date desc)
        from public.mouvements m where m.bien_id = b.id and m.sens = 'Encaissement' and m.categorie = 'Loyer'), '[]'),
      'travaux', coalesce((select jsonb_agg(jsonb_build_object('titre', t.titre, 'description', t.description, 'prestataire', t.prestataire, 'cout', t.cout, 'charge', t.charge, 'statut', t.statut, 'debut', t.debut, 'fin', t.fin) order by t.cree desc)
        from public.travaux t where t.bien_id = b.id), '[]'),
      'plaintes', coalesce((select jsonb_agg(jsonb_build_object('id', p.id, 'objet', p.objet, 'texte', p.texte, 'urgence', p.urgence, 'statut', p.statut, 'reponse', p.reponse, 'cree', p.cree, 'nom', c.nom) order by p.cree desc)
        from public.plaintes p left join public.clients c on c.id = p.client_id where p.bien_id = b.id), '[]')) order by b.titre)
    from public.biens b where b.proprietaire_id = moi), '[]'),
  'loues', coalesce((select jsonb_agg(jsonb_build_object('id', l.id, 'lot', l.lot, 'loyer', l.loyer, 'caution', l.caution, 'debut', l.debut, 'fin', l.fin, 'suivi', l.suivi, 'echeance', l.echeance, 'bien', prive.carte_bien(b)) order by l.debut desc)
    from public.locations l join public.biens b on b.id = l.bien_id where l.client_id = moi), '[]'),
  'factures', coalesce((select jsonb_agg(jsonb_build_object('id', f.id, 'numero', f.numero, 'type', f.type, 'destinataire', f.destinataire, 'objet', f.objet, 'date', f.date, 'echeance', f.echeance, 'lignes', f.lignes,
      'remise', f.remise, 'taxe', f.taxe, 'total', f.total, 'paye', f.paye, 'statut', f.statut, 'note', f.note, 'mois', f.mois) order by f.date desc)
    from public.factures f where f.client_id = moi and f.statut <> 'Brouillon'), '[]'),
  'mouvements', coalesce((select jsonb_agg(jsonb_build_object('id', m.id, 'numero', m.numero, 'sens', m.sens, 'date', m.date, 'montant', m.montant, 'mode', m.mode, 'reference', m.reference, 'categorie', m.categorie,
      'libelle', m.libelle, 'mois', m.mois, 'locationId', m.location_id, 'factureId', m.facture_id) order by m.date desc)
    from public.mouvements m where m.client_id = moi and (m.sens = 'Encaissement' or m.categorie = 'Versement propriétaire')), '[]'),
  'plaintes', coalesce((select jsonb_agg(jsonb_build_object('id', p.id, 'objet', p.objet, 'texte', p.texte, 'urgence', p.urgence, 'statut', p.statut, 'reponse', p.reponse, 'cree', p.cree, 'bien', b.titre) order by p.cree desc)
    from public.plaintes p join public.biens b on b.id = p.bien_id where p.client_id = moi), '[]'));
end $$;
create function public.deposer_plainte(p_bien text, p_objet text, p_texte text, p_urgence text) returns void language plpgsql security definer set search_path = '' as $$
declare moi text := prive.mon_client();
begin
  if moi is null or not exists (select 1 from public.locations where bien_id = p_bien and client_id = moi and (fin is null or fin > current_date)) then raise exception 'Vous n''occupez pas ce bien.'; end if;
  if (select count(*) from public.plaintes where client_id = moi and cree > now() - interval '1 day') >= 10 then raise exception 'Vous avez déjà envoyé plusieurs plaintes aujourd''hui. Appelez l''agence.'; end if;
  insert into public.plaintes (bien_id, client_id, objet, texte, urgence) values (p_bien, moi, left(trim(p_objet), 160), left(trim(p_texte), 4000), p_urgence);
end $$;

revoke all on all functions in schema prive from public;
revoke all on function public.definir_acces(uuid,text,text,text,jsonb,boolean), public.verifier_creation(text,text,text,text), public.verifier_gestion(uuid), public.mon_espace(), public.deposer_plainte(text,text,text,text) from public, anon;
grant execute on function public.definir_acces(uuid,text,text,text,jsonb,boolean), public.verifier_creation(text,text,text,text), public.verifier_gestion(uuid), public.mon_espace(), public.deposer_plainte(text,text,text,text) to authenticated;
grant execute on function prive.est_membre(), prive.est_responsable(), prive.est_gestion(), prive.mon_agence(), prive.mon_employe(), prive.toute_agence(), prive.droit(text,text), prive.mes_biens(), prive.mes_clients(), prive.peut_gerer(uuid) to authenticated;

/* ---------- 9. Fichiers ---------- */
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types) values ('avatars', 'avatars', true, 2097152, array['image/jpeg']);
create policy "avatars : lecture du sien" on storage.objects for select to authenticated using (bucket_id = 'avatars' and name like (select auth.uid())::text || '/%');
create policy "avatars : envoi du sien" on storage.objects for insert to authenticated with check (bucket_id = 'avatars' and name like (select auth.uid())::text || '/%');
create policy "avatars : suppression du sien" on storage.objects for delete to authenticated using (bucket_id = 'avatars' and name like (select auth.uid())::text || '/%');
drop policy "documents : lecture par l'équipe" on storage.objects;
drop policy "documents : suppression par l'équipe" on storage.objects;
create policy "documents : lecture selon les droits" on storage.objects for select to authenticated using (bucket_id = 'documents' and (owner_id = (select auth.uid())::text or name in (select fichier from public.documents)));
create policy "documents : suppression selon les droits" on storage.objects for delete to authenticated using (bucket_id = 'documents' and (owner_id = (select auth.uid())::text or ((select prive.droit('biens','m')) and name in (select fichier from public.documents))));

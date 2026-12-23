-- Alertes et notifications (dans l'application et sur le téléphone), corbeille de 30 jours, tâches,
-- modèles de documents par pays, galerie et position des biens, alertes de recherche, travail automatique du matin.

/* ---------- 1. Notifications ---------- */
create table public.notifications (
  id bigint generated always as identity primary key,
  user_id uuid not null references auth.users(id) on delete cascade,
  genre text not null default 'info' check (genre in ('info','alerte')),
  titre text not null, texte text, lien text, cle text, lu timestamptz, cree timestamptz not null default now(),
  unique (user_id, cle)
);
create index on public.notifications (user_id, id desc);
alter table public.notifications enable row level security;
revoke all on public.notifications from anon, authenticated;
grant select, delete on public.notifications to authenticated;
grant update (lu) on public.notifications to authenticated;
create policy "lire les siennes" on public.notifications for select to authenticated using (user_id = (select prive.qui()));
create policy "marquer les siennes" on public.notifications for update to authenticated using (user_id = (select prive.qui())) with check (user_id = (select prive.qui()));
create policy "effacer les siennes" on public.notifications for delete to authenticated using (user_id = (select prive.qui()));
alter publication supabase_realtime add table public.notifications;

create table public.abonnements_push (
  id bigint generated always as identity primary key,
  user_id uuid not null default auth.uid() references auth.users(id) on delete cascade,
  adresse text not null unique check (adresse ~ '^https://' and length(adresse) < 1000),
  p256dh text not null check (length(p256dh) between 80 and 100), auth text not null check (length(auth) between 16 and 40),
  cree timestamptz not null default now()
);
alter table public.abonnements_push enable row level security;
revoke all on public.abonnements_push from anon, authenticated;
create table prive.secrets (cle text primary key, valeur text not null);
insert into prive.secrets values ('push', replace(gen_random_uuid()::text || gen_random_uuid()::text, '-', ''));
create table prive.push_attente (notification bigint primary key references public.notifications(id) on delete cascade);
create table prive.fichiers_a_supprimer (seau text not null, nom text not null, primary key (seau, nom));
create table prive.passages (jour date primary key, fait timestamptz not null default now());
alter table prive.secrets enable row level security; alter table prive.push_attente enable row level security;
alter table prive.fichiers_a_supprimer enable row level security; alter table prive.passages enable row level security;

create function public.push_abonner(p_adresse text, p_p256dh text, p_auth text) returns void language plpgsql security definer set search_path = '' as $$
begin
  if not exists (select 1 from public.membres where user_id = prive.qui() and actif) then raise exception 'Reconnectez-vous.'; end if;
  insert into public.abonnements_push (user_id, adresse, p256dh, auth) values (auth.uid(), p_adresse, p_p256dh, p_auth)
    on conflict (adresse) do update set user_id = excluded.user_id, p256dh = excluded.p256dh, auth = excluded.auth;
  delete from public.abonnements_push where user_id = auth.uid() and id not in (select id from public.abonnements_push where user_id = auth.uid() order by id desc limit 10);
end $$;
create function public.push_desabonner(p_adresse text) returns void language sql security definer set search_path = '' as
$$ delete from public.abonnements_push where adresse = p_adresse and user_id = auth.uid() $$;

-- Réservé à la fonction « notifier » : lot à envoyer, clés, adresses mortes, fichiers purgés
create function public.push_lot(p_secret text) returns jsonb language plpgsql security definer set search_path = '' as $$
declare l jsonb; f jsonb;
begin
  if p_secret is distinct from (select valeur from prive.secrets where cle = 'push') then raise exception 'Accès refusé.'; end if;
  with pris as (delete from prive.push_attente where notification in (select notification from prive.push_attente order by notification limit 200 for update skip locked) returning notification)
  select coalesce(jsonb_agg(jsonb_build_object('id', n.id, 'titre', n.titre, 'texte', n.texte, 'lien', n.lien, 'adresse', a.adresse, 'p256dh', a.p256dh, 'auth', a.auth)), '[]') into l
  from pris join public.notifications n on n.id = pris.notification join public.abonnements_push a on a.user_id = n.user_id where n.lu is null;
  with d as (delete from prive.fichiers_a_supprimer returning seau, nom) select coalesce(jsonb_agg(d), '[]') into f from d;
  return jsonb_build_object('lot', l, 'fichiers', f, 'public', (select valeur from prive.secrets where cle = 'vapid_public'), 'prive', (select valeur from prive.secrets where cle = 'vapid_prive'));
end $$;
create function public.push_cles(p_public text default null, p_prive text default null) returns text language plpgsql security definer set search_path = '' as $$
begin
  if p_public is not null and p_prive is not null then
    perform pg_advisory_xact_lock(7311);
    if not exists (select 1 from prive.secrets where cle = 'vapid_public') then insert into prive.secrets values ('vapid_public', p_public), ('vapid_prive', p_prive); end if;
  end if;
  return (select valeur from prive.secrets where cle = 'vapid_public');
end $$;
create function public.push_mort(p_adresse text) returns void language sql security definer set search_path = '' as $$ delete from public.abonnements_push where adresse = p_adresse $$;

-- Réveille la fonction d'envoi, si l'extension réseau existe
create function prive.reveille() returns void language plpgsql security definer set search_path = '' as $$
begin
  if to_regnamespace('net') is null then return; end if;
  execute 'select net.http_post(url := $1, body := ''{"action":"envoyer"}''::jsonb, headers := jsonb_build_object(''Content-Type'', ''application/json'', ''x-secret'', $2))'
    using 'https://jwhbhbflcgjiwleodzva.supabase.co/functions/v1/notifier', (select valeur from prive.secrets where cle = 'push');
exception when others then raise warning 'notifications : %', sqlerrm; end $$;
create function prive.pousse() returns trigger language plpgsql security definer set search_path = '' as $$
begin
  insert into prive.push_attente select n.id from nouvelles n where exists (select 1 from public.abonnements_push a where a.user_id = n.user_id) on conflict do nothing;
  if found then perform prive.reveille(); end if;
  return null;
end $$;
create trigger pousse after insert on public.notifications referencing new table as nouvelles for each statement execute function prive.pousse();

create function prive.previens(p_qui uuid[], p_titre text, p_texte text, p_lien text, p_cle text default null, p_genre text default 'info', p_moi boolean default false) returns void
language plpgsql security definer set search_path = '' as $$
begin
  insert into public.notifications (user_id, genre, titre, texte, lien, cle)
  select distinct u, p_genre, left(p_titre, 120), left(p_texte, 300), p_lien, p_cle from unnest(p_qui) u
  where u is not null and (p_moi or u is distinct from auth.uid()) and exists (select 1 from public.membres where user_id = u and actif) on conflict (user_id, cle) do nothing;
exception when others then raise warning 'notification : %', sqlerrm; end $$;
-- Les personnes de l'équipe concernées par un module dans une agence
create function prive.concernes(p_agence text, p_module text, p_action text) returns uuid[] language sql stable security definer set search_path = '' as $$
select coalesce(array_agg(m.user_id), '{}') from public.membres m where m.actif and m.role <> 'client' and (m.role in ('responsable','dg')
  or (m.role = 'directeur_pays' and (select pays from public.agences where id = m.agence_id) = (select pays from public.agences where id = p_agence))
  or (m.agence_id = p_agence and (m.role = 'administrateur' or (m.portee = 'agence' and strpos(coalesce(m.droits ->> p_module, ''), p_action) > 0)))) $$;
create function prive.direction(p_agence text) returns uuid[] language sql stable security definer set search_path = '' as $$
select coalesce(array_agg(m.user_id), '{}') from public.membres m where m.actif and (m.role in ('responsable','dg')
  or (m.role = 'directeur_pays' and (select pays from public.agences where id = m.agence_id) = (select pays from public.agences where id = p_agence))) $$;
create function prive.compte_client(c text) returns uuid[] language sql stable security definer set search_path = '' as $$ select coalesce(array_agg(user_id), '{}') from public.membres where client_id = c and actif $$;
create function prive.compte_employe(e text) returns uuid[] language sql stable security definer set search_path = '' as $$ select coalesce(array_agg(user_id), '{}') from public.employes where id = e and user_id is not null $$;
create function prive.somme(n bigint, p_agence text) returns text language sql stable security definer set search_path = '' as
$$ select replace(to_char(n, 'FM999,999,999,999,990'), ',', ' ') || ' ' || prive.devise(p_agence) $$;

/* ---------- 2. Tâches ---------- */
create table public.taches (
  id text primary key default gen_random_uuid()::text,
  agence_id text references public.agences(id) on delete cascade,
  titre text not null check (length(btrim(titre)) between 1 and 200), notes text,
  date date, heure text check (heure ~ '^\d\d:\d\d$'),
  priorite text not null default 'Normale' check (priorite in ('Haute','Normale','Basse')),
  statut text not null default 'À faire' check (statut in ('À faire','En cours','Faite')),
  etiquette text, employe_id text references public.employes(id) on delete set null,
  bien_id text references public.biens(id) on delete cascade, client_id text references public.clients(id) on delete cascade,
  faite_le timestamptz, cree_par uuid, demo boolean not null default false, cree timestamptz not null default now()
);
create index on public.taches (agence_id); create index on public.taches (employe_id); create index on public.taches (bien_id); create index on public.taches (client_id);
create trigger tampon before insert or update on public.taches for each row execute function prive.tampon();
create function prive.tache_faite() returns trigger language plpgsql set search_path = '' as $$
begin new.faite_le := case when new.statut = 'Faite' then coalesce(new.faite_le, now()) end; return new; end $$;
create trigger faite before insert or update on public.taches for each row execute function prive.tache_faite();
alter table public.taches enable row level security;
revoke all on public.taches from anon, authenticated;
grant select, insert, update, delete on public.taches to authenticated;
create policy "lire" on public.taches for select to authenticated using ((select prive.est_responsable()) or ((select prive.est_membre()) and (cree_par = (select auth.uid()) or employe_id = (select prive.mon_employe()) or ((select prive.toute_agence()) and agence_id in (select prive.mes_agences())))));
create policy "créer" on public.taches for insert to authenticated with check ((select prive.est_membre()) and agence_id in (select prive.mes_agences()));
create policy "modifier" on public.taches for update to authenticated using ((select prive.est_responsable()) or ((select prive.est_membre()) and (cree_par = (select auth.uid()) or employe_id = (select prive.mon_employe()) or ((select prive.est_gestion()) and agence_id in (select prive.mes_agences())))))
  with check ((select prive.est_membre()) and agence_id in (select prive.mes_agences()));
create policy "supprimer" on public.taches for delete to authenticated using ((select prive.est_responsable()) or ((select prive.est_membre()) and (cree_par = (select auth.uid()) or ((select prive.est_gestion()) and agence_id in (select prive.mes_agences())))));

/* ---------- 3. Modèles de documents par pays ---------- */
create table public.modeles (
  id text primary key default gen_random_uuid()::text,
  pays text not null references public.pays(id) on delete cascade,
  type text not null check (type in ('bail','mandat','quittance','recu')),
  texte text not null check (length(texte) between 1 and 40000),
  cree timestamptz not null default now(), unique (pays, type)
);
alter table public.modeles enable row level security;
revoke all on public.modeles from anon, authenticated;
grant select, insert, update, delete on public.modeles to authenticated;
create policy "lire" on public.modeles for select to authenticated using ((select prive.est_membre()));
create policy "écrire" on public.modeles for all to authenticated
  using ((select prive.est_responsable()) or ((select prive.est_directeur()) and pays in (select a.pays from public.agences a where a.id in (select prive.mes_agences()))))
  with check ((select prive.est_responsable()) or ((select prive.est_directeur()) and pays in (select a.pays from public.agences a where a.id in (select prive.mes_agences()))));

/* ---------- 4. Biens : galerie et position sur la carte ---------- */
alter table public.biens add column photos jsonb not null default '[]' check (jsonb_typeof(photos) = 'array' and jsonb_array_length(photos) <= 20),
  add column lat numeric check (lat between -90 and 90), add column lng numeric check (lng between -180 and 180);
alter table public.reglages add column loyers_auto text check (loyers_auto in ('oui')), add column rappel_fin int check (rappel_fin between 1 and 180);

/* ---------- 5. Corbeille : toute fiche supprimée reste 30 jours ---------- */
create table public.corbeille (
  id bigint generated always as identity primary key, lot text not null, genre text not null default 'fiche' check (genre in ('fiche','lien')),
  objet text not null, fiche text not null, libelle text, donnees jsonb not null, principal boolean not null default false,
  agence_id text, par uuid, par_nom text, cree timestamptz not null default now()
);
create index on public.corbeille (lot); create index on public.corbeille (cree);
alter table public.corbeille enable row level security;
revoke all on public.corbeille from anon, authenticated;
grant select (id, lot, objet, fiche, libelle, principal, agence_id, par, par_nom, cree) on public.corbeille to authenticated;
create policy "lire" on public.corbeille for select to authenticated using (principal and ((select prive.est_responsable()) or ((select prive.est_auditeur()) and agence_id in (select prive.mes_agences()))));

create function prive.agence_de(t text, r jsonb) returns text language sql stable security definer set search_path = '' as $$
select coalesce(case when t = 'agences' then r ->> 'id' end, r ->> 'agence_id', (select agence_id from public.biens where id = r ->> 'bien_id'), (select agence_id from public.employes where id = r ->> 'employe_id'),
  (select b.agence_id from public.locations l join public.biens b on b.id = l.bien_id where l.id = r ->> 'location_id'), (select agence_id from public.coproprietes where id = r ->> 'copro_id'),
  (select agence_id from public.membres where user_id = auth.uid())) $$;
create function prive.libelle_de(r jsonb) returns text language sql stable security definer set search_path = '' as $$
select left(coalesce(r ->> 'titre', r ->> 'libelle', r ->> 'numero', r ->> 'objet', r ->> 'designation', r ->> 'nom', r ->> 'repere', r ->> 'motif',
  concat_ws(', ', prive.nom_lie('client_id', r ->> 'client_id'), prive.nom_lie('employe_id', r ->> 'employe_id'), prive.nom_lie('bien_id', r ->> 'bien_id'))), 200) $$;
create function prive.jette() returns trigger language plpgsql security definer set search_path = '' as $$
declare r jsonb := to_jsonb(old); n jsonb; d jsonb; p boolean := tg_op = 'DELETE' and pg_trigger_depth() = 1; ag text; nb int; l text;
begin
  if auth.uid() is null then return null; end if;
  if tg_op = 'UPDATE' then
    n := to_jsonb(new);
    select jsonb_object_agg(k, r -> k) into d from jsonb_object_keys(r) k where k like '%\_id' and r ->> k is not null and n ->> k is null;
    if d is not null then insert into public.corbeille (lot, genre, objet, fiche, donnees, par) values (pg_current_xact_id()::text, 'lien', tg_table_name, r ->> 'id', d, auth.uid()); end if;
    return null;
  end if;
  ag := prive.agence_de(tg_table_name, r); l := prive.libelle_de(r);
  insert into public.corbeille (lot, objet, fiche, libelle, donnees, principal, agence_id, par, par_nom)
  values (pg_current_xact_id()::text, tg_table_name, r ->> 'id', l, r, p, ag, auth.uid(), prive.nom_complet(auth.uid()));
  if p and not coalesce((r ->> 'demo')::boolean, false) then
    if tg_table_name in ('biens','clients','employes','locations','factures','mouvements','agences','coproprietes','mandats') then
      perform prive.previens(prive.direction(ag), 'Suppression importante', prive.nom_complet(auth.uid()) || ' a supprimé : ' || coalesce(l, 'une fiche') || '. Elle reste 30 jours dans la corbeille.', 'corbeille', null, 'alerte');
    else
      select count(*) into nb from public.corbeille where par = auth.uid() and principal and cree > now() - interval '10 minutes';
      if nb = 10 then perform prive.previens(prive.direction(ag), 'Beaucoup de suppressions', prive.nom_complet(auth.uid()) || ' a supprimé 10 fiches en moins de dix minutes.', 'corbeille', null, 'alerte'); end if;
    end if;
  end if;
  return null;
exception when others then raise exception 'La suppression n''a pas pu être gardée dans la corbeille. Réessayez.';
end $$;

create function public.restaurer(p_id bigint) returns int language plpgsql security definer set search_path = '' as $$
declare c public.corbeille; x record; reste bigint[]; suite bigint[]; err text; cols text; ok boolean;
begin
  select * into c from public.corbeille where id = p_id and principal for update;
  if not found or not (prive.est_responsable() or (prive.est_auditeur() and c.agence_id in (select prive.mes_agences()))) then raise exception 'Cette fiche n''est plus dans la corbeille.'; end if;
  perform set_config('prive.restaure', 'oui', true), set_config('prive.transfert', 'oui', true);
  select array_agg(id order by principal desc, id) into reste from public.corbeille where lot = c.lot and genre = 'fiche';
  for passe in 1..8 loop
    exit when reste is null; suite := null;
    for x in select k.* from unnest(reste) with ordinality u(i, o) join public.corbeille k on k.id = u.i order by u.o loop
      -- Ces lignes sont recréées par la base à partir de leur origine
      continue when x.objet = 'mouvements' and (x.donnees ? 'travaux_id' and coalesce(x.donnees ->> 'travaux_id', x.donnees ->> 'vente_id', x.donnees ->> 'avance_id', x.donnees ->> 'cloture_id') is not null);
      select string_agg(quote_ident(attname), ',') into cols from pg_catalog.pg_attribute where attrelid = format('public.%I', x.objet)::regclass and attnum > 0 and not attisdropped and attgenerated = '' and x.donnees ? attname::text;
      begin
        perform set_config('prive.numero', coalesce(x.donnees ->> 'numero', ''), true);
        execute format('insert into public.%I (%s) select %s from jsonb_populate_record(null::public.%I, $1)', x.objet, cols, cols, x.objet) using x.donnees;
      exception when unique_violation then
        execute format('select exists (select 1 from public.%I where id::text = $1)', x.objet) into ok using x.fiche;
        if x.id = c.id and not ok then raise exception 'Une autre fiche a pris sa place : elle ne peut pas revenir.'; end if;
      when others then err := sqlerrm; suite := suite || x.id; end;
    end loop;
    exit when suite is not distinct from reste; reste := suite;
  end loop;
  perform set_config('prive.numero', '', true);
  if c.id = any(reste) then raise exception 'Cette fiche ne peut pas revenir : %', err; end if;
  for x in select * from public.corbeille where lot = c.lot and genre = 'lien' loop
    begin
      select string_agg(format('%I = coalesce(t.%I, r.%I)', k, k, k), ', ') into cols from jsonb_object_keys(x.donnees) k;
      execute format('update public.%I t set %s from jsonb_populate_record(null::public.%I, $1) r where t.id = $2', x.objet, cols, x.objet) using x.donnees, x.fiche;
    exception when others then null; end;
  end loop;
  perform set_config('prive.restaure', '', true), set_config('prive.transfert', '', true);
  delete from public.corbeille where lot = c.lot;
  return coalesce(array_length(reste, 1), 0);
end $$;
-- Vider une fiche tout de suite : direction seulement
create function public.vider_corbeille(p_id bigint default null) returns void language plpgsql security definer set search_path = '' as $$
begin
  if not prive.est_responsable() then raise exception 'Seule la direction peut vider la corbeille.'; end if;
  insert into prive.fichiers_a_supprimer select 'documents', donnees ->> 'fichier' from public.corbeille where donnees ->> 'fichier' is not null and (p_id is null or lot = (select lot from public.corbeille where id = p_id)) on conflict do nothing;
  delete from public.corbeille where p_id is null or lot = (select lot from public.corbeille where id = p_id);
end $$;

-- Une fiche restaurée garde son numéro et son auteur ; le journal dit « restauration »
create or replace function prive.numero(prefixe text, jour date) returns text language plpgsql security definer set search_path = '' as $$
declare r text;
begin
  if coalesce(current_setting('prive.numero', true), '') <> '' then return current_setting('prive.numero', true); end if;
  insert into prive.compteurs values (prefixe || '-' || extract(year from jour), 1)
    on conflict (cle) do update set n = prive.compteurs.n + 1 returning cle || '-' || lpad(n::text, 4, '0') into r;
  return r;
end $$;
alter table public.audit drop constraint audit_action_check;
alter table public.audit add constraint audit_action_check check (action in ('ajout','modification','suppression','restauration','connexion','deconnexion','export','compte_cree','compte_retire','mot_de_passe','double_retiree'));
do $$ declare x record; d text; begin
  for x in select * from (values
    ('prive.tampon()', 'elsif auth.uid() is not null then new.cree_par := auth.uid();', 'elsif auth.uid() is not null and coalesce(current_setting(''prive.restaure'', true), '''') <> ''oui'' then new.cree_par := auth.uid();'),
    ('prive.tampon_erp()', 'elsif auth.uid() is not null then new.cree_par := auth.uid();', 'elsif auth.uid() is not null and coalesce(current_setting(''prive.restaure'', true), '''') <> ''oui'' then new.cree_par := auth.uid();'),
    ('prive.tampon_erp()', 'elsif auth.uid() is not null then new.auteur :=', 'elsif auth.uid() is not null and coalesce(current_setting(''prive.restaure'', true), '''') <> ''oui'' then new.auteur :='),
    ('prive.audite()', 'case tg_op when ''INSERT'' then ''ajout''', 'case tg_op when ''INSERT'' then case when current_setting(''prive.restaure'', true) = ''oui'' then ''restauration'' else ''ajout'' end'),
    ('prive.carte_bien(public.biens)', '''photo'', b.photo,', '''photo'', b.photo, ''photos'', b.photos, ''lat'', round(b.lat, 3), ''lng'', round(b.lng, 3),'),
    ('public.annonces_publiques()', '''photo'', b.photo,', '''photo'', b.photo, ''photos'', b.photos, ''lat'', round(b.lat, 3), ''lng'', round(b.lng, 3), ''pays'', a.pays, ''devise'', prive.devise(a.id),')) v(nom, a, b) loop
    d := pg_get_functiondef(x.nom::regprocedure);
    if strpos(d, x.a) = 0 then raise exception 'Fonction % : texte attendu introuvable.', x.nom; end if;
    execute replace(d, x.a, x.b);
  end loop;
end $$;

/* ---------- 6. Ce qui mérite d'être signalé ---------- */
create function prive.annonce() returns trigger language plpgsql security definer set search_path = '' as $$
declare n jsonb := to_jsonb(new); a jsonb := case when tg_op = 'UPDATE' then to_jsonb(old) else '{}' end; neuf boolean := tg_op = 'INSERT'; ag text; s numeric; b public.biens;
begin
  if coalesce(current_setting('prive.restaure', true), '') = 'oui' then return null; end if;
  if tg_table_name = 'plaintes' then
    if neuf then select * into b from public.biens where id = new.bien_id;
      perform prive.previens(prive.concernes(b.agence_id, 'plaintes', 'm'), case when new.urgence = 'Urgente' then 'Plainte urgente' else 'Nouvelle plainte' end, new.objet || ', ' || b.titre, 'plaintes');
    elsif new.statut <> old.statut or new.reponse is distinct from old.reponse then
      perform prive.previens(prive.compte_client(new.client_id), 'Votre plainte : ' || lower(new.statut), coalesce(new.reponse, new.objet), 'plaintes'); end if;
  elsif tg_table_name = 'demandes_depense' then
    if neuf then perform prive.previens(prive.direction(new.agence_id), 'Accord demandé', new.objet || ', ' || prive.somme(new.montant, new.agence_id), 'validation');
    elsif new.statut <> old.statut and new.statut in ('Accordée','Refusée') then perform prive.previens(array[new.cree_par], 'Dépense ' || lower(new.statut), concat_ws(' : ', new.objet, new.reponse), 'validation'); end if;
  elsif tg_table_name = 'conges' then
    select agence_id into ag from public.employes where id = new.employe_id;
    if neuf and new.statut = 'Demandé' then perform prive.previens(prive.concernes(ag, 'rh', 'm'), 'Demande de congé', prive.nom_lie('employe_id', new.employe_id) || ', du ' || to_char(new.debut, 'DD/MM') || ' au ' || to_char(new.fin, 'DD/MM'), 'rh');
    elsif not neuf and new.statut <> old.statut and new.statut in ('Approuvé','Refusé') then perform prive.previens(prive.compte_employe(new.employe_id), 'Congé ' || lower(new.statut), coalesce(new.reponse, 'Du ' || to_char(new.debut, 'DD/MM') || ' au ' || to_char(new.fin, 'DD/MM')), 'accueil'); end if;
  elsif tg_table_name = 'demandes_visite' then
    if neuf then perform prive.previens(prive.concernes(new.agence_id, 'visites', 'm'), 'Demande de visite', new.nom || ', ' || prive.nom_lie('bien_id', new.bien_id), 'annonces'); end if;
  elsif tg_table_name in ('visites','taches') then
    if new.employe_id is not null and new.employe_id is distinct from a ->> 'employe_id' then
      perform prive.previens(prive.compte_employe(new.employe_id), case when tg_table_name = 'taches' then 'Nouvelle tâche' else 'Nouveau rendez-vous' end,
        concat_ws(', ', coalesce(n ->> 'titre', prive.nom_lie('bien_id', n ->> 'bien_id'), n ->> 'nature'), to_char(new.date, 'DD/MM/YYYY'), new.heure), tg_table_name); end if;
  elsif tg_table_name = 'transferts' then
    perform prive.previens(prive.concernes(new.vers_agence, 'employes', 'm'), 'Transfert reçu', new.objet || ', depuis ' || prive.nom_lie('agence_id', new.de_agence), 'transferts');
  elsif tg_table_name = 'factures' then
    if new.type = 'Facture' and new.statut = 'Envoyé' and (neuf or a ->> 'statut' <> 'Envoyé') then
      perform prive.previens(prive.compte_client(new.client_id), 'Nouvelle facture', new.objet || ', ' || prive.somme(new.total, new.agence_id), 'factures', 'facture:' || new.id); end if;
  elsif tg_table_name = 'mouvements' and neuf then
    if new.sens = 'Encaissement' and new.client_id is not null then
      perform prive.previens(prive.compte_client(new.client_id), 'Paiement reçu', prive.somme(new.montant, new.agence_id) || ', ' || new.libelle, 'recus/' || new.id);
    elsif new.categorie = 'Versement propriétaire' then
      perform prive.previens(prive.compte_client(new.client_id), 'Versement effectué', prive.somme(new.montant, new.agence_id) || ', ' || new.libelle, 'recus/' || new.id); end if;
    if new.sens = 'Décaissement' and new.transfert is null and not new.demo then
      select round(r.seuil_depense / p.taux) into s from public.reglages r, public.agences g join public.pays p on p.id = g.pays where r.id = 'agence' and g.id = new.agence_id;
      if coalesce(s, 0) > 0 and new.montant >= s then perform prive.previens(prive.direction(new.agence_id), 'Grosse dépense', new.libelle || ', ' || prive.somme(new.montant, new.agence_id), 'finances/' || new.id, null, 'alerte'); end if;
    end if;
  end if;
  return null;
exception when others then raise warning 'annonce : %', sqlerrm; return null;
end $$;
do $$ declare t text; begin
  foreach t in array array['plaintes','demandes_depense','conges','demandes_visite','visites','taches','transferts','factures','mouvements'] loop
    execute format('create trigger zz_annonce after insert or update on public.%I for each row execute function prive.annonce()', t); end loop;
end $$;

-- Connexion depuis un appareil inconnu
create function prive.appareil_connu() returns trigger language plpgsql security definer set search_path = '' as $$
declare e text := regexp_replace(coalesce(new.appareil, ''), '[0-9._]+', '', 'g');
begin
  if new.action = 'connexion' and exists (select 1 from public.audit where par = new.par and action = 'connexion' and id < new.id)
    and not exists (select 1 from public.audit where par = new.par and action = 'connexion' and id < new.id and regexp_replace(coalesce(appareil, ''), '[0-9._]+', '', 'g') = e) then
    perform prive.previens(array[new.par], 'Connexion depuis un nouvel appareil', 'Si ce n''est pas vous, changez votre mot de passe et prévenez la direction.', 'profil', null, 'alerte', true);
    if new.par_role <> 'client' then perform prive.previens(prive.direction(new.agence_id), 'Nouvel appareil', new.par_nom || ' s''est connecté depuis un appareil inconnu.', 'journal', null, 'alerte'); end if;
  end if;
  return null;
end $$;
create trigger appareil after insert on public.audit for each row execute function prive.appareil_connu();

/* ---------- 7. Recherche d'un bien : le client est prévenu quand un bien correspond ---------- */
create function prive.convient(c public.clients, b public.biens) returns boolean language sql stable set search_path = '' as $$
select b.statut = 'Disponible' and (c.projet is null or (c.projet = 'Achat') = (b.operation = 'Vente'))
  and (coalesce(c.budget, 0) = 0 or b.prix <= c.budget * 1.1) and (c.type_bien is null or c.type_bien = b.type or (c.type_bien in ('Maison','Villa') and b.type in ('Maison','Villa')))
  and (c.pieces_min is null or coalesce(b.pieces, 0) >= c.pieces_min)
  and (coalesce(btrim(c.zones), '') = '' or exists (select 1 from regexp_split_to_table(lower(c.zones), '\s*,\s*') z where z <> '' and strpos(lower(concat_ws(' ', b.quartier, b.arrondissement, b.ville)), z) > 0))
  and (coalesce(c.budget, 0) > 0 or c.type_bien is not null or coalesce(btrim(c.zones), '') <> '') $$;
create function prive.propose() returns trigger language plpgsql security definer set search_path = '' as $$
declare c public.clients; t text;
begin
  if new.statut <> 'Disponible' or coalesce(current_setting('prive.restaure', true), '') = 'oui' then return null; end if;
  if tg_op = 'UPDATE' then if old.statut = 'Disponible' and new.prix >= old.prix and new.en_ligne = old.en_ligne and old.quartier is not distinct from new.quartier then return null; end if; end if;
  t := concat_ws(', ', new.titre, new.quartier, prive.somme(new.prix, new.agence_id));
  for c in select k.* from public.clients k join public.agences a on a.id = k.agence_id where k.prospect and k.etape not in ('Signé','Perdu') and a.pays = (select pays from public.agences where id = new.agence_id) loop
    continue when not prive.convient(c, new);
    perform prive.previens(prive.compte_employe(c.employe_id), 'Un bien pour ' || c.nom, t, 'clients/' || c.id, 'bien:' || new.id || ':' || c.id || ':' || new.prix);
    if new.en_ligne then perform prive.previens(prive.compte_client(c.id), 'Un bien correspond à votre recherche', t, 'recherche', 'bien:' || new.id || ':' || new.prix); end if;
  end loop;
  return null;
exception when others then raise warning 'propose : %', sqlerrm; return null;
end $$;
create trigger zz_propose after insert or update of statut, prix, en_ligne, quartier on public.biens for each row execute function prive.propose();

create function public.ma_recherche(p jsonb) returns void language plpgsql security definer set search_path = '' as $$
declare moi text := prive.mon_client();
begin
  if moi is null then raise exception 'Reconnectez-vous.'; end if;
  update public.clients set projet = case when p ->> 'projet' in ('Achat','Location') then p ->> 'projet' end, type_bien = nullif(left(p ->> 'type_bien', 40), ''), budget = nullif((p ->> 'budget')::bigint, 0),
    zones = nullif(left(btrim(p ->> 'zones'), 200), ''), pieces_min = nullif((p ->> 'pieces_min')::int, 0), prospect = true, etape = case when etape in ('Signé','Perdu') or etape is null then 'Contact' else etape end where id = moi;
end $$;
do $$ declare d text := pg_get_functiondef('public.mon_espace()'::regprocedure); a text := '''agences'', (select jsonb_agg('; begin
  if strpos(d, a) = 0 then raise exception 'mon_espace : texte attendu introuvable.'; end if;
  execute replace(d, a, $q$'pays', (select to_jsonb(p) - 'notes' - 'cree' from public.pays p join public.agences a on a.pays = p.id join public.clients c on c.agence_id = a.id where c.id = prive.mon_client()),
  'recherche', (select jsonb_build_object('projet', projet, 'type_bien', type_bien, 'budget', budget, 'zones', zones, 'pieces_min', pieces_min) from public.clients where id = prive.mon_client()),
  'propositions', coalesce((select jsonb_agg(prive.carte_bien(b) || jsonb_build_object('prix', b.prix, 'description', b.description, 'convient', prive.convient(c, b)) order by prive.convient(c, b) desc, b.cree desc)
    from prive.en_vitrine() b join public.agences a on a.id = b.agence_id, public.clients c join public.agences ca on ca.id = c.agence_id where c.id = prive.mon_client() and a.pays = ca.pays), '[]'),
  'gestion', coalesce((select jsonb_agg(jsonb_build_object('bienId', m.bien_id, 'taux', m.taux, 'debut', m.debut, 'fin', coalesce(m.resilie, m.fin))) from public.mandats m join public.biens b on b.id = m.bien_id where m.type = 'Gestion' and b.proprietaire_id = prive.mon_client()), '[]'),
  'agences', (select jsonb_agg($q$);
end $$;

/* ---------- 8. Travail automatique du matin ---------- */
create function prive.quotidien() returns void language plpgsql security definer set search_path = '' as $$
declare x record; j date := current_date; m text := to_char(current_date, 'YYYY-MM'); av int; auto boolean; n int; mois text;
begin
  insert into prive.passages (jour) values (j) on conflict do nothing; if not found then return; end if;
  select coalesce(rappel_fin, 30), coalesce(loyers_auto, '') = 'oui' into av, auto from public.reglages where id = 'agence'; av := coalesce(av, 30);
  if auto then
    mois := (array['janvier','février','mars','avril','mai','juin','juillet','août','septembre','octobre','novembre','décembre'])[extract(month from j)::int] || ' ' || extract(year from j);
    for x in select l.*, c.nom client, b.titre bien, b.agence_id ag from public.locations l join public.clients c on c.id = l.client_id join public.biens b on b.id = l.bien_id
      where not l.demo and l.debut <= j and (l.fin is null or l.fin > j) and not exists (select 1 from public.factures f where f.location_id = l.id and f.mois = m and f.statut <> 'Annulé') loop
      begin
        insert into public.factures (type, agence_id, client_id, bien_id, location_id, mois, destinataire, objet, date, echeance, lignes, statut)
        values ('Facture', x.ag, x.client_id, x.bien_id, x.id, m, x.client, 'Loyer ' || mois, j, greatest(j, (m || '-' || lpad(coalesce(x.echeance, 5)::text, 2, '0'))::date),
          jsonb_build_array(jsonb_build_object('libelle', concat_ws(', ', 'Loyer mensuel', x.bien, x.lot), 'qte', 1, 'prix', x.loyer)), 'Envoyé');
      exception when others then raise warning 'loyer automatique : %', sqlerrm; end;
    end loop;
  end if;
  for x in select l.id, l.fin, c.nom, b.titre, b.agence_id ag, l.employe_id from public.locations l join public.clients c on c.id = l.client_id join public.biens b on b.id = l.bien_id where l.fin between j and j + av loop
    perform prive.previens(prive.concernes(x.ag, 'locations', 'm') || prive.compte_employe(x.employe_id), 'Fin de bail le ' || to_char(x.fin, 'DD/MM/YYYY'), x.nom || ', ' || x.titre, 'locations', 'bail:' || x.id || ':' || x.fin); end loop;
  for x in select a.id, a.fin, a.numero, b.titre, a.agence_id ag, a.employe_id from public.mandats a join public.biens b on b.id = a.bien_id where a.resilie is null and a.fin between j and j + av loop
    perform prive.previens(prive.concernes(x.ag, 'visites', 'm') || prive.compte_employe(x.employe_id), 'Fin de mandat le ' || to_char(x.fin, 'DD/MM/YYYY'), x.numero || ', ' || x.titre, 'offres', 'mandat:' || x.id || ':' || x.fin); end loop;
  for x in select f.agence_id ag, count(*) nb from public.factures f where f.type = 'Facture' and f.statut = 'Envoyé' and f.echeance = j - 1 and f.paye < f.total group by 1 loop
    perform prive.previens(prive.concernes(x.ag, 'factures', 'm'), case when x.nb = 1 then 'Une facture en retard' else x.nb || ' factures en retard' end, 'Leur échéance est passée hier.', 'recouvrement', 'retard:' || x.ag || ':' || j); end loop;
  for x in select f.id, f.objet, f.client_id, f.total - f.paye du, f.agence_id ag from public.factures f where f.type = 'Facture' and f.statut = 'Envoyé' and f.echeance = j + 2 and f.paye < f.total loop
    perform prive.previens(prive.compte_client(x.client_id), 'Paiement à faire', x.objet || ', ' || prive.somme(x.du, x.ag) || ' avant deux jours', 'factures', 'rappel:' || x.id); end loop;
  for x in select e.user_id, count(*) nb, min(t.titre) titre from public.taches t join public.employes e on e.id = t.employe_id where t.statut <> 'Faite' and t.date <= j and e.user_id is not null group by 1 loop
    perform prive.previens(array[x.user_id], case when x.nb = 1 then 'Une tâche pour aujourd''hui' else x.nb || ' tâches pour aujourd''hui' end, x.titre, 'taches', 'taches:' || j); end loop;
  for x in select e.user_id, count(*) nb from public.relances r join public.employes e on e.id = r.employe_id where not r.fait and r.date <= j and e.user_id is not null group by 1 loop
    perform prive.previens(array[x.user_id], case when x.nb = 1 then 'Un client à relancer' else x.nb || ' clients à relancer' end, 'Prévu aujourd''hui ou avant.', 'accueil', 'relances:' || j); end loop;
  for x in select d.id, d.libelle, d.echeance, d.agence_id ag from public.declarations d where d.statut = 'À préparer' and d.echeance between j and j + 5 loop
    perform prive.previens(prive.concernes(x.ag, 'compta', 'm'), 'Déclaration à faire avant le ' || to_char(x.echeance, 'DD/MM'), x.libelle, 'declarations', 'decl:' || x.id); end loop;
  insert into prive.fichiers_a_supprimer select 'documents', donnees ->> 'fichier' from public.corbeille where cree < now() - interval '30 days' and donnees ->> 'fichier' is not null on conflict do nothing;
  delete from public.corbeille where cree < now() - interval '30 days';
  delete from public.notifications where cree < now() - interval '60 days';
  delete from prive.passages where jour < j - 60;
  perform prive.reveille();
end $$;
-- Si le minuteur de la base n'existe pas, la première personne qui ouvre l'application lance le travail du jour
create function public.passage() returns void language plpgsql security definer set search_path = '' as $$
begin if prive.est_membre() and not exists (select 1 from prive.passages where jour = current_date) then perform prive.quotidien(); end if; end $$;
do $$ begin
  if exists (select 1 from pg_available_extensions where name = 'pg_net') then create extension if not exists pg_net; end if;
  if exists (select 1 from pg_available_extensions where name = 'pg_cron') then
    create extension if not exists pg_cron;
    execute $q$select cron.schedule('nby-quotidien', '5 5 * * *', 'select prive.quotidien()')$q$;
  end if;
end $$;

/* ---------- 9. Journal, corbeille et temps réel ---------- */
do $$ declare t text; begin
  foreach t in array array['taches','modeles'] loop
    execute format('create trigger zz_audit after insert or update or delete on public.%I for each row execute function prive.audite()', t);
    execute format('alter publication supabase_realtime add table public.%I', t);
  end loop;
  for t in select c.relname from pg_class c where c.relnamespace = 'public'::regnamespace and c.relkind = 'r'
    and c.relname not in ('activation','journal','audit','membres','profils','reglages','notifications','abonnements_push','corbeille','transferts','sauvegardes')
    and exists (select 1 from pg_attribute where attrelid = c.oid and attname = 'id') loop
    execute format('create trigger zz_corbeille after delete on public.%I for each row execute function prive.jette()', t);
    execute format('create trigger zz_corbeille_lien after update on public.%I for each row when (pg_trigger_depth() > 0) execute function prive.jette()', t);
  end loop;
end $$;

revoke all on all functions in schema prive from public, anon;
revoke all on function public.push_abonner(text, text, text), public.push_desabonner(text), public.push_lot(text), public.push_cles(text, text), public.push_mort(text), public.restaurer(bigint), public.vider_corbeille(bigint), public.ma_recherche(jsonb), public.passage() from public, anon, authenticated;
grant execute on function public.push_abonner(text, text, text), public.push_desabonner(text), public.restaurer(bigint), public.vider_corbeille(bigint), public.ma_recherche(jsonb), public.passage() to authenticated;
grant execute on function public.push_lot(text), public.push_cles(text, text), public.push_mort(text) to service_role;

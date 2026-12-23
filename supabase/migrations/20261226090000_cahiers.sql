-- Cahiers des charges : protections, profils métier, préférences, alertes par palier, copies automatiques, suivi des erreurs.
-- Tout est ajouté sans rien retirer. Pour revenir en arrière : supabase/retour/20261226090000_cahiers_retour.sql

/* ---------- 1. Profils métier et présentation ---------- */
alter table public.membres add column metiers text[] not null default '{}'
  check (metiers <@ array['direction','responsable','agent','gestionnaire','comptable','systeme']);
create function public.definir_metiers(p_user uuid, p_metiers text[]) returns void language plpgsql security definer set search_path = '' as $$
begin
  if not prive.peut_gerer(p_user) and not (p_user = auth.uid() and prive.est_responsable()) then raise exception 'Vous ne pouvez pas modifier cet accès.'; end if;
  if exists (select 1 from public.membres where user_id = p_user and role = 'client') then raise exception 'Un compte client n''a pas de profil métier.'; end if;
  update public.membres set metiers = array(select distinct unnest(coalesce(p_metiers, '{}'))) where user_id = p_user;
end $$;
alter table public.agences add column presentation text check (presentation in ('nouvelle','classique'));

create table public.preferences (
  user_id uuid primary key default auth.uid() references auth.users(id) on delete cascade,
  notif jsonb not null default '{}', favoris jsonb not null default '[]' check (jsonb_typeof(favoris) = 'array' and jsonb_array_length(favoris) <= 3),
  presentation text check (presentation in ('nouvelle','classique'))
);
alter table public.preferences enable row level security;
revoke all on public.preferences from anon, authenticated;
grant select, insert, update on public.preferences to authenticated; grant all on public.preferences to service_role;
create policy "lire" on public.preferences for select to authenticated using (user_id = (select auth.uid()));
create policy "créer" on public.preferences for insert to authenticated with check (user_id = (select auth.uid()));
create policy "modifier" on public.preferences for update to authenticated using (user_id = (select auth.uid())) with check (user_id = (select auth.uid()));

/* ---------- 2. Droits « valider » (v) et « exporter » (e) ---------- */
-- Personne ne perd rien : qui voit peut exporter, qui validait les commissions les valide encore
update public.membres m set droits = (select coalesce(jsonb_object_agg(k, v || case when v ~ 'l' and v !~ 'e' then 'e' else '' end
    || case when k = 'ventes' and v ~ 'm' and coalesce(m.droits ->> 'finances', '') ~ 'c' and v !~ 'v' then 'v' else '' end), '{}') from jsonb_each_text(m.droits) t(k, v))
  where role = 'standard';
create or replace function prive.droits_defaut(r text) returns jsonb language sql immutable set search_path = '' as $$
select case r when 'standard' then '{"biens":"lme","clients":"lcme","locations":"l","visites":"lcmse","messages":"lcms","ventes":"lc","plaintes":"lcm","travaux":"l","employes":"l","factures":"l","stock":"l"}' else '{}' end::jsonb $$;
do $$ declare d text; n text; begin
  -- La direction répond aux demandes de dépense, ainsi que toute personne qui a reçu le droit de valider ; jamais sa propre demande
  d := pg_get_functiondef('prive.verifie_demande()'::regprocedure);
  n := replace(d, 'if not prive.est_responsable() then raise exception ''Seule la direction peut répondre à cette demande.''; end if;',
    'if not prive.est_responsable() and not (prive.droit(''finances'',''v'') and old.cree_par is distinct from auth.uid()) then raise exception ''Seule la direction peut répondre à cette demande.''; end if;');
  if n = d then raise exception 'verifie_demande'; end if; execute n;
  -- Valider une commission demande le droit « valider » sur les ventes
  d := pg_get_functiondef('prive.verifie_commission()'::regprocedure);
  n := replace(d, 'if not libre and (new.part <> old.part or new.com_statut <> old.com_statut)', 'if new.com_statut = ''Validée'' and old.com_statut = ''Due'' and auth.uid() is not null and pg_trigger_depth() = 1 and not prive.droit(''ventes'',''v'') then raise exception ''Vous n''''avez pas le droit de valider les commissions.''; end if;
    if not libre and (new.part <> old.part or new.com_statut <> old.com_statut) and not (new.part = old.part and old.com_statut = ''Due'' and new.com_statut = ''Validée'')');
  if n = d then raise exception 'verifie_commission'; end if; execute n;
  -- Une opération annulée ne figure plus dans l'espace du client
  d := pg_get_functiondef('prive.espace_client()'::regprocedure);
  n := replace(d, 'where m.client_id = moi and (', 'where m.client_id = moi and m.categorie <> ''Annulation'' and (');
  if n = d then raise exception 'espace_client'; end if; execute n;
end $$;
drop policy "modifier" on public.demandes_depense;
create policy "modifier" on public.demandes_depense for update to authenticated
  using ((select prive.est_responsable()) or ((select prive.droit('finances','v')) and agence_id in (select prive.mes_agences())))
  with check ((select prive.est_responsable()) or ((select prive.droit('finances','v')) and agence_id in (select prive.mes_agences())));

/* ---------- 3. Double vérification obligatoire pour les accès sensibles, à partir d'une date ---------- */
alter table public.reglages add column mfa_des date;
update public.reglages set mfa_des = '2027-01-15' where id = 'agence';
create function prive.sensible(m public.membres) returns boolean language sql immutable set search_path = '' as $$
select m.role in ('responsable','administrateur') or (m.role = 'standard' and (strpos(coalesce(m.droits ->> 'finances', ''), 'c') > 0 or strpos(coalesce(m.droits ->> 'compta', ''), 'c') > 0)) $$;
create function prive.double_exigee(u uuid) returns boolean language sql stable security definer set search_path = '' as $$
select exists (select 1 from public.membres m, public.reglages r where m.user_id = u and r.id = 'agence' and current_date >= r.mfa_des and prive.sensible(m)) $$;
create or replace function prive.qui() returns uuid language sql stable security definer set search_path = '' as $$
select auth.uid() where coalesce(auth.jwt() ->> 'aal', 'aal1') = 'aal2'
  or not (exists (select 1 from auth.mfa_factors f where f.user_id = auth.uid() and f.status = 'verified') or prive.double_exigee(auth.uid())) $$;
create function public.mon_acces() returns jsonb language sql stable security definer set search_path = '' as $$
select jsonb_build_object('double', prive.double_exigee(m.user_id), 'des', case when prive.sensible(m) then r.mfa_des end, 'sensible', prive.sensible(m))
from public.membres m, public.reglages r where m.user_id = auth.uid() and r.id = 'agence' $$;

/* ---------- 4. Pièces comptables : annuler, jamais supprimer ---------- */
alter table public.mouvements add column if not exists annule_le timestamptz, add column if not exists annule_par text, add column if not exists annule_motif text, add column if not exists origine jsonb, add column if not exists contre_id text;
create unique index if not exists mouvements_contre_id on public.mouvements (contre_id);
create function prive.annule() returns text language sql stable set search_path = '' as $$ select coalesce(current_setting('prive.annulation', true), '') $$;
-- Pendant une annulation, les deux lignes sont posées telles quelles, sans rejouer les contrôles d'une saisie
do $$ declare x record; begin
  for x in select t.tgname n, pg_get_triggerdef(t.oid) d from pg_trigger t where t.tgrelid = 'public.mouvements'::regclass and not t.tgisinternal
    and t.tgname in ('a_tampon','b_prepare','c_depense','z_controle','solde','z_suite','zz_annonce','zz_audit','zz_corbeille') loop
    execute format('drop trigger %I on public.mouvements', x.n);
    execute replace(x.d, 'FOR EACH ROW EXECUTE', 'FOR EACH ROW WHEN (prive.annule() ' || case when x.n in ('z_controle','zz_audit','zz_corbeille') then '= ''''' else '<> ''oui''' end || ') EXECUTE');
  end loop;
end $$;
create function prive.garde_piece() returns trigger language plpgsql security definer set search_path = '' as $$
begin
  if auth.uid() is null or pg_trigger_depth() > 1 or prive.annule() <> '' or coalesce(current_setting('prive.restaure', true), '') = 'oui' then return case when tg_op = 'DELETE' then old else new end; end if;
  if tg_table_name = 'ecritures' then raise exception 'Une écriture enregistrée ne change plus. Passez une écriture d''extourne.'; end if;
  if tg_table_name = 'mouvements' and tg_op = 'UPDATE' then
    if old.annule_le is not null or old.contre_id is not null then raise exception 'Cette opération est annulée. Elle ne change plus.'; end if;
    new.annule_le := null; new.annule_par := null; new.annule_motif := null; new.origine := null; new.contre_id := null; return new;
  end if;
  if tg_op = 'DELETE' and not old.demo then raise exception 'Une pièce numérotée ne se supprime pas. Annulez-la : elle garde son numéro.'; end if;
  return old;
end $$;
create trigger aa_piece before update or delete on public.mouvements for each row execute function prive.garde_piece();
create trigger aa_piece before delete on public.factures for each row execute function prive.garde_piece();
create trigger aa_piece before update or delete on public.ecritures for each row execute function prive.garde_piece();
create function prive.garde_ajout() returns trigger language plpgsql set search_path = '' as $$
begin
  if auth.uid() is not null and pg_trigger_depth() = 1 and prive.annule() = '' and new.categorie = 'Annulation' then raise exception 'Ce motif ne se choisit pas ici.'; end if;
  if prive.annule() = '' and coalesce(current_setting('prive.restaure', true), '') <> 'oui' then new.annule_le := null; new.annule_par := null; new.annule_motif := null; new.origine := null; new.contre_id := null; end if;
  return new;
end $$;
create trigger aa_ajout before insert on public.mouvements for each row execute function prive.garde_ajout();

alter table public.audit drop constraint audit_action_check;
alter table public.audit add constraint audit_action_check check (action in ('ajout','modification','suppression','restauration','annulation','connexion','deconnexion','export','compte_cree','compte_retire','mot_de_passe','double_retiree'));

-- L'opération annulée garde son numéro, sa date et son montant ; une ligne inverse, datée du jour, remet la caisse à niveau.
-- Le loyer, la facture ou l'achat qu'elle réglait redevient à payer.
create function public.annuler_mouvement(p_id text, p_motif text) returns text language plpgsql security definer set search_path = '' as $$
declare m public.mouvements; l public.mouvements[]; o jsonb; jour date := current_date; f date; premier text; nom text := prive.nom_complet(auth.uid()); motif text := left(trim(coalesce(p_motif, '')), 300); champs text;
begin
  select * into m from public.mouvements where id = p_id for update;
  if m.id is null or not prive.droit('finances','s') or not (prive.est_responsable() or m.agence_id in (select prive.mes_agences())) then raise exception 'Vous ne pouvez pas annuler cette opération.'; end if;
  if m.annule_le is not null or m.contre_id is not null then raise exception 'Cette opération est déjà annulée.'; end if;
  if m.cloture_id is not null then raise exception 'Cette ligne vient d''une clôture de caisse. Supprimez la clôture.'; end if;
  if length(motif) < 3 then raise exception 'Dites pourquoi vous annulez cette opération.'; end if;
  select array_agg(x order by x.id = p_id desc, x.id) into l from public.mouvements x where x.id = p_id or (m.transfert is not null and x.transfert = m.transfert);
  select max(date) into f from public.clotures where agence_id = m.agence_id; if f >= jour then jour := f + 1; end if;
  perform set_config('prive.annulation', 'sup', true);
  delete from public.mouvements where id = p_id;
  perform set_config('prive.annulation', 'oui', true);
  foreach m in array l loop
    o := jsonb_strip_nulls(jsonb_build_object('categorie', m.categorie, 'facture_id', m.facture_id, 'location_id', m.location_id, 'mois', m.mois, 'achat_id', m.achat_id, 'appel_id', m.appel_id, 'declaration_id', m.declaration_id, 'demande_id', m.demande_id, 'transfert', m.transfert, 'employe_id', m.employe_id, 'copro_id', m.copro_id, 'detail', to_jsonb(m) -> 'detail'));
    m := jsonb_populate_record(m, '{"facture_id":null,"location_id":null,"mois":null,"achat_id":null,"appel_id":null,"declaration_id":null,"demande_id":null,"transfert":null,"employe_id":null,"copro_id":null,"travaux_id":null,"vente_id":null,"avance_id":null,"categorie":"Annulation"}');
    m.origine := o; m.annule_le := now(); m.annule_par := nom; m.annule_motif := motif;
    insert into public.mouvements select m.*;
    insert into public.audit (par, par_nom, par_role, action, objet, fiche, libelle, contexte, details, pourquoi, page, agence_id, agence, ip, appareil)
    values (auth.uid(), nom, (select role from public.membres where user_id = auth.uid()), 'annulation', 'mouvements', m.id, concat_ws(', ', m.numero, m.libelle), jsonb_strip_nulls(jsonb_build_object('genre', m.sens, 'client', prive.nom_lie('client_id', m.client_id))),
      jsonb_build_array(jsonb_build_object('c', 'montant', 'n', m.montant::text)), motif, prive.decode(prive.entete('x-page')), m.agence_id, (select a.nom from public.agences a where a.id = m.agence_id), prive.ip(), left(prive.entete('user-agent'), 300));
    m.contre_id := m.id; m.libelle := left('Annulation de ' || coalesce(m.numero || ', ', '') || m.libelle, 300); m.origine := null; m.annule_le := null; m.annule_par := null; m.annule_motif := motif;
    m.id := gen_random_uuid()::text; m.numero := prive.numero('ANN', jour); m.date := jour; m.sens := case m.sens when 'Encaissement' then 'Décaissement' else 'Encaissement' end; m.cree := now(); m.cree_par := auth.uid();
    insert into public.mouvements select m.*;
    premier := coalesce(premier, m.id);
  end loop;
  perform set_config('prive.annulation', '', true);
  if not l[1].demo then perform prive.previens(prive.direction(l[1].agence_id), 'Opération annulée', concat_ws(', ', l[1].numero, prive.somme(l[1].montant, l[1].agence_id), motif), 'finances/' || l[1].id, null, 'alerte'); end if;
  return premier;
end $$;

alter table public.ecritures add column if not exists extourne_de text references public.ecritures(id) on delete restrict;
create unique index if not exists ecritures_extourne_de on public.ecritures (extourne_de);
create function public.extourner(p_id text, p_motif text) returns text language plpgsql security definer set search_path = '' as $$
declare e public.ecritures; i text;
begin
  select * into e from public.ecritures where id = p_id;
  if e.id is null or not prive.droit('compta','c') or not (prive.est_responsable() or e.agence_id in (select prive.mes_agences())) then raise exception 'Vous ne pouvez pas extourner cette écriture.'; end if;
  if e.extourne_de is not null then raise exception 'Cette écriture est déjà une extourne.'; end if;
  if exists (select 1 from public.ecritures where extourne_de = p_id) then raise exception 'Cette écriture est déjà extournée.'; end if;
  insert into public.ecritures (agence_id, date, libelle, piece, lignes, extourne_de) values (e.agence_id, current_date, left('Extourne : ' || e.libelle || coalesce(', ' || nullif(trim(p_motif), ''), ''), 300), e.piece,
    (select jsonb_agg(x || jsonb_build_object('debit', coalesce(x -> 'credit', '0'), 'credit', coalesce(x -> 'debit', '0'))) from jsonb_array_elements(e.lignes) x), p_id) returning id into i;
  return i;
end $$;

/* ---------- 5. Date et auteur de la dernière modification ---------- */
create function prive.modifie() returns trigger language plpgsql set search_path = '' as $$
begin
  if to_jsonb(new) - 'modifie_le' - 'modifie_par' is distinct from to_jsonb(old) - 'modifie_le' - 'modifie_par' then new.modifie_le := now(); new.modifie_par := auth.uid();
  else new.modifie_le := old.modifie_le; new.modifie_par := old.modifie_par; end if;
  return new;
end $$;
do $$ declare t text; d text; n text; begin
  for t in select c.relname from pg_class c where c.relnamespace = 'public'::regnamespace and c.relkind = 'r'
    and c.relname not in ('activation','audit','journal','corbeille','notifications','abonnements_push','communiques_lus','signatures','sauvegardes','preferences','pieces_jointes') loop
    execute format('alter table public.%I add column modifie_le timestamptz, add column modifie_par uuid', t);
    execute format('create trigger zz_modifie before update on public.%I for each row execute function prive.modifie()', t);
  end loop;
  d := pg_get_functiondef('prive.audite()'::regprocedure);
  n := replace(d, 'continue when k in (''id'',', 'continue when k in (''modifie_le'',''modifie_par'',''id'',');
  if n = d then raise exception 'audite'; end if; execute n;
end $$;

/* ---------- 6. Préférences de notification, nouvel appareil, erreurs ---------- */
create function prive.famille(p_lien text) returns text language sql immutable set search_path = '' as $$
select case when l in ('recouvrement','factures','declares','finances','recus','validation','declarations','caisse','tresorerie') then 'argent'
  when l in ('locations','offres','revisions','departs') then 'baux' when l in ('taches','accueil','visites') then 'agenda'
  when l in ('plaintes','messages','annonces','recherche','avis') then 'clients' when l in ('rh','communiques','transferts') then 'equipe' else 'autre' end from (select split_part(coalesce(p_lien, ''), '/', 1) l) x $$;
do $$ declare d text; n text; begin
  d := pg_get_functiondef('prive.previens(uuid[],text,text,text,text,text,boolean)'::regprocedure);
  n := replace(d, 'where user_id = u and actif)', 'where user_id = u and actif) and (p_genre = ''alerte'' or not exists (select 1 from public.preferences f where f.user_id = u and f.notif ->> prive.famille(p_lien) = ''non''))');
  if n = d then raise exception 'previens'; end if; execute n;
end $$;
create table prive.appareils (user_id uuid not null references auth.users(id) on delete cascade, empreinte text not null, vu timestamptz not null default now(), primary key (user_id, empreinte));
alter table prive.appareils enable row level security;
create function prive.appareil_connu(u uuid) returns void language plpgsql security definer set search_path = '' as $$
declare a text := coalesce(prive.entete('user-agent'), ''); e text; premier boolean; neuf boolean;
begin
  if a = '' then return; end if;
  -- Une mise à jour du navigateur ne change pas l'appareil
  e := md5(regexp_replace(a, '[0-9]+([._][0-9]+)*', '', 'g'));
  premier := not exists (select 1 from prive.appareils where user_id = u);
  insert into prive.appareils values (u, e) on conflict (user_id, empreinte) do update set vu = now() returning xmax = 0 into neuf;
  if neuf and not premier then
    perform prive.previens(array[u], 'Connexion depuis un nouvel appareil', case when a ~ 'iPhone' then 'iPhone' when a ~ 'iPad' then 'iPad' when a ~ 'Android' then 'Appareil Android' when a ~ 'Windows' then 'Ordinateur Windows' when a ~ 'Mac' then 'Ordinateur Mac' else 'Appareil inconnu' end
      || '. Si ce n''est pas vous, changez votre mot de passe et déconnectez vos autres appareils.', 'profil', null, 'alerte', true);
  end if;
exception when others then raise warning 'appareil : %', sqlerrm; end $$;
do $$ declare d text; n text; begin
  d := pg_get_functiondef('public.signale(text,text)'::regprocedure);
  n := replace(d, 'if p_quoi in (''connexion'',''deconnexion'',''export'') then', 'if p_quoi = ''connexion'' then perform prive.appareil_connu(u); end if;
  if p_quoi in (''connexion'',''deconnexion'',''export'') then');
  if n = d then raise exception 'signale'; end if; execute n;
end $$;
create table public.erreurs (cle text primary key, message text not null, page text, detail text, appareil text, nb int not null default 1, cree timestamptz not null default now(), dernier timestamptz not null default now());
alter table public.erreurs enable row level security;
revoke all on public.erreurs from anon, authenticated; grant select, delete on public.erreurs to authenticated; grant all on public.erreurs to service_role;
create policy "lire" on public.erreurs for select to authenticated using ((select prive.est_responsable()));
create policy "supprimer" on public.erreurs for delete to authenticated using ((select prive.est_responsable()));
-- Aucune donnée personnelle : ni nom, ni email, ni contenu de fiche
create function public.signaler_erreur(p_message text, p_page text, p_detail text) returns void language plpgsql security definer set search_path = '' as $$
declare m text := left(regexp_replace(coalesce(p_message, 'Erreur'), '[^\s@]+@[^\s@]+|\+?[0-9][0-9 ]{7,}', '…', 'g'), 300);
begin
  if auth.uid() is null or not exists (select 1 from public.membres where user_id = auth.uid() and actif) then return; end if;
  if (select count(*) from public.erreurs) >= 300 and not exists (select 1 from public.erreurs where cle = md5(m || coalesce(p_page, ''))) then return; end if;
  insert into public.erreurs (cle, message, page, detail, appareil) values (md5(m || coalesce(p_page, '')), m, left(p_page, 60), left(regexp_replace(coalesce(p_detail, ''), '[^\s@]+@[^\s@]+', '…', 'g'), 600), left(prive.entete('user-agent'), 300))
  on conflict (cle) do update set nb = public.erreurs.nb + 1, dernier = now(), appareil = excluded.appareil;
end $$;

/* ---------- 7. Copie automatique de chaque nuit, gardée 30 jours ---------- */
insert into storage.buckets (id, name, public) values ('sauvegardes', 'sauvegardes', false) on conflict (id) do nothing;
create policy "sauvegardes : lecture par la direction" on storage.objects for select to authenticated using (bucket_id = 'sauvegardes' and (select prive.est_responsable()));
create table public.copies (jour date primary key, nom text not null, taille bigint not null, fiches int not null, detail jsonb not null default '{}', cree timestamptz not null default now());
alter table public.copies enable row level security;
revoke all on public.copies from anon, authenticated; grant select on public.copies to authenticated; grant all on public.copies to service_role;
create policy "lire" on public.copies for select to authenticated using ((select prive.est_responsable()));
create function public.copie_base(p_secret text) returns jsonb language plpgsql security definer set search_path = '' as $$
declare t text; r jsonb := '{}'; x jsonb;
begin
  if p_secret is distinct from (select valeur from prive.secrets where cle = 'push') then raise exception 'Accès refusé.'; end if;
  if exists (select 1 from public.copies where jour = current_date) then return null; end if;
  for t in select c.relname from pg_class c where c.relnamespace = 'public'::regnamespace and c.relkind = 'r' and c.relname not in ('activation','abonnements_push','notifications','copies','erreurs') order by 1 loop
    execute format('select coalesce(jsonb_agg(to_jsonb(z)), ''[]'') from public.%I z', t) into x; r := r || jsonb_build_object(t, x);
  end loop;
  return jsonb_build_object('jour', current_date, 'tables', r);
end $$;
create function public.copie_faite(p_secret text, p_jour date, p_nom text, p_taille bigint, p_detail jsonb) returns jsonb language plpgsql security definer set search_path = '' as $$
declare v jsonb;
begin
  if p_secret is distinct from (select valeur from prive.secrets where cle = 'push') then raise exception 'Accès refusé.'; end if;
  insert into public.copies (jour, nom, taille, fiches, detail) values (p_jour, p_nom, p_taille, (select coalesce(sum(value::int), 0) from jsonb_each_text(p_detail)), p_detail) on conflict (jour) do nothing;
  with d as (delete from public.copies where jour < current_date - 30 returning nom) select coalesce(jsonb_agg(nom), '[]') into v from d;
  return v;
end $$;
create function public.espace_utilise() returns jsonb language plpgsql stable security definer set search_path = '' as $$
declare f bigint := 0;
begin
  if auth.uid() is not null and not prive.est_responsable() then raise exception 'Réservé à la direction.'; end if;
  begin execute 'select coalesce(sum((metadata ->> ''size'')::bigint), 0) from storage.objects' into f; exception when others then f := 0; end;
  return jsonb_build_object('base', pg_database_size(current_database()), 'base_max', 524288000, 'fichiers', f, 'fichiers_max', 1073741824);
end $$;
create function public.lancer_copie() returns void language plpgsql security definer set search_path = '' as $$
begin if not prive.est_responsable() then raise exception 'Réservé à la direction.'; end if; perform prive.reveille(); end $$;

/* ---------- 8. Travail du matin : paliers 90, 60 et 30 jours, impayés anciens, espace, copies ---------- */
do $$ declare d text; n text; begin
  d := pg_get_functiondef('prive.quotidien()'::regprocedure);
  n := replace(d, 'l.fin between j and j + av loop', 'l.fin between j and j + greatest(av, 90) loop');
  n := replace(n, 'a.fin between j and j + av loop', 'a.fin between j and j + greatest(av, 90) loop');
  n := replace(n, '''bail:'' || x.id || '':'' || x.fin)', '''bail:'' || x.id || '':'' || x.fin || case when x.fin <= j + av then '''' when x.fin <= j + 60 then '':60'' else '':90'' end)');
  n := replace(n, '''mandat:'' || x.id || '':'' || x.fin)', '''mandat:'' || x.id || '':'' || x.fin || case when x.fin <= j + av then '''' when x.fin <= j + 60 then '':60'' else '':90'' end)');
  -- Une pièce comptable ne disparaît jamais de la corbeille
  n := replace(n, 'where cree < now() - interval ''30 days''', 'where objet not in (''factures'',''mouvements'',''ecritures'',''clotures'') and cree < now() - interval ''30 days''');
  n := replace(n, 'delete from prive.passages where jour < j - 60;', 'delete from prive.passages where jour < j - 60;
  delete from public.erreurs where dernier < now() - interval ''60 days'';
  perform prive.alertes_direction(j);');
  if n !~ 'alertes_direction' or n !~ 'greatest\(av, 90\) loop.*greatest\(av, 90\) loop' or n !~ 'bail:[^;]*:90' or n !~ 'mandat:[^;]*:90' or n !~ 'not in \(''factures''' then raise exception 'quotidien'; end if;
  execute n;
end $$;
create function prive.alertes_direction(j date) returns void language plpgsql security definer set search_path = '' as $$
declare x record; e jsonb;
begin
  for x in select f.id, f.numero, f.destinataire, f.total - f.paye du, f.agence_id ag from public.factures f where not f.demo and f.type = 'Facture' and f.statut = 'Envoyé' and f.paye < f.total and f.echeance < j - 60 loop
    perform prive.previens(prive.direction(x.ag), 'Impayé de plus de 60 jours', concat_ws(', ', x.destinataire, prive.somme(x.du, x.ag)), 'recouvrement', 'impaye60:' || x.id, 'alerte'); end loop;
  e := public.espace_utilise();
  if (e ->> 'base')::numeric > 0.8 * (e ->> 'base_max')::numeric or (e ->> 'fichiers')::numeric > 0.8 * (e ->> 'fichiers_max')::numeric then
    perform prive.previens(prive.direction((select min(id) from public.agences)), 'Espace presque plein', 'Plus de 80 % de l''espace gratuit est utilisé. Voyez la page Sauvegarde.', 'sauvegarde', 'espace:' || to_char(j, 'IYYY-IW'), 'alerte'); end if;
  if exists (select 1 from public.copies) and not exists (select 1 from public.copies where jour >= j - 2) then
    perform prive.previens(prive.direction((select min(id) from public.agences)), 'Copie automatique en panne', 'Aucune copie depuis plus de deux jours. Faites une sauvegarde depuis la page Sauvegarde.', 'sauvegarde', 'copie:' || j, 'alerte'); end if;
exception when others then raise warning 'alertes : %', sqlerrm; end $$;

/* ---------- 9. Accès aux fonctions ---------- */
revoke all on all functions in schema prive from public, anon;
grant execute on function prive.annule() to authenticated, service_role;
revoke all on function public.definir_metiers(uuid, text[]), public.mon_acces(), public.annuler_mouvement(text, text), public.extourner(text, text), public.signaler_erreur(text, text, text), public.copie_base(text), public.copie_faite(text, date, text, bigint, jsonb), public.espace_utilise(), public.lancer_copie() from public, anon, authenticated;
grant execute on function public.definir_metiers(uuid, text[]), public.mon_acces(), public.annuler_mouvement(text, text), public.extourner(text, text), public.signaler_erreur(text, text, text), public.espace_utilise(), public.lancer_copie() to authenticated;
grant execute on function public.copie_base(text), public.copie_faite(text, date, text, bigint, jsonb) to service_role;

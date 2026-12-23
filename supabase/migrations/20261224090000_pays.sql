-- Un ou plusieurs pays : chaque agence dépend d'un pays (monnaie, taxes, cotisations, jours fériés),
-- un directeur pays voit toutes les agences de son pays, et les transferts entre agences sont suivis.

/* ---------- 1. Fiche Pays ---------- */
create table public.pays (
  id text primary key check (id ~ '^[A-Z]{2}$'),
  nom text not null check (length(btrim(nom)) between 2 and 80),
  devise text not null default 'FCFA' check (length(btrim(devise)) between 1 and 8),
  taux numeric not null default 1 check (taux > 0), -- valeur en FCFA d'une unité de la monnaie
  indicatif text not null check (indicatif ~ '^\+[0-9]{1,4}$'),
  fuseau text not null default 'Africa/Brazzaville',
  tva numeric check (tva between 0 and 100),
  cnss_salarie numeric check (cnss_salarie between 0 and 100),
  cnss_patronal numeric check (cnss_patronal between 0 and 100),
  jour_declaration int check (jour_declaration between 1 and 28),
  feries jsonb not null default '[]' check (jsonb_typeof(feries) = 'array'),
  loi text, notes text,
  cree timestamptz not null default now()
);
insert into public.pays (id, nom, devise, taux, indicatif, fuseau, cnss_salarie, cnss_patronal, jour_declaration, feries, loi)
select 'CG', 'Congo', 'FCFA', 1, '+242', 'Africa/Brazzaville', cnss_salarie, cnss_patronal, jour_declaration,
  '["01/01 Jour de l''an","Pâques+1 Lundi de Pâques","01/05 Fête du travail","Pâques+39 Ascension","Pâques+50 Lundi de Pentecôte","10/06 Réconciliation nationale","15/08 Fête nationale","01/11 Toussaint","28/11 Fête de la République","25/12 Noël"]'::jsonb,
  'Loi n° 37-2012' from public.reglages where id = 'agence'
union all select 'CG', 'Congo', 'FCFA', 1, '+242', 'Africa/Brazzaville', null, null, null, '[]'::jsonb, null where not exists (select 1 from public.reglages where id = 'agence');

alter table public.agences add column pays text not null default 'CG' references public.pays(id);
create index on public.agences (pays);

/* ---------- 2. Double vérification : tant que le second code manque, le compte ne voit rien ---------- */
create function prive.qui() returns uuid language sql stable security definer set search_path = '' as $$
select auth.uid() where coalesce(auth.jwt() ->> 'aal', 'aal1') = 'aal2'
  or not exists (select 1 from auth.mfa_factors f where f.user_id = auth.uid() and f.status = 'verified') $$;

/* ---------- 3. Rôle Directeur pays ---------- */
alter table public.membres drop constraint membres_role_check;
alter table public.membres add constraint membres_role_check
  check (role in ('responsable','dg','directeur_pays','administrateur','gestionnaire','comptable','caissier','agent','client'));

create or replace function prive.est_responsable() returns boolean language sql stable security definer set search_path = '' as
$$ select exists (select 1 from public.membres where user_id = (select prive.qui()) and actif and role in ('responsable','dg')) $$;
create function prive.est_directeur() returns boolean language sql stable security definer set search_path = '' as
$$ select exists (select 1 from public.membres where user_id = (select prive.qui()) and actif and role = 'directeur_pays') $$;
create or replace function prive.est_membre() returns boolean language sql stable security definer set search_path = '' as
$$ select exists (select 1 from public.membres where user_id = (select prive.qui()) and actif and role <> 'client') $$;
create or replace function prive.est_auditeur() returns boolean language sql stable security definer set search_path = '' as
$$ select exists (select 1 from public.membres where user_id = (select prive.qui()) and actif and role in ('responsable','dg','directeur_pays','administrateur')) $$;
create or replace function prive.est_gestion() returns boolean language sql stable security definer set search_path = '' as
$$ select exists (select 1 from public.membres where user_id = (select prive.qui()) and actif and role in ('responsable','dg','directeur_pays','administrateur','gestionnaire')) $$;
create or replace function prive.toute_agence() returns boolean language sql stable security definer set search_path = '' as
$$ select exists (select 1 from public.membres where user_id = (select prive.qui()) and actif
     and (role in ('responsable','dg','directeur_pays','administrateur') or (role <> 'client' and portee = 'agence'))) $$;
create or replace function prive.mon_agence() returns text language sql stable security definer set search_path = '' as
$$ select agence_id from public.membres where user_id = (select prive.qui()) and actif and role <> 'client' $$;
create or replace function prive.mon_client() returns text language sql stable security definer set search_path = '' as
$$ select client_id from public.membres where user_id = (select prive.qui()) and actif and role = 'client' $$;
create or replace function prive.mon_employe() returns text language sql stable security definer set search_path = '' as
$$ select id from public.employes where user_id = (select prive.qui()) $$;
create or replace function prive.droit(module text, action text) returns boolean language sql stable security definer set search_path = '' as $$
select exists (select 1 from public.membres m where m.user_id = (select prive.qui()) and m.actif and (
  m.role in ('responsable','dg')
  or (m.role <> 'client' and (module not in ('factures','finances') or action = 'l' or m.role in ('comptable','caissier'))
      and (m.role in ('directeur_pays','administrateur') or strpos(coalesce(m.droits ->> module, ''), action) > 0)))) $$;

-- Les agences que la personne connectée peut voir
create function prive.mes_agences() returns setof text language sql stable security definer set search_path = '' as $$
select a.id from public.agences a, public.membres m where m.user_id = (select prive.qui()) and m.actif and m.role <> 'client'
  and (m.role in ('responsable','dg') or a.id = m.agence_id
    or (m.role = 'directeur_pays' and a.pays = (select pays from public.agences where id = m.agence_id))) $$;
create function prive.devise(p_agence text) returns text language sql stable security definer set search_path = '' as
$$ select coalesce((select p.devise from public.agences a join public.pays p on p.id = a.pays where a.id = p_agence), 'FCFA') $$;

create or replace function prive.peut_donner(r text, agence text) returns boolean language sql stable security definer set search_path = '' as $$
select exists (select 1 from public.membres moi where moi.user_id = (select prive.qui()) and moi.actif
  and (moi.role = 'responsable' or (moi.role = 'dg' and r <> 'responsable')
    or (moi.role = 'directeur_pays' and agence in (select prive.mes_agences()) and r in ('administrateur','gestionnaire','comptable','caissier','agent','client'))
    or (moi.role = 'administrateur' and agence = moi.agence_id and r in ('gestionnaire','comptable','caissier','agent','client')))) $$;
create or replace function prive.peut_gerer(cible uuid) returns boolean language sql stable security definer set search_path = '' as $$
select exists (select 1 from public.membres moi, public.membres c where moi.user_id = (select prive.qui()) and moi.actif and c.user_id = cible and c.user_id <> moi.user_id
  and (moi.role = 'responsable' or (moi.role = 'dg' and c.role <> 'responsable')
    or (moi.role = 'directeur_pays' and c.agence_id in (select prive.mes_agences()) and c.role not in ('responsable','dg','directeur_pays'))
    or (moi.role = 'administrateur' and c.agence_id = moi.agence_id and c.role not in ('responsable','dg','directeur_pays','administrateur')))) $$;

-- Les fonctions et règles existantes comparaient à une seule agence : elles acceptent maintenant toutes celles de la personne
do $$
declare f record; p record; d text; n int := 0; m text := 'agence_id = ( SELECT prive.mon_agence() AS mon_agence)'; v text := 'agence_id IN ( SELECT prive.mes_agences() AS mes_agences)';
begin
  for f in select q.oid, pg_get_functiondef(q.oid) t from pg_proc q join pg_namespace s on s.oid = q.pronamespace
    where s.nspname in ('prive','public') and q.prokind = 'f' and q.prosrc ~ 'agence_id = prive\.mon_agence\(\)' loop
    execute replace(f.t, 'agence_id = prive.mon_agence()', 'agence_id in (select prive.mes_agences())');
  end loop;
  for p in select * from pg_policies where schemaname in ('public','storage') and (coalesce(qual, '') || coalesce(with_check, '')) like '%mon_agence%' loop
    execute format('alter policy %I on %I.%I', p.policyname, p.schemaname, p.tablename)
      || case when p.qual is not null then ' using (' || replace(p.qual, m, v) || ')' else '' end
      || case when p.with_check is not null then ' with check (' || replace(p.with_check, m, v) || ')' else '' end;
    n := n + 1;
  end loop;
  if n = 0 or exists (select 1 from pg_policies where schemaname in ('public','storage') and (coalesce(qual, '') || coalesce(with_check, '')) like '%mon_agence%')
    then raise exception 'Règles d''accès non converties.'; end if;

  -- Un directeur pays déplace un employé entre les agences de son pays ; les montants sont dits dans la monnaie de l'agence
  for f in select x.nom, x.a, x.b, pg_get_functiondef(x.nom::regprocedure) t from (values
    ('prive.applique_carriere()', 'not prive.est_responsable()', 'not (prive.est_responsable() or (prive.est_directeur() and new.agence_id in (select prive.mes_agences()) and e.agence_id in (select prive.mes_agences())))'),
    ('prive.annule_carriere()', 'not prive.est_responsable()', 'not (prive.est_responsable() or (prive.est_directeur() and old.agence_id in (select prive.mes_agences()) and old.ancienne_agence in (select prive.mes_agences())))'),
    ('prive.controle_mouvement()', '(% FCFA).'', du', '(% %).'', du, prive.devise(new.agence_id)'),
    ('prive.controle_mouvement()', 'select seuil_depense into seuil from public.reglages where id = ''agence'';', 'select round(r.seuil_depense / p.taux) into seuil from public.reglages r, public.agences a join public.pays p on p.id = a.pays where r.id = ''agence'' and a.id = new.agence_id;'),
    ('prive.controle_mouvement()', 'Au-dessus de %s FCFA,', 'Au-dessus de %s %s,'),
    ('prive.controle_mouvement()', '''FM999,999,999,999''), '','', '' '')', '''FM999,999,999,999''), '','', '' ''), prive.devise(new.agence_id)'),
    ('public.transferer_fonds(text,text,text,bigint,date,text)', '(% FCFA).'', s', '(% %).'', s, prive.devise(p_agence)')) x(nom, a, b) loop
    d := pg_get_functiondef(f.nom::regprocedure);
    if strpos(d, f.a) = 0 then raise exception 'Fonction % : texte attendu introuvable.', f.nom; end if;
    execute replace(d, f.a, f.b);
  end loop;
end $$;

alter table public.pays enable row level security;
revoke all on public.pays from anon, authenticated;
grant select, insert, update, delete on public.pays to authenticated;
create policy "lire" on public.pays for select to authenticated using ((select prive.est_membre()));
create policy "écrire" on public.pays for all to authenticated using ((select prive.est_responsable())) with check ((select prive.est_responsable()));

/* ---------- 4. Transferts entre agences : argent, employé, matériel, client ---------- */
create table public.transferts (
  id text primary key default gen_random_uuid()::text,
  nature text not null check (nature in ('Argent','Employé','Matériel','Client')),
  de_agence text not null references public.agences(id) on delete restrict,
  vers_agence text not null references public.agences(id) on delete restrict,
  objet text not null, quantite numeric, montant bigint, montant_recu bigint, devise text, devise_recue text,
  date date not null default current_date, motif text, auteur text, cree_par uuid, cree timestamptz not null default now(),
  check (de_agence <> vers_agence)
);
create index on public.transferts (de_agence); create index on public.transferts (vers_agence);
alter table public.transferts enable row level security;
revoke all on public.transferts from anon, authenticated;
grant select on public.transferts to authenticated;
create policy "lire" on public.transferts for select to authenticated using ((select prive.est_responsable())
  or ((select prive.est_gestion()) or (select prive.droit('finances','l'))) and (de_agence in (select prive.mes_agences()) or vers_agence in (select prive.mes_agences())));

create function public.transferer(p jsonb) returns text language plpgsql security definer set search_path = '' as $$
declare a text := p ->> 'de'; b text := p ->> 'vers'; nat text := p ->> 'nature'; j date := coalesce((p ->> 'date')::date, current_date); mo text := nullif(btrim(p ->> 'motif'), '');
  m bigint; r bigint; s bigint; t text := gen_random_uuid()::text; q numeric; o text; na text; nb text; da text := prive.devise(a); db text := prive.devise(b);
  ar public.articles; ar2 text; e public.employes; c public.clients;
begin
  if not (prive.est_responsable() or prive.est_directeur()) then raise exception 'Seule la direction peut faire un transfert entre agences.'; end if;
  if a is null or b is null or a = b then raise exception 'Choisissez deux agences différentes.'; end if;
  if (select count(*) from public.agences where id in (a, b) and id in (select prive.mes_agences())) <> 2 then raise exception 'Vous ne gérez pas ces deux agences.'; end if;
  select nom into na from public.agences where id = a; select nom into nb from public.agences where id = b;
  if nat = 'Argent' then
    m := (p ->> 'montant')::bigint; if coalesce(m, 0) <= 0 then raise exception 'Indiquez un montant.'; end if;
    r := coalesce(nullif((p ->> 'recu')::bigint, 0), (select round(m * x.taux / y.taux) from public.pays x, public.pays y where x.id = (select pays from public.agences where id = a) and y.id = (select pays from public.agences where id = b)));
    if da = db then r := m; end if;
    perform pg_advisory_xact_lock(hashtext('transfert' || a));
    select coalesce(sum(case sens when 'Encaissement' then montant else -montant end), 0) into s from public.mouvements where agence_id = a and (mode = p ->> 'mode' or (p ->> 'mode' = 'Virement bancaire' and mode = 'Chèque'));
    if s < m then raise exception 'Il n''y a pas assez sur ce compte (% %).', s, da; end if;
    perform set_config('prive.transfert', 'oui', true);
    insert into public.mouvements (sens, agence_id, date, montant, mode, categorie, libelle, reference, transfert) values
      ('Décaissement', a, j, m, p ->> 'mode', 'Transfert interne', 'Transfert vers ' || nb, nullif(p ->> 'reference', ''), t),
      ('Encaissement', b, j, r, coalesce(nullif(p ->> 'mode_recu', ''), p ->> 'mode'), 'Transfert interne', 'Transfert depuis ' || na, nullif(p ->> 'reference', ''), t);
    perform set_config('prive.transfert', '', true);
    o := 'Argent, ' || lower(p ->> 'mode');
  elsif nat = 'Employé' then
    select * into e from public.employes where id = p ->> 'fiche' and agence_id = a; if not found then raise exception 'Choisissez un employé de cette agence.'; end if;
    insert into public.carrieres (employe_id, type, date, agence_id, motif) values (e.id, 'Mutation', j, b, coalesce(mo, 'Transfert vers ' || nb));
    o := e.nom;
  elsif nat = 'Matériel' then
    q := (p ->> 'quantite')::numeric; if coalesce(q, 0) <= 0 then raise exception 'Indiquez une quantité.'; end if;
    select * into ar from public.articles where id = p ->> 'fiche' and agence_id = a for update; if not found then raise exception 'Choisissez un article de cette agence.'; end if;
    if ar.quantite < q then raise exception 'Il ne reste que % en stock.', ar.quantite; end if;
    select id into ar2 from public.articles where agence_id = b and lower(nom) = lower(ar.nom) limit 1;
    if ar2 is null then insert into public.articles (agence_id, nom, famille, unite, seuil, prix, notes) values (b, ar.nom, ar.famille, ar.unite, 0,
      (select round(ar.prix * x.taux / y.taux) from public.pays x, public.pays y where x.id = (select pays from public.agences where id = a) and y.id = (select pays from public.agences where id = b)), ar.notes) returning id into ar2; end if;
    insert into public.stock_mouvements (article_id, sens, quantite, date, motif) values (ar.id, 'Sortie', q, j, 'Transfert vers ' || nb), (ar2, 'Entrée', q, j, 'Transfert depuis ' || na);
    o := ar.nom;
  elsif nat = 'Client' then
    select * into c from public.clients where id = p ->> 'fiche' and agence_id = a; if not found then raise exception 'Choisissez un client de cette agence.'; end if;
    if coalesce((p ->> 'biens')::boolean, false) and da <> db and exists (select 1 from public.biens where proprietaire_id = c.id) then raise exception 'Les biens restent dans leur pays. Transférez le client sans ses biens.'; end if;
    update public.clients set agence_id = b, employe_id = null, agent = null where id = c.id;
    if coalesce((p ->> 'biens')::boolean, false) then update public.biens set agence_id = b where proprietaire_id = c.id and agence_id = a; end if;
    update public.membres set agence_id = b where client_id = c.id;
    o := c.nom;
  else raise exception 'Choisissez ce que vous transférez.'; end if;
  insert into public.transferts (id, nature, de_agence, vers_agence, objet, quantite, montant, montant_recu, devise, devise_recue, date, motif, auteur, cree_par)
  values (t, nat, a, b, o, q, m, r, case when m is not null then da end, case when m is not null then db end, j, mo, (select nom from public.membres where user_id = auth.uid()), auth.uid());
  return t;
end $$;

do $$ declare t text; begin
  foreach t in array array['pays','transferts'] loop
    execute format('create trigger zz_audit after insert or update or delete on public.%I for each row execute function prive.audite()', t);
    execute format('alter publication supabase_realtime add table public.%I', t);
  end loop;
end $$;
revoke all on function prive.qui(), prive.est_directeur(), prive.mes_agences(), prive.devise(text), public.transferer(jsonb) from public, anon;
grant execute on function prive.qui(), prive.est_directeur(), prive.mes_agences(), prive.devise(text), public.transferer(jsonb) to authenticated;

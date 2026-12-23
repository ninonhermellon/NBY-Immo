-- Trois rôles seulement (Super Administrateur, Administrateur, Standard), séparés de la fonction occupée dans l'entreprise.
-- Annonces affichées à l'ouverture de l'application : convocations, anniversaires, fêtes.

/* ---------- 1. Rôles ---------- */
drop trigger defaut on public.membres;
alter table public.membres drop constraint membres_role_check;
do $$ declare c text; begin
  for c in select conname from pg_constraint where conrelid = 'public.membres'::regclass and contype = 'c' and pg_get_constraintdef(oid) like '%portee%' loop execute format('alter table public.membres drop constraint %I', c); end loop;
end $$;
update public.membres set portee = case role when 'responsable' then 'groupe' when 'dg' then 'groupe' when 'directeur_pays' then 'pays' when 'administrateur' then 'agence' when 'client' then 'agence' else portee end,
  role = case when role in ('dg','directeur_pays') then 'administrateur' when role in ('gestionnaire','comptable','caissier','agent') then 'standard' else role end;
alter table public.membres add constraint membres_role_check check (role in ('responsable','administrateur','standard','client')),
  add constraint membres_portee_check check (case role when 'responsable' then portee = 'groupe' when 'administrateur' then portee in ('groupe','pays','agence') when 'standard' then portee in ('agence','affectes') else portee = 'agence' end);

create or replace function prive.droits_defaut(r text) returns jsonb language sql immutable set search_path = '' as $$
select case r when 'standard' then '{"biens":"lm","clients":"lcm","locations":"lcm","visites":"lcms","messages":"lcms","ventes":"lc","plaintes":"lcm","travaux":"lcm","employes":"l","factures":"l","stock":"l"}' else '{}' end::jsonb $$;
create or replace function prive.membre_defaut() returns trigger language plpgsql security definer set search_path = '' as $$
begin
  new.portee := case new.role when 'responsable' then 'groupe' when 'administrateur' then case when new.portee in ('groupe','pays') then new.portee else 'agence' end
    when 'standard' then case when new.portee = 'affectes' then 'affectes' else 'agence' end else 'agence' end;
  if new.role = 'standard' then if tg_op = 'INSERT' and new.droits = '{}' then new.droits := prive.droits_defaut('standard'); new.portee := 'affectes'; end if; else new.droits := '{}'; end if;
  new.agence_id := coalesce(new.agence_id, 'principale');
  return new;
end $$;
create trigger defaut before insert or update on public.membres for each row execute function prive.membre_defaut();

create or replace function prive.est_responsable() returns boolean language sql stable security definer set search_path = '' as
$$ select exists (select 1 from public.membres where user_id = (select prive.qui()) and actif and portee = 'groupe') $$;
create or replace function prive.est_directeur() returns boolean language sql stable security definer set search_path = '' as
$$ select exists (select 1 from public.membres where user_id = (select prive.qui()) and actif and portee = 'pays') $$;
create or replace function prive.est_auditeur() returns boolean language sql stable security definer set search_path = '' as
$$ select exists (select 1 from public.membres where user_id = (select prive.qui()) and actif and role in ('responsable','administrateur')) $$;
create or replace function prive.est_gestion() returns boolean language sql stable security definer set search_path = '' as
$$ select exists (select 1 from public.membres where user_id = (select prive.qui()) and actif and (role in ('responsable','administrateur')
     or (role = 'standard' and portee = 'agence' and strpos(coalesce(droits ->> 'employes', ''), 'm') > 0))) $$;
create or replace function prive.toute_agence() returns boolean language sql stable security definer set search_path = '' as
$$ select exists (select 1 from public.membres where user_id = (select prive.qui()) and actif and role <> 'client' and portee <> 'affectes') $$;
-- Un administrateur d'agence ou de pays lit les factures et la caisse ; seuls la direction et les comptes qui en ont reçu le droit les modifient
create or replace function prive.droit(module text, action text) returns boolean language sql stable security definer set search_path = '' as $$
select exists (select 1 from public.membres m where m.user_id = (select prive.qui()) and m.actif and (m.portee = 'groupe'
  or (m.role = 'administrateur' and (module not in ('factures','finances') or action = 'l'))
  or (m.role = 'standard' and strpos(coalesce(m.droits ->> module, ''), action) > 0))) $$;
create or replace function prive.mes_agences() returns setof text language sql stable security definer set search_path = '' as $$
select a.id from public.agences a, public.membres m where m.user_id = (select prive.qui()) and m.actif and m.role <> 'client'
  and (m.portee = 'groupe' or a.id = m.agence_id or (m.portee = 'pays' and a.pays = (select pays from public.agences where id = m.agence_id))) $$;
create or replace function prive.peut_donner(r text, agence text) returns boolean language sql stable security definer set search_path = '' as $$
select exists (select 1 from public.membres moi where moi.user_id = (select prive.qui()) and moi.actif and r in ('responsable','administrateur','standard','client')
  and (moi.role = 'responsable' or (moi.role = 'administrateur' and case moi.portee when 'groupe' then r <> 'responsable'
    when 'pays' then agence in (select prive.mes_agences()) and r <> 'responsable' else agence = moi.agence_id and r in ('standard','client') end))) $$;
-- L'étendue d'un administrateur ne dépasse jamais celle de la personne qui la donne
create function prive.peut_etendre(r text, p text) returns boolean language sql stable security definer set search_path = '' as $$
select r <> 'administrateur' or coalesce(p, 'agence') = 'agence' or prive.est_responsable() $$;
create or replace function prive.peut_gerer(cible uuid) returns boolean language sql stable security definer set search_path = '' as $$
select exists (select 1 from public.membres moi, public.membres c where moi.user_id = (select prive.qui()) and moi.actif and c.user_id = cible and c.user_id <> moi.user_id
  and (moi.role = 'responsable' or (moi.role = 'administrateur' and c.role <> 'responsable' and case moi.portee when 'groupe' then true
    when 'pays' then c.agence_id in (select prive.mes_agences()) and c.portee not in ('groupe','pays') else c.agence_id = moi.agence_id and c.role in ('standard','client') end))) $$;
create or replace function prive.concernes(p_agence text, p_module text, p_action text) returns uuid[] language sql stable security definer set search_path = '' as $$
select coalesce(array_agg(m.user_id), '{}') from public.membres m where m.actif and m.role <> 'client' and (m.portee = 'groupe'
  or (m.portee = 'pays' and (select pays from public.agences where id = m.agence_id) = (select pays from public.agences where id = p_agence))
  or (m.agence_id = p_agence and (m.role = 'administrateur' or (m.portee = 'agence' and strpos(coalesce(m.droits ->> p_module, ''), p_action) > 0)))) $$;
create or replace function prive.direction(p_agence text) returns uuid[] language sql stable security definer set search_path = '' as $$
select coalesce(array_agg(m.user_id), '{}') from public.membres m where m.actif and (m.portee = 'groupe'
  or (m.portee = 'pays' and (select pays from public.agences where id = m.agence_id) = (select pays from public.agences where id = p_agence))) $$;

-- La fonction est choisie à part ; à défaut, elle ne reprend jamais le rôle
do $$ declare d text := pg_get_functiondef('prive.employe_du_membre()'::regprocedure); n text; begin
  n := regexp_replace(d, 'case new\.role when ''agent''.*?end\)', '''Agent immobilier'')', 's');
  if n = d then raise exception 'employe_du_membre : texte attendu introuvable.'; end if; execute n;
  d := pg_get_functiondef('public.definir_acces(uuid,text,text,text,jsonb,boolean)'::regprocedure);
  n := replace(d, 'or not prive.peut_donner(p_role, p_agence) then', 'or not prive.peut_donner(p_role, p_agence) or not prive.peut_etendre(p_role, p_portee) then');
  if n = d then raise exception 'definir_acces : texte attendu introuvable.'; end if; execute n;
end $$;
-- Création d'un compte : l'étendue est contrôlée en même temps que le rôle
drop function public.verifier_creation(text, text, text, text);
create function public.verifier_creation(p_role text, p_agence text, p_client text, p_employe text, p_portee text default null) returns void
language plpgsql stable security definer set search_path = '' as $$
begin
  if not prive.peut_donner(p_role, p_agence) or not prive.peut_etendre(p_role, p_portee) then raise exception 'Vous ne pouvez pas créer ce type de compte.'; end if;
  if (p_role = 'client') <> (p_client is not null) then raise exception 'Choisissez la fiche du client.'; end if;
  if p_client is not null and not exists (select 1 from public.clients where id = p_client and (prive.est_responsable() or agence_id in (select prive.mes_agences()))) then raise exception 'Ce client dépend d''une autre agence.'; end if;
  if exists (select 1 from public.membres where client_id = p_client) then raise exception 'Ce client a déjà un compte.'; end if;
  if p_employe is not null and not exists (select 1 from public.employes where id = p_employe and user_id is null and agence_id = p_agence) then raise exception 'Cet employé a déjà un compte ou dépend d''une autre agence.'; end if;
end $$;
revoke all on function public.verifier_creation(text, text, text, text, text) from public, anon;
grant execute on function public.verifier_creation(text, text, text, text, text) to authenticated;
update public.employes set fonction = 'Consultant en informatique' where fonction = 'Super Administrateur';

/* ---------- 2. Annonces ---------- */
create table public.communiques (
  id text primary key default gen_random_uuid()::text,
  genre text not null default 'Information' check (genre in ('Information','Convocation','Urgent','Félicitations','Anniversaire','Fête')),
  titre text not null check (length(btrim(titre)) between 1 and 120), texte text not null check (length(btrim(texte)) between 1 and 2000),
  image text not null default 'dessin:annonce' check (image ~ '^(dessin:[a-z]{3,20}|[A-Za-z0-9-]{8,60}\.(jpg|png|webp))$'),
  audience text not null default 'equipe' check (audience in ('tous','equipe','clients','proprietaires','locataires','personnes')),
  agence_id text references public.agences(id) on delete cascade, pays text references public.pays(id) on delete cascade,
  personnes uuid[] not null default '{}', sauf uuid,
  debut date not null default current_date, fin date not null,
  reunion_le date, heure text check (heure ~ '^\d\d:\d\d$'), lieu text check (length(lieu) <= 200),
  auto boolean not null default false, auteur text, cree_par uuid, cree timestamptz not null default now(),
  check (fin >= debut), check (audience <> 'personnes' or cardinality(personnes) between 1 and 500)
);
create index on public.communiques (debut, fin); create index on public.communiques (agence_id); create index on public.communiques (pays);
create table public.communiques_lus (
  communique_id text not null references public.communiques(id) on delete cascade, user_id uuid not null references auth.users(id) on delete cascade,
  lu timestamptz, rappel timestamptz, primary key (communique_id, user_id)
);
create index on public.communiques_lus (user_id);
-- Messages envoyés seuls : fêtes et anniversaires
create table public.fetes (
  id text primary key default gen_random_uuid()::text,
  nom text not null check (length(btrim(nom)) between 1 and 80),
  regle text not null check (regle ~ '^((0[1-9]|[12]\d|3[01])/(0[1-9]|1[0-2])|Pâques([+-]\d{1,2})?|anniversaire|anniversaire_equipe)$'),
  pays text references public.pays(id) on delete cascade,
  titre text not null check (length(btrim(titre)) between 1 and 120), texte text not null check (length(btrim(texte)) between 1 and 2000),
  image text not null default 'dessin:cadeau' check (image ~ '^(dessin:[a-z]{3,20}|[A-Za-z0-9-]{8,60}\.(jpg|png|webp))$'),
  audience text not null default 'tous' check (audience in ('tous','equipe','clients')),
  jours int not null default 1 check (jours between 1 and 15), actif boolean not null default true, cree timestamptz not null default now()
);
create index on public.fetes (pays);
create table prive.communiques_auto (cle text primary key, cree timestamptz not null default now());
alter table prive.communiques_auto enable row level security;

insert into public.fetes (id, nom, regle, pays, titre, texte, image, audience, jours) values
  ('anniversaire', 'Anniversaire', 'anniversaire', null, 'Joyeux anniversaire {prenom}', 'Toute l''équipe de NBY Immobilier Conseils vous souhaite un très joyeux anniversaire. Que cette nouvelle année vous apporte santé, joie et réussite.', 'dessin:cadeau', 'tous', 1),
  ('anniversaire-equipe', 'Anniversaire d''un collègue', 'anniversaire_equipe', null, 'Aujourd''hui, nous fêtons {prenom}', '{nom} fête son anniversaire aujourd''hui. Pensez à lui adresser vos vœux.', 'dessin:cadeau', 'equipe', 1),
  ('nouvel-an', 'Nouvel an', '01/01', null, 'Bonne année {annee}', 'NBY Immobilier Conseils vous souhaite une heureuse année {annee}, pleine de santé, de bonheur et de projets réussis.', 'dessin:feux', 'tous', 2),
  ('droits-femmes', 'Journée des droits des femmes', '08/03', null, 'Journée internationale des droits des femmes', 'NBY Immobilier Conseils rend hommage à toutes les femmes, collaboratrices, clientes et partenaires, pour leur engagement et leur talent.', 'dessin:fleur', 'tous', 1),
  ('paques', 'Pâques', 'Pâques', null, 'Joyeuses Pâques', 'NBY Immobilier Conseils vous souhaite de joyeuses fêtes de Pâques, en famille et avec vos proches.', 'dessin:fleur', 'tous', 2),
  ('travail', 'Fête du travail', '01/05', null, 'Bonne fête du travail', 'Merci à toutes celles et à tous ceux qui, chaque jour, donnent le meilleur d''eux-mêmes. Bonne fête du travail.', 'dessin:etoile', 'tous', 1),
  ('ascension', 'Ascension', 'Pâques+39', null, 'Bonne fête de l''Ascension', 'NBY Immobilier Conseils vous souhaite une belle fête de l''Ascension.', 'dessin:fleur', 'tous', 1),
  ('pentecote', 'Pentecôte', 'Pâques+49', null, 'Bonne fête de Pentecôte', 'NBY Immobilier Conseils vous souhaite une belle fête de Pentecôte.', 'dessin:fleur', 'tous', 2),
  ('reconciliation', 'Réconciliation nationale', '10/06', 'CG', 'Fête de la Réconciliation nationale', 'En cette journée de la Réconciliation nationale, NBY Immobilier Conseils vous souhaite paix, unité et fraternité.', 'dessin:drapeau', 'tous', 1),
  ('independance', 'Fête de l''Indépendance', '15/08', 'CG', 'Bonne fête de l''Indépendance', 'NBY Immobilier Conseils souhaite une excellente fête de l''Indépendance à toutes les Congolaises et à tous les Congolais.', 'dessin:drapeau', 'tous', 1),
  ('toussaint', 'Toussaint', '01/11', null, 'Fête de la Toussaint', 'En ce jour de la Toussaint, NBY Immobilier Conseils s''associe au souvenir de vos proches.', 'dessin:fleur', 'tous', 1),
  ('republique', 'Fête de la République', '28/11', 'CG', 'Bonne fête de la République', 'NBY Immobilier Conseils souhaite une excellente fête de la République à toutes les Congolaises et à tous les Congolais.', 'dessin:drapeau', 'tous', 1),
  ('noel', 'Noël', '24/12', null, 'Joyeux Noël', 'NBY Immobilier Conseils vous souhaite un joyeux Noël, entouré de ceux qui vous sont chers.', 'dessin:noel', 'tous', 2),
  ('fin-annee', 'Fin d''année', '31/12', null, 'Bonnes fêtes de fin d''année', 'Merci pour votre confiance tout au long de l''année. NBY Immobilier Conseils vous souhaite de belles fêtes de fin d''année.', 'dessin:feux', 'tous', 1);

/* Accès */
alter table public.communiques enable row level security; alter table public.communiques_lus enable row level security; alter table public.fetes enable row level security;
revoke all on public.communiques, public.communiques_lus, public.fetes from anon, authenticated;
grant select, insert, update, delete on public.communiques, public.fetes to authenticated;
create policy "lire" on public.communiques for select to authenticated using ((select prive.est_responsable()) or ((select prive.est_auditeur())
  and (cree_par = (select auth.uid()) or agence_id in (select prive.mes_agences()) or ((select prive.est_directeur()) and pays in (select a.pays from public.agences a where a.id in (select prive.mes_agences()))))));
create function prive.peut_annoncer(p_agence text, p_pays text) returns boolean language sql stable security definer set search_path = '' as $$
select prive.est_responsable() or (prive.est_auditeur() and p_agence in (select prive.mes_agences()))
  or (prive.est_directeur() and p_agence is null and p_pays in (select a.pays from public.agences a where a.id in (select prive.mes_agences()))) $$;
create policy "créer" on public.communiques for insert to authenticated with check (prive.peut_annoncer(agence_id, pays) and not auto);
create policy "modifier" on public.communiques for update to authenticated using (prive.peut_annoncer(agence_id, pays)) with check (prive.peut_annoncer(agence_id, pays));
create policy "supprimer" on public.communiques for delete to authenticated using (prive.peut_annoncer(agence_id, pays));
create policy "lire" on public.fetes for select to authenticated using ((select prive.est_auditeur()));
create policy "écrire" on public.fetes for all to authenticated using ((select prive.est_responsable())) with check ((select prive.est_responsable()));

-- À qui s'adresse une annonce
create function prive.destinataires(c public.communiques) returns uuid[] language sql stable security definer set search_path = '' as $$
select coalesce(array_agg(m.user_id), '{}') from public.membres m left join public.agences a on a.id = m.agence_id
where m.actif and m.user_id is distinct from c.sauf and (c.agence_id is null or m.agence_id = c.agence_id) and (c.pays is null or a.pays = c.pays)
  and case c.audience when 'tous' then true when 'equipe' then m.role <> 'client' when 'clients' then m.role = 'client'
    when 'proprietaires' then exists (select 1 from public.biens b where b.proprietaire_id = m.client_id)
    when 'locataires' then exists (select 1 from public.locations l where l.client_id = m.client_id and (l.fin is null or l.fin > current_date))
    else m.user_id = any(c.personnes) end $$;
create function prive.jour_local() returns date language sql stable security definer set search_path = '' as $$
select (now() at time zone coalesce((select p.fuseau from public.membres m join public.agences a on a.id = m.agence_id join public.pays p on p.id = a.pays where m.user_id = auth.uid()), 'Africa/Brazzaville'))::date $$;
create function prive.signale_communique(c public.communiques) returns void language sql security definer set search_path = '' as $$
select prive.previens(prive.destinataires(c), c.titre, c.texte, 'communiques', 'com:' || c.id, case when c.genre = 'Urgent' then 'alerte' else 'info' end, c.auto) $$;

create function prive.tampon_communique() returns trigger language plpgsql security definer set search_path = '' as $$
begin
  if tg_op = 'INSERT' then
    if auth.uid() is not null and coalesce(current_setting('prive.restaure', true), '') <> 'oui' then new.cree_par := auth.uid(); new.auteur := (select nom from public.membres where user_id = auth.uid()); end if;
  else new.cree_par := old.cree_par; new.auteur := old.auteur; new.auto := old.auto; new.cree := old.cree; end if;
  if new.audience <> 'personnes' then new.personnes := '{}'; end if;
  if new.genre <> 'Convocation' then new.reunion_le := null; new.heure := null; new.lieu := null; end if;
  return new;
end $$;
create trigger tampon before insert or update on public.communiques for each row execute function prive.tampon_communique();
create function prive.suite_communique() returns trigger language plpgsql security definer set search_path = '' as $$
begin
  if tg_op = 'UPDATE' then
    if (new.titre, new.texte, new.reunion_le, new.heure, new.lieu) is not distinct from (old.titre, old.texte, old.reunion_le, old.heure, old.lieu) and new.debut = old.debut then return null; end if;
    -- Une annonce corrigée est montrée de nouveau à tout le monde
    delete from public.communiques_lus where communique_id = new.id;
    delete from public.notifications where cle = 'com:' || new.id;
  end if;
  if prive.jour_local() between new.debut and new.fin then perform prive.signale_communique(new); end if;
  return null;
end $$;
create trigger zz_suite after insert or update on public.communiques for each row execute function prive.suite_communique();

create function public.mes_communiques(p_tout boolean default false) returns jsonb language plpgsql stable security definer set search_path = '' as $$
declare moi uuid := prive.qui(); j date := prive.jour_local();
begin
  if moi is null then return '[]'; end if;
  return coalesce((select jsonb_agg(to_jsonb(c) - 'personnes' - 'sauf' - 'cree_par' || jsonb_build_object('lu', l.lu) order by (c.genre = 'Urgent') desc, c.debut desc, c.cree desc)
    from (select * from public.communiques k where k.debut <= j and (case when p_tout then k.fin > j - 90 else k.fin >= j end) and moi = any(prive.destinataires(k)) order by k.debut desc limit 100) c
    left join public.communiques_lus l on l.communique_id = c.id and l.user_id = moi
    where p_tout or (l.lu is null and (l.rappel is null or l.rappel <= now()))), '[]');
end $$;
create function public.communique_vu(p_id text, p_plus_tard boolean default false) returns void language plpgsql security definer set search_path = '' as $$
declare moi uuid := prive.qui();
begin
  if moi is null or not exists (select 1 from public.communiques c where c.id = p_id and moi = any(prive.destinataires(c))) then return; end if;
  insert into public.communiques_lus values (p_id, moi, case when not p_plus_tard then now() end, case when p_plus_tard then now() + interval '4 hours' end)
    on conflict (communique_id, user_id) do update set lu = coalesce(public.communiques_lus.lu, excluded.lu), rappel = excluded.rappel;
  if not p_plus_tard then update public.notifications set lu = coalesce(lu, now()) where user_id = moi and cle = 'com:' || p_id; end if;
end $$;
-- Qui a lu, pour les personnes qui gèrent l'annonce
create function public.communiques_suivi() returns jsonb language sql stable security definer set search_path = '' as $$
select coalesce(jsonb_object_agg(c.id, (select jsonb_build_object('total', count(*), 'lus', count(l.lu), 'attente', coalesce(jsonb_agg(m.nom order by m.nom) filter (where l.lu is null), '[]'))
  from unnest(prive.destinataires(c)) u join public.membres m on m.user_id = u left join public.communiques_lus l on l.communique_id = c.id and l.user_id = u)), '{}')
from public.communiques c where c.fin > current_date - 90 and prive.peut_annoncer(c.agence_id, c.pays) $$;

/* ---------- 3. Fêtes et anniversaires, chaque jour ---------- */
create function prive.date_regle(r text, an int) returns date language plpgsql immutable set search_path = '' as $$
declare a int; b int; c int; d int; e int; f int; g int; h int; i int; k int; l int; m int;
begin
  if r ~ '^\d\d/\d\d$' then return make_date(an, substr(r, 4, 2)::int, 1) + (least(substr(r, 1, 2)::int, extract(day from make_date(an, substr(r, 4, 2)::int, 1) + interval '1 month - 1 day')::int) - 1); end if;
  if r !~ '^Pâques([+-]\d{1,2})?$' then return null; end if;
  a := an % 19; b := an / 100; c := an % 100; d := b / 4; e := b % 4; f := (b + 8) / 25; g := (b - f + 1) / 3; h := (19 * a + b - d - g + 15) % 30; i := c / 4; k := c % 4;
  l := (32 + 2 * e + 2 * i - h - k) % 7; m := (a + 11 * h + 22 * l) / 451;
  return make_date(an, (h + l - 7 * m + 114) / 31, (h + l - 7 * m + 114) % 31 + 1) + coalesce(nullif(substr(r, 7), '')::int, 0);
end $$;
create function prive.fetes_du_jour(j date default (now() at time zone 'Africa/Brazzaville')::date) returns void language plpgsql security definer set search_path = '' as $$
declare f public.fetes; x record; d date; an int := extract(year from j)::int; md text := to_char(j, 'DD/MM'); fev boolean := to_char(j, 'DD/MM') = '28/02' and extract(day from make_date(an, 3, 1) - 1) = 28;
begin
  for f in select * from public.fetes where actif loop
    if f.regle in ('anniversaire','anniversaire_equipe') then
      for x in select coalesce('m' || m.user_id, 'e' || e.id) cle, m.user_id, e.id emp, coalesce(e.agence_id, m.agence_id) ag, coalesce(e.nom, m.nom) nom, coalesce(nullif(btrim(p.prenom), ''), split_part(coalesce(e.nom, m.nom), ' ', 1)) prenom
        from (select * from public.employes where statut = 'Actif' and not demo) e full join (select * from public.membres where actif) m on m.user_id = e.user_id
        left join public.profils p on p.user_id = m.user_id left join public.dossiers o on o.employe_id = e.id
        where (to_char(coalesce(p.naissance, o.naissance), 'DD/MM') = md or (fev and to_char(coalesce(p.naissance, o.naissance), 'DD/MM') = '29/02'))
          and case f.regle when 'anniversaire' then m.user_id is not null and (f.audience = 'tous' or (f.audience = 'clients') = (m.role = 'client')) else e.id is not null end loop
        insert into prive.communiques_auto values (f.id || ':' || x.cle || ':' || an) on conflict do nothing; continue when not found;
        insert into public.communiques (genre, titre, texte, image, audience, agence_id, personnes, sauf, debut, fin, auto, auteur) values ('Anniversaire',
          left(replace(replace(replace(f.titre, '{prenom}', x.prenom), '{nom}', x.nom), '{annee}', an::text), 120), left(replace(replace(replace(f.texte, '{prenom}', x.prenom), '{nom}', x.nom), '{annee}', an::text), 2000), f.image,
          case f.regle when 'anniversaire' then 'personnes' else 'equipe' end, case f.regle when 'anniversaire' then null else x.ag end, case f.regle when 'anniversaire' then array[x.user_id] else '{}' end,
          case f.regle when 'anniversaire' then null else x.user_id end, j, j + f.jours - 1, true, 'NBY Immobilier Conseils');
      end loop;
    else
      d := prive.date_regle(f.regle, an); continue when d is null or j not between d and d + f.jours - 1 or (f.pays is not null and not exists (select 1 from public.agences where pays = f.pays));
      insert into prive.communiques_auto values (f.id || ':' || an) on conflict do nothing; continue when not found;
      insert into public.communiques (genre, titre, texte, image, audience, pays, debut, fin, auto, auteur)
      values ('Fête', left(replace(f.titre, '{annee}', an::text), 120), left(replace(f.texte, '{annee}', an::text), 2000), f.image, f.audience, f.pays, j, d + f.jours - 1, true, 'NBY Immobilier Conseils');
    end if;
  end loop;
  -- Jours fériés d'un pays sans message préparé
  for x in select p.id, p.nom pays, substr(v, strpos(v, ' ') + 1) nom, split_part(v, ' ', 1) regle from public.pays p, jsonb_array_elements_text(p.feries) v where p.id <> 'CG' and exists (select 1 from public.agences a where a.pays = p.id) loop
    continue when prive.date_regle(x.regle, an) is distinct from j or btrim(x.nom) = '' or exists (select 1 from public.fetes g where (g.pays is null or g.pays = x.id) and j between prive.date_regle(g.regle, an) and prive.date_regle(g.regle, an) + g.jours - 1);
    insert into prive.communiques_auto values ('ferie:' || x.id || ':' || j) on conflict do nothing; continue when not found;
    insert into public.communiques (genre, titre, texte, image, audience, pays, debut, fin, auto, auteur) values ('Fête', left(x.nom, 120), 'NBY Immobilier Conseils vous souhaite une excellente journée.', 'dessin:drapeau', 'tous', x.id, j, j, true, 'NBY Immobilier Conseils');
  end loop;
exception when others then raise warning 'fêtes : %', sqlerrm; end $$;

do $$ declare d text := pg_get_functiondef('prive.quotidien()'::regprocedure); n text; begin
  n := replace(d, 'select coalesce(rappel_fin, 30), coalesce(loyers_auto', 'perform prive.fetes_du_jour();
  for x in select c.* from public.communiques c where c.debut = j and c.cree < j loop perform prive.signale_communique(c) from public.communiques c where c.id = x.id; end loop;
  delete from public.communiques c where c.auto and c.fin < j - 90; delete from prive.communiques_auto where cree < now() - interval ''400 days'';
  select coalesce(rappel_fin, 30), coalesce(loyers_auto');
  if n = d then raise exception 'quotidien : texte attendu introuvable.'; end if; execute n;
end $$;
-- Les anniversaires saisis dans la journée sont pris en compte à la prochaine ouverture
create or replace function public.passage() returns void language plpgsql security definer set search_path = '' as $$
begin
  if prive.qui() is null then return; end if;
  if prive.est_membre() and not exists (select 1 from prive.passages where jour = current_date) then perform prive.quotidien(); else perform prive.fetes_du_jour(); end if;
end $$;

do $$ declare t text; begin
  -- Les messages envoyés seuls ne sont attribués à personne dans le journal
  create trigger zz_audit after insert on public.communiques for each row when (not new.auto) execute function prive.audite();
  create trigger zz_audit_maj after update on public.communiques for each row execute function prive.audite();
  create trigger zz_audit_fin after delete on public.communiques for each row when (not (old.auto and old.fin < current_date - 80)) execute function prive.audite();
  create trigger zz_corbeille after delete on public.communiques for each row when (not (old.auto and old.fin < current_date - 80)) execute function prive.jette();
  create trigger zz_audit after insert or update or delete on public.fetes for each row execute function prive.audite();
  create trigger zz_corbeille after delete on public.fetes for each row execute function prive.jette();
  foreach t in array array['communiques','fetes'] loop
    execute format('alter publication supabase_realtime add table public.%I', t);
  end loop;
end $$;
revoke all on function prive.peut_etendre(text, text), prive.peut_annoncer(text, text), prive.destinataires(public.communiques), prive.jour_local(), prive.signale_communique(public.communiques), prive.tampon_communique(), prive.suite_communique(),
  prive.date_regle(text, int), prive.fetes_du_jour(date), public.mes_communiques(boolean), public.communique_vu(text, boolean), public.communiques_suivi() from public, anon, authenticated;
grant execute on function prive.peut_annoncer(text, text), public.mes_communiques(boolean), public.communique_vu(text, boolean), public.communiques_suivi() to authenticated;

-- Journal d'audit lisible (qui, quoi, pourquoi, où, avec quoi) et présence des employés.

alter table public.profils add column civilite text check (civilite in ('Monsieur','Madame'));
grant update (civilite) on public.profils to authenticated;

/* ---------- 1. Journal d'audit : personne ne peut le modifier ni l'effacer depuis l'application ---------- */
create table public.audit (
  id bigint generated always as identity primary key,
  cree timestamptz not null default now(),
  par uuid, par_nom text not null, par_role text,
  action text not null check (action in ('ajout','modification','suppression','connexion','deconnexion','export','compte_cree','compte_retire','mot_de_passe')),
  objet text not null, fiche text, libelle text, contexte jsonb not null default '{}', details jsonb not null default '[]',
  pourquoi text, page text, agence_id text, agence text, ip text, appareil text, auto boolean not null default false
);
create index on public.audit (cree desc); create index on public.audit (par, id desc); create index on public.audit (agence_id, id desc); create index on public.audit (objet, id desc);
alter table public.audit enable row level security;
revoke all on public.audit from anon, authenticated;
grant select on public.audit to authenticated;
grant select, insert on public.audit to service_role;

create function prive.est_auditeur() returns boolean language sql stable security definer set search_path = '' as
$$ select exists (select 1 from public.membres where user_id = (select auth.uid()) and actif and role in ('responsable','dg','administrateur')) $$;
create policy "lire" on public.audit for select to authenticated using ((select prive.est_responsable()) or ((select prive.est_auditeur()) and agence_id = (select prive.mon_agence())));

-- Ce que le navigateur annonce : adresse IP, appareil, page ouverte et raison donnée
create function prive.entete(k text) returns text language plpgsql stable set search_path = '' as $$
begin return nullif(btrim(nullif(current_setting('request.headers', true), '')::jsonb ->> k), ''); exception when others then return null; end $$;
create function prive.decode(t text) returns text language plpgsql immutable set search_path = '' as $$
declare r text := ''; m text;
begin
  if t is null then return null; end if;
  for m in select x[1] from regexp_matches(t, '(%[0-9A-Fa-f]{2}|[^%])', 'g') x loop
    r := r || case when m like '\%__' then substr(m, 2) else encode(convert_to(m, 'UTF8'), 'hex') end;
  end loop;
  return nullif(btrim(left(convert_from(decode(r, 'hex'), 'UTF8'), 300)), '');
exception when others then return null; end $$;
create function prive.ip() returns text language sql stable set search_path = '' as
$$ select left(coalesce(prive.entete('cf-connecting-ip'), btrim(split_part(prive.entete('x-forwarded-for'), ',', 1))), 60) $$;
create function prive.nom_complet(u uuid) returns text language sql stable security definer set search_path = '' as $$
select case when m.nom ~* '^(m|mme|mlle|monsieur|madame)\.?\s' then m.nom else concat_ws(' ', p.civilite, m.nom) end from public.membres m left join public.profils p using (user_id) where m.user_id = u $$;

-- Le nom de la fiche reliée, gardé tel qu'il était au moment de l'action
create function prive.nom_lie(k text, v text) returns text language sql stable security definer set search_path = '' as $$
select case k
  when 'bien_id' then (select titre from public.biens where id = v)
  when 'client_id' then (select nom from public.clients where id = v)
  when 'proprietaire_id' then (select nom from public.clients where id = v)
  when 'employe_id' then (select nom from public.employes where id = v)
  when 'agence_id' then (select nom from public.agences where id = v)
  when 'ancienne_agence' then coalesce((select nom from public.agences where id = v), v)
  when 'location_id' then (select concat_ws(', ', c.nom, b.titre) from public.locations l left join public.clients c on c.id = l.client_id left join public.biens b on b.id = l.bien_id where l.id = v)
  when 'facture_id' then (select numero from public.factures where id = v)
  when 'travaux_id' then (select titre from public.travaux where id = v)
  when 'vente_id' then (select libelle from public.ventes where id = v)
  when 'plainte_id' then (select objet from public.plaintes where id = v)
  when 'fournisseur_id' then (select nom from public.fournisseurs where id = v)
  when 'achat_id' then (select numero from public.achats where id = v)
  when 'declaration_id' then (select libelle from public.declarations where id = v)
  when 'copro_id' then (select nom from public.coproprietes where id = v)
  when 'lot_id' then (select numero from public.lots_copro where id = v)
  when 'charge_id' then (select libelle from public.charges_copro where id = v)
  when 'article_id' then (select nom from public.articles where id = v)
  when 'cle_id' then (select repere from public.cles where id = v)
  when 'poste_id' then (select titre from public.postes where id = v)
  when 'demande_id' then (select objet from public.demandes_depense where id = v) end $$;

-- « … » : la valeur a changé mais n'est pas recopiée (image, liste, information confidentielle)
create function prive.audit_valeur(t text, k text, v jsonb) returns text language sql stable security definer set search_path = '' as $$
select case when v is null or v in ('null'::jsonb, '""'::jsonb, '[]'::jsonb, '{}'::jsonb) then null
  when t in ('dossiers','profils') or jsonb_typeof(v) in ('object','array') or k in ('photo','fichier','image','compte','rccm','niu') then '…'
  when k like '%\_id' or k = 'ancienne_agence' then prive.nom_lie(k, v #>> '{}')
  else left(v #>> '{}', 300) end $$;

create function prive.audite() returns trigger language plpgsql security definer set search_path = '' as $$
declare a jsonb := case when tg_op <> 'INSERT' then to_jsonb(old) end; n jsonb := case when tg_op <> 'DELETE' then to_jsonb(new) end; r jsonb := coalesce(n, a);
  u uuid := auth.uid(); t text := tg_table_name; k text; x text; y text; det jsonb := '[]'; ctx jsonb; ag text; au boolean := pg_trigger_depth() > 1; pq text;
begin
  -- Sans personne identifiée (mise à jour technique, demande publique), rien à attribuer
  if u is null then return null; end if;
  if tg_op <> 'UPDATE' and coalesce((r ->> 'demo')::boolean, false) then return null; end if;
  for k in select jsonb_object_keys(r) loop
    continue when k in ('id','cree','demo','cree_par','user_id','paye','taille','decide_par','decide_le','auteur','empreinte') or (k = 'employe_id' and r ? 'agent')
      or (tg_op = 'UPDATE' and a -> k is not distinct from n -> k) or (tg_op <> 'UPDATE' and r -> k = 'false'::jsonb);
    x := prive.audit_valeur(t, k, a -> k); y := prive.audit_valeur(t, k, n -> k);
    continue when x is null and y is null;
    det := det || jsonb_build_array(jsonb_strip_nulls(jsonb_build_object('c', k, 'a', x, 'n', y)));
  end loop;
  if tg_op = 'UPDATE' and det = '[]'::jsonb then return null; end if;
  ctx := jsonb_strip_nulls(jsonb_build_object('bien', prive.nom_lie('bien_id', r ->> 'bien_id'), 'client', prive.nom_lie('client_id', r ->> 'client_id'),
    'employe', case when not r ? 'agent' then prive.nom_lie('employe_id', r ->> 'employe_id') end, 'location', prive.nom_lie('location_id', r ->> 'location_id'),
    'copro', prive.nom_lie('copro_id', r ->> 'copro_id'), 'article', prive.nom_lie('article_id', r ->> 'article_id'), 'cle', prive.nom_lie('cle_id', r ->> 'cle_id'),
    'fournisseur', prive.nom_lie('fournisseur_id', r ->> 'fournisseur_id'), 'genre', coalesce(r ->> 'sens', r ->> 'type', r ->> 'nature')));
  ag := coalesce(case when t = 'agences' then r ->> 'id' end, r ->> 'agence_id', (select agence_id from public.biens where id = r ->> 'bien_id'), (select agence_id from public.employes where id = r ->> 'employe_id'),
    (select b.agence_id from public.locations l join public.biens b on b.id = l.bien_id where l.id = r ->> 'location_id'), (select agence_id from public.coproprietes where id = r ->> 'copro_id'),
    (select agence_id from public.membres where user_id = u));
  pq := coalesce(case when not au then prive.decode(prive.entete('x-motif')) end,
    case when tg_op <> 'UPDATE' or a ->> 'reponse' is distinct from n ->> 'reponse' then n ->> 'reponse' end, case when tg_op <> 'UPDATE' or a ->> 'motif' is distinct from n ->> 'motif' then n ->> 'motif' end,
    case when a ->> 'motif_perte' is distinct from n ->> 'motif_perte' then n ->> 'motif_perte' end);
  insert into public.audit (par, par_nom, par_role, action, objet, fiche, libelle, contexte, details, pourquoi, page, agence_id, agence, ip, appareil, auto)
  select u, coalesce(prive.nom_complet(u), 'Compte retiré'), (select role from public.membres where user_id = u),
    case tg_op when 'INSERT' then 'ajout' when 'UPDATE' then 'modification' else 'suppression' end, t, coalesce(r ->> 'id', r ->> 'user_id'),
    left(coalesce(case t when 'profils' then concat_ws(' ', r ->> 'prenom', r ->> 'nom') when 'budgets' then concat_ws(' ', r ->> 'categorie', r ->> 'annee') end, r ->> 'titre', r ->> 'libelle', case when t <> 'signatures' then r ->> 'objet' end, r ->> 'designation', r ->> 'nom', r ->> 'repere', r ->> 'numero'), 200),
    ctx, det, left(pq, 300), prive.decode(prive.entete('x-page')), ag, (select nom from public.agences where id = ag), prive.ip(), left(prive.entete('user-agent'), 300), au;
  return null;
exception when others then
  -- Le journal ne doit jamais empêcher l'agence de travailler
  raise warning 'journal d''audit : %', sqlerrm; return null;
end $$;

do $$ declare t text; begin
  for t in select c.relname from pg_class c where c.relnamespace = 'public'::regnamespace and c.relkind = 'r' and c.relname not in ('activation','journal','audit') loop
    execute format('create trigger zz_audit after insert or update or delete on public.%I for each row execute function prive.audite()', t);
  end loop;
end $$;

/* ---------- 2. Présence : chaque application ouverte se signale toutes les minutes ---------- */
create table prive.activite (user_id uuid primary key references auth.users(id) on delete cascade, vu timestamptz not null default now(), parti boolean not null default false);
alter table prive.activite enable row level security;

create function public.signale(p_quoi text, p_detail text default null) returns void language plpgsql security definer set search_path = '' as $$
declare u uuid := auth.uid(); m public.membres;
begin
  select * into m from public.membres where user_id = u and actif; if not found then return; end if;
  if p_quoi not in ('ici','parti','connexion','deconnexion','export') then raise exception 'Action inconnue.'; end if;
  insert into prive.activite (user_id, vu, parti) values (u, now(), p_quoi in ('parti','deconnexion'))
    on conflict (user_id) do update set vu = now(), parti = excluded.parti;
  if p_quoi in ('connexion','deconnexion','export') then
    insert into public.audit (par, par_nom, par_role, action, objet, libelle, page, agence_id, agence, ip, appareil)
    values (u, prive.nom_complet(u), m.role, p_quoi, 'application', left(p_detail, 200), prive.decode(prive.entete('x-page')), m.agence_id, (select nom from public.agences where id = m.agence_id), prive.ip(), left(prive.entete('user-agent'), 300));
  end if;
end $$;
create function public.presence_equipe() returns jsonb language sql stable security definer set search_path = '' as $$
select coalesce(jsonb_agg(jsonb_build_object('id', m.user_id, 'nom', m.nom, 'role', m.role, 'photo', m.photo, 'vu', a.vu,
    'ici', m.actif and a.vu is not null and not a.parti and a.vu > now() - interval '150 seconds') order by m.nom), '[]')
from public.membres m left join prive.activite a using (user_id)
where prive.est_auditeur() and m.role <> 'client' and (prive.est_responsable() or m.agence_id = prive.mon_agence()) $$;

/* ---------- 3. Comptes : la fonction « equipe » agit au nom d'une personne, elle le déclare ---------- */
create function public.trace_compte(p_acteur uuid, p_action text, p_nom text, p_role text, p_agence text, p_ip text, p_appareil text) returns void language sql security definer set search_path = '' as $$
insert into public.audit (par, par_nom, par_role, action, objet, libelle, contexte, page, agence_id, agence, ip, appareil)
select p_acteur, prive.nom_complet(p_acteur), m.role, p_action, 'membres', p_nom, jsonb_build_object('role', p_role), 'Équipe', coalesce(p_agence, m.agence_id), (select nom from public.agences where id = coalesce(p_agence, m.agence_id)), left(p_ip, 60), left(p_appareil, 300)
from public.membres m where m.user_id = p_acteur $$;

revoke all on all functions in schema prive from public;
grant execute on function prive.est_auditeur() to authenticated;
revoke all on function public.signale(text, text), public.presence_equipe(), public.trace_compte(uuid, text, text, text, text, text, text) from public, anon, authenticated;
grant execute on function public.signale(text, text), public.presence_equipe() to authenticated;
grant execute on function public.trace_compte(uuid, text, text, text, text, text, text) to service_role;

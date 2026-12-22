-- Agent commercial : prospects détaillés, comptes rendus, relances, mandats, offres, commissions, signatures, objectifs et journal.

/* ---------- 1. Réglages, prospects et visites ---------- */
alter table public.reglages
  add column part_agent numeric not null default 0 check (part_agent between 0 and 100),
  add column relance_jours integer not null default 7 check (relance_jours between 1 and 365),
  add column classement text check (classement = 'oui');
alter table public.clients drop constraint clients_etape_check;
alter table public.clients
  add constraint clients_etape_check check (etape in ('Contact','Qualifié','Visite','Offre','Négociation','Signé','Perdu')),
  add column projet text check (projet in ('Achat','Location')), add column type_bien text, add column zones text,
  add column pieces_min integer check (pieces_min >= 0), add column source text, add column motif_perte text;
alter table public.visites
  add column duree integer not null default 60 check (duree between 5 and 720),
  add column interet text check (interet in ('Fort','Moyen','Faible')), add column note smallint check (note between 1 and 5),
  add column compte_rendu text, add column photos jsonb not null default '[]' check (jsonb_typeof(photos) = 'array');

/* ---------- 2. Relances, mandats, offres ---------- */
create table public.relances (
  id text primary key default gen_random_uuid()::text,
  client_id text not null references public.clients(id) on delete cascade,
  bien_id text references public.biens(id) on delete set null,
  date date not null, motif text not null check (length(motif) between 1 and 300), fait boolean not null default false,
  agent text, employe_id text references public.employes(id) on delete set null,
  agence_id text not null references public.agences(id) on delete restrict,
  cree_par uuid references auth.users(id) on delete set null, demo boolean not null default false, cree timestamp not null default now()
);
create table public.mandats (
  id text primary key default gen_random_uuid()::text,
  numero text unique, bien_id text not null references public.biens(id) on delete restrict,
  type text not null default 'Simple' check (type in ('Simple','Exclusif','Gestion')),
  debut date not null, fin date not null check (fin > debut), resilie date,
  taux numeric not null check (taux between 0 and 100), notes text,
  agent text, employe_id text references public.employes(id) on delete set null,
  agence_id text not null references public.agences(id) on delete restrict,
  cree_par uuid references auth.users(id) on delete set null, demo boolean not null default false, cree timestamp not null default now()
);
create table public.offres (
  id text primary key default gen_random_uuid()::text,
  numero text unique, bien_id text not null references public.biens(id) on delete restrict,
  client_id text not null references public.clients(id) on delete restrict,
  montant bigint not null check (montant > 0), conditions text, date date not null default current_date, valide date check (valide >= date),
  statut text not null default 'En attente' check (statut in ('En attente','Contre-offre','Acceptée','Refusée','Retirée')),
  etape text check (etape in ('Acceptée','Dossier','Signature','Terminée')),
  echanges jsonb not null default '[]',
  agent text, employe_id text references public.employes(id) on delete set null,
  agence_id text not null references public.agences(id) on delete restrict,
  cree_par uuid references auth.users(id) on delete set null, demo boolean not null default false, cree timestamp not null default now(),
  check ((statut = 'Acceptée') = (etape is not null))
);
create table public.cibles (
  id text primary key default gen_random_uuid()::text,
  employe_id text not null unique references public.employes(id) on delete cascade,
  mesure text not null default 'Commissions' check (mesure in ('Commissions','Signatures')),
  objectif bigint check (objectif > 0), part numeric check (part between 0 and 100),
  demo boolean not null default false, cree timestamp not null default now()
);
create table public.signatures (
  id text primary key default gen_random_uuid()::text,
  objet text not null check (objet in ('mandats','offres','compromis','locations')), fiche text not null,
  role text not null check (role in ('client','proprietaire','agence')), nom text not null check (length(trim(nom)) between 1 and 160),
  image text not null check (length(image) <= 300000 and image ~ '^data:image/png;base64,[A-Za-z0-9+/=]+$'),
  valide boolean not null default true,
  cree_par uuid references auth.users(id) on delete set null, cree timestamp not null default now()
);
create unique index on public.signatures (objet, fiche, role) where valide;
do $$ declare t text; c text; begin
  foreach t in array array['relances','mandats','offres'] loop
    foreach c in array array['bien_id','employe_id','agence_id'] loop execute format('create index on public.%I (%I)', t, c); end loop;
  end loop;
end $$;
create index on public.relances (client_id); create index on public.offres (client_id);

create or replace function prive.renomme_agent() returns trigger language plpgsql security definer set search_path = '' as $$
declare t text;
begin
  foreach t in array array['clients','visites','ventes','locations','relances','mandats','offres'] loop
    execute format('update public.%I set agent = $1 where employe_id = $2', t) using new.nom, new.id;
  end loop;
  return new;
end $$;

create function prive.verifie_mandat() returns trigger language plpgsql security definer set search_path = '' as $$
begin
  if tg_op = 'DELETE' then
    if not old.demo and exists (select 1 from public.signatures where objet = 'mandats' and fiche = old.id and valide) then raise exception 'Ce mandat est signé : indiquez une date de résiliation au lieu de le supprimer.'; end if;
    return old;
  end if;
  if tg_op = 'UPDATE' then new.numero := old.numero; else new.numero := prive.numero('MAN', new.debut); end if;
  if new.type <> 'Gestion' and exists (select 1 from public.mandats m where m.bien_id = new.bien_id and m.id <> new.id and m.type <> 'Gestion'
      and 'Exclusif' in (m.type, new.type) and daterange(m.debut, greatest(m.debut, least(m.fin, m.resilie))) && daterange(new.debut, greatest(new.debut, least(new.fin, new.resilie)))) then
    raise exception 'Un mandat exclusif ne peut pas coexister avec un autre mandat de vente ou de location sur la même période.';
  end if;
  return new;
end $$;
create trigger c_mandat before insert or update or delete on public.mandats for each row execute function prive.verifie_mandat();

-- Chaque proposition, réponse et décision s'ajoute à l'historique ; personne ne peut le réécrire
create function prive.verifie_offre() returns trigger language plpgsql security definer set search_path = '' as $$
declare b public.biens;
begin
  select * into b from public.biens where id = new.bien_id for update;
  if tg_op = 'UPDATE' then
    new.numero := old.numero; new.echanges := old.echanges;
    if old.etape = 'Terminée' and (new.montant <> old.montant or new.bien_id <> old.bien_id or new.client_id <> old.client_id or new.statut <> old.statut) then raise exception 'Cette offre est conclue : elle ne peut plus changer.'; end if;
    if old.statut = 'Acceptée' and new.statut = 'Acceptée' and new.montant <> old.montant then raise exception 'Cette offre est acceptée : son montant ne peut plus changer.'; end if;
  else new.numero := prive.numero('OFF', new.date); new.echanges := '[]'; end if;
  if new.statut = 'Acceptée' then
    new.etape := coalesce(new.etape, 'Acceptée');
    if tg_op = 'INSERT' or old.statut <> 'Acceptée' then
      if b.statut = 'Vendu' then raise exception 'Ce bien est déjà vendu.'; end if;
      if (b.operation = 'Vente' or b.type not in ('Immeuble','Parcelle')) and exists (select 1 from public.offres where bien_id = new.bien_id and id <> new.id and statut = 'Acceptée' and etape <> 'Terminée') then raise exception 'Une autre offre est déjà acceptée pour ce bien.'; end if;
    end if;
  else new.etape := null; end if;
  if tg_op = 'INSERT' or new.montant <> old.montant or new.statut <> old.statut then
    new.echanges := new.echanges || jsonb_build_array(jsonb_build_object('le', to_char(now(), 'YYYY-MM-DD"T"HH24:MI'), 'montant', new.montant, 'statut', new.statut,
      'par', (select nom from public.membres where user_id = auth.uid())));
  end if;
  return new;
end $$;
create trigger c_offre before insert or update on public.offres for each row execute function prive.verifie_offre();
create function prive.suite_offre() returns trigger language plpgsql security definer set search_path = '' as $$
declare o public.offres := case when tg_op = 'DELETE' then old else new end; b public.biens; prise boolean;
begin
  select * into b from public.biens where id = o.bien_id;
  if (b.operation = 'Vente' or b.type not in ('Immeuble','Parcelle')) then
    prise := exists (select 1 from public.offres where bien_id = o.bien_id and statut = 'Acceptée' and etape <> 'Terminée');
    if prise and b.statut = 'Disponible' then update public.biens set statut = 'Réservé' where id = b.id;
    elsif not prise and b.statut = 'Réservé' and tg_op <> 'INSERT' and old.statut = 'Acceptée' and old.etape <> 'Terminée' and (tg_op = 'DELETE' or new.etape is distinct from 'Terminée' or b.operation = 'Location') then
      update public.biens set statut = 'Disponible' where id = b.id; end if;
  end if;
  if tg_op <> 'DELETE' then
    update public.clients set etape = case when new.statut in ('Contre-offre','Acceptée') then 'Négociation' else 'Offre' end
      where id = new.client_id and new.statut in ('En attente','Contre-offre','Acceptée') and (etape in ('Contact','Qualifié','Visite') or (etape = 'Offre' and new.statut <> 'En attente'));
  end if;
  return null;
end $$;
create trigger suite after insert or update or delete on public.offres for each row execute function prive.suite_offre();

-- Une signature ne vaut que pour les termes signés : les changer la rend caduque, sans l'effacer
create function prive.caduque() returns trigger language plpgsql security definer set search_path = '' as $$
declare a jsonb := to_jsonb(old); n jsonb; c text;
begin
  if tg_op = 'DELETE' then
    delete from public.signatures where fiche = old.id and (objet = tg_table_name or (tg_table_name = 'offres' and objet = 'compromis'));
    return null;
  end if;
  n := to_jsonb(new);
  foreach c in array tg_argv loop
    if a -> c is distinct from n -> c then
      update public.signatures set valide = false where valide and fiche = new.id and (objet = tg_table_name or (tg_table_name = 'offres' and objet = 'compromis')); exit;
    end if;
  end loop;
  return null;
end $$;
create trigger caduque after update or delete on public.mandats for each row execute function prive.caduque('bien_id','type','debut','fin','taux');
create trigger caduque after update or delete on public.offres for each row execute function prive.caduque('bien_id','client_id','montant','conditions','valide');
create trigger caduque after update or delete on public.locations for each row execute function prive.caduque('bien_id','client_id','lot','loyer','caution','debut','echeance');
create function prive.signe() returns trigger language plpgsql security definer set search_path = '' as $$
begin new.cree_par := auth.uid(); new.cree := now(); new.valide := true; return new; end $$;
create trigger signe before insert on public.signatures for each row execute function prive.signe();

/* ---------- 3. Commissions : due, validée, payée ---------- */
alter table public.ventes
  add column part numeric not null default 0 check (part between 0 and 100),
  add column com_statut text not null default 'Due' check (com_statut in ('Due','Validée','Payée')),
  add column com_mode text not null default 'Virement bancaire' check (com_mode in ('Espèces','MTN MoMo','Airtel Money','Chèque','Virement bancaire')),
  add column com_date date;
alter table public.ventes alter column part drop default, alter column part drop not null;
alter table public.mouvements add column vente_id text unique references public.ventes(id) on delete cascade;

create function prive.verifie_commission() returns trigger language plpgsql security definer set search_path = '' as $$
declare libre boolean := auth.uid() is null or pg_trigger_depth() > 1 or prive.droit('finances', 'c');
begin
  if tg_op = 'DELETE' then
    if old.com_statut = 'Payée' and not old.demo then raise exception 'La commission de cette transaction est payée. Annulez d''abord son paiement.'; end if;
    return old;
  end if;
  if tg_op = 'INSERT' then
    if not libre or new.part is null then new.part := coalesce((select part from public.cibles where employe_id = new.employe_id), (select part_agent from public.reglages where id = 'agence'), 0); end if;
    if not libre then new.com_statut := 'Due'; end if;
  else
    new.part := coalesce(new.part, old.part);
    -- Changer l'agent d'une commission encore due applique la part du nouvel agent
    if old.com_statut = 'Due' and new.com_statut = 'Due' and new.employe_id is distinct from old.employe_id and new.part = old.part then
      new.part := coalesce((select part from public.cibles where employe_id = new.employe_id), (select part_agent from public.reglages where id = 'agence'), 0);
      if not libre and new.part <> old.part then new.com_date := null; return new; end if;
    end if;
    if not libre and (new.part <> old.part or new.com_statut <> old.com_statut) then raise exception 'Seuls la comptabilité et la direction valident et paient les commissions.'; end if;
    if not libre and old.com_statut <> 'Due' and (new.commission <> old.commission or new.employe_id is distinct from old.employe_id) then raise exception 'Cette commission est déjà validée.'; end if;
    if old.com_statut = 'Payée' and new.com_statut = 'Payée' and (new.commission, new.part) is distinct from (old.commission, old.part) then raise exception 'Cette commission est déjà payée. Annulez d''abord son paiement.'; end if;
    if old.com_statut = 'Payée' and new.com_statut = 'Payée' and new.employe_id is distinct from old.employe_id then raise exception 'Cette commission est déjà payée. Annulez d''abord son paiement.'; end if;
  end if;
  new.com_date := case when new.com_statut = 'Payée' then coalesce(new.com_date, current_date) end;
  return new;
end $$;
create trigger c_commission before insert or update or delete on public.ventes for each row execute function prive.verifie_commission();
-- La part de l'agent, une fois payée, devient un décaissement
create function prive.depense_commission() returns trigger language plpgsql security definer set search_path = '' as $$
declare m bigint := round(new.commission * new.part / 100);
begin
  if new.com_statut = 'Payée' and m > 0 and new.employe_id is not null then
    if not exists (select 1 from public.mouvements where vente_id = new.id) then
      insert into public.mouvements (sens, agence_id, date, montant, mode, categorie, libelle, employe_id, bien_id, vente_id, demo)
      values ('Décaissement', new.agence_id, new.com_date, m, new.com_mode, 'Commission agent', 'Commission : ' || new.libelle, new.employe_id, new.bien_id, new.id, new.demo);
    end if;
  else delete from public.mouvements where vente_id = new.id; end if;
  return null;
end $$;
create trigger depense after insert or update on public.ventes for each row execute function prive.depense_commission();
create or replace function prive.verifie_depense() returns trigger language plpgsql security definer set search_path = '' as $$
declare a text;
begin
  if new.categorie in ('Salaire','Commission agent') then
    if new.sens <> 'Décaissement' or new.employe_id is null or (new.categorie = 'Salaire' and new.mois is null) then raise exception 'Indiquez l''employé et le mois de ce salaire.'; end if;
    if new.categorie = 'Commission agent' and new.vente_id is null then raise exception 'Une commission se paie depuis la page Ventes.'; end if;
    select nom, agence_id into new.beneficiaire, a from public.employes where id = new.employe_id;
    if a <> new.agence_id and new.categorie = 'Salaire' then raise exception 'Cet employé dépend d''une autre agence.'; end if;
  elsif new.employe_id is not null then raise exception 'Seul un salaire se rattache à un employé.';
  end if;
  -- Le montant d'une dépense automatique se corrige là d'où elle vient
  if tg_op = 'UPDATE' then new.travaux_id := old.travaux_id; new.vente_id := old.vente_id;
    if (old.travaux_id is not null or old.vente_id is not null) and pg_trigger_depth() = 1 then new.montant := old.montant; new.bien_id := old.bien_id; new.categorie := old.categorie; new.employe_id := old.employe_id; end if;
  elsif new.travaux_id is not null and pg_trigger_depth() = 1 then raise exception 'Cette dépense se crée depuis les travaux.';
  elsif new.vente_id is not null and pg_trigger_depth() = 1 then raise exception 'Une commission se paie depuis la page Ventes.';
  end if;
  return new;
end $$;
create or replace function prive.garde_depense() returns trigger language plpgsql security definer set search_path = '' as $$
begin
  if old.travaux_id is not null and pg_trigger_depth() = 1 then raise exception 'Cette dépense vient de travaux terminés. Corrigez ou supprimez les travaux.'; end if;
  if old.vente_id is not null and pg_trigger_depth() = 1 then raise exception 'Cette dépense est une commission payée. Annulez son paiement dans Ventes.'; end if;
  return old;
end $$;

/* ---------- 4. Journal des modifications, en lecture seule ---------- */
create table public.journal (
  id bigint generated always as identity primary key,
  objet text not null, fiche text not null, bien_id text, agence_id text, libelle text,
  champ text not null, avant text, apres text, par uuid, par_nom text, cree timestamp not null default now()
);
create index on public.journal (objet, fiche); create index on public.journal (agence_id, cree desc); create index on public.journal (bien_id);
create function prive.journalise() returns trigger language plpgsql security definer set search_path = '' as $$
declare a jsonb := to_jsonb(old); n jsonb; c text; b text; ag text; l text; qui text := (select nom from public.membres where user_id = auth.uid());
begin
  b := case when tg_table_name = 'biens' then old.id else a ->> 'bien_id' end;
  if tg_op = 'DELETE' and (a ->> 'demo')::boolean then delete from public.journal where objet = tg_table_name and fiche = old.id; return null; end if;
  ag := coalesce(a ->> 'agence_id', (select agence_id from public.biens where id = b));
  l := coalesce(a ->> 'titre', a ->> 'libelle', a ->> 'nom', concat_ws(', ', a ->> 'numero', (select titre from public.biens where id = b)));
  if tg_op = 'DELETE' then
    insert into public.journal (objet, fiche, bien_id, agence_id, libelle, champ, par, par_nom) values (tg_table_name, old.id, b, ag, l, 'suppression', auth.uid(), qui); return null;
  end if;
  n := to_jsonb(new);
  foreach c in array tg_argv loop
    if a -> c is distinct from n -> c then
      insert into public.journal (objet, fiche, bien_id, agence_id, libelle, champ, avant, apres, par, par_nom) values (tg_table_name, new.id, b, ag, l, c, a ->> c, n ->> c, auth.uid(), qui);
    end if;
  end loop;
  return null;
end $$;
create trigger z_journal after update or delete on public.biens for each row execute function prive.journalise('prix','statut','proprietaire_id');
create trigger z_journal after update or delete on public.clients for each row execute function prive.journalise('etape');
create trigger z_journal after update or delete on public.locations for each row execute function prive.journalise('loyer','caution','fin');
create trigger z_journal after update or delete on public.ventes for each row execute function prive.journalise('montant','commission','part','com_statut');
create trigger z_journal after update or delete on public.mandats for each row execute function prive.journalise('type','taux','debut','fin','resilie');
create trigger z_journal after update or delete on public.offres for each row execute function prive.journalise('montant','statut','etape');

/* ---------- 5. Règles d'accès ---------- */
do $$ declare t text; p text; begin
  foreach t in array array['relances','mandats','offres'] loop
    execute format('create trigger a_tampon before insert or update on public.%I for each row execute function prive.tampon()', t);
    execute format('create trigger b_agent before insert or update on public.%I for each row execute function prive.relie_agent()', t);
    p := '((select prive.est_responsable()) or (agence_id = (select prive.mon_agence()) and ((select prive.toute_agence()) or cree_par = (select auth.uid()) or employe_id = (select prive.mon_employe())'
      || case when t = 'relances' then '' else ' or bien_id in (select prive.mes_biens())' end || ')))';
    execute format('create policy "lire" on public.%I for select to authenticated using ((select prive.droit(''visites'',''l'')) and %s)', t, p);
    execute format('create policy "créer" on public.%I for insert to authenticated with check ((select prive.droit(''visites'',''c'')) and %s %s)', t, p,
      case when t = 'relances' then 'and client_id in (select id from public.clients)' else 'and bien_id in (select prive.mes_biens())' end);
    execute format('create policy "modifier" on public.%I for update to authenticated using ((select prive.droit(''visites'',''m'')) and %s) with check (%s %s)', t, p, p,
      case when t = 'relances' then 'and client_id in (select id from public.clients)' else 'and bien_id in (select prive.mes_biens())' end);
    execute format('create policy "supprimer" on public.%I for delete to authenticated using ((select prive.droit(''visites'',''s'')) and %s)', t, p);
  end loop;
  foreach t in array array['relances','mandats','offres','cibles','signatures','journal'] loop
    execute format('alter table public.%I enable row level security', t);
    execute format('revoke all on public.%I from anon, authenticated', t);
    execute format('grant all on public.%I to service_role', t);
    execute format('grant select %s on public.%I to authenticated', case t when 'journal' then '' when 'signatures' then ', insert' else ', insert, update, delete' end, t);
    if t not in ('journal','signatures') then execute format('alter publication supabase_realtime add table public.%I', t); end if;
  end loop;
end $$;
-- Chacun voit son objectif et sa part ; la gestion fixe ceux de son équipe, jamais les siens
create function prive.peut_viser(e text) returns boolean language sql stable security definer set search_path = '' as
$$ select prive.est_responsable() or (prive.est_gestion() and e is distinct from prive.mon_employe() and exists (select 1 from public.employes where id = e and agence_id = prive.mon_agence())) $$;
create policy "lire" on public.cibles for select to authenticated using (((select prive.est_membre()) and employe_id = (select prive.mon_employe())) or prive.peut_viser(employe_id));
create policy "créer" on public.cibles for insert to authenticated with check (prive.peut_viser(employe_id));
create policy "modifier" on public.cibles for update to authenticated using (prive.peut_viser(employe_id)) with check (prive.peut_viser(employe_id));
create policy "supprimer" on public.cibles for delete to authenticated using (prive.peut_viser(employe_id));
create policy "lire" on public.signatures for select to authenticated using ((select prive.est_membre()) and ((objet = 'mandats' and fiche in (select id from public.mandats))
  or (objet in ('offres','compromis') and fiche in (select id from public.offres)) or (objet = 'locations' and fiche in (select id from public.locations))));
create policy "créer" on public.signatures for insert to authenticated with check (((select prive.droit('visites','c')) and ((objet = 'mandats' and fiche in (select id from public.mandats))
  or (objet in ('offres','compromis') and fiche in (select id from public.offres)))) or ((select prive.droit('locations','c')) and objet = 'locations' and fiche in (select id from public.locations)));
create policy "lire" on public.journal for select to authenticated using ((select prive.est_responsable()) or ((select prive.est_gestion()) and agence_id = (select prive.mon_agence()))
  or (objet = 'biens' and champ = 'prix' and (select prive.droit('biens','l')) and fiche in (select prive.mes_biens())));
drop policy "lire son salaire" on public.mouvements;
create policy "lire son salaire" on public.mouvements for select to authenticated using (categorie in ('Salaire','Commission agent') and (select prive.est_membre()) and employe_id = (select prive.mon_employe()));

create or replace function prive.mes_clients() returns setof text language sql stable security definer set search_path = '' as $$
with b as (select prive.mes_biens() id)
select proprietaire_id from public.biens where id in (select id from b)
union select client_id from public.locations where bien_id in (select id from b)
union select client_id from public.offres where bien_id in (select id from b)
union select id from public.clients where bien_id in (select id from b) $$;

-- Position dans l'agence ce mois-ci, sans montrer les chiffres des collègues
create function public.classement() returns jsonb language sql stable security definer set search_path = '' as $$
with t as (select e.id, rank() over (order by coalesce(sum(v.commission), 0) desc) r, count(*) over () n
  from public.employes e left join public.ventes v on v.employe_id = e.id and v.date >= date_trunc('month', current_date)::date
  where prive.est_membre() and e.agence_id = prive.mon_agence() and e.statut = 'Actif' and (e.fonction = 'Agent immobilier' or e.id = prive.mon_employe()) group by e.id)
select jsonb_build_object('rang', r, 'total', n) from t where id = prive.mon_employe() and exists (select 1 from public.reglages where classement = 'oui') $$;

revoke all on all functions in schema prive from public;
revoke all on function public.classement() from public, anon;
grant execute on function public.classement() to authenticated;
grant execute on function prive.peut_viser(text) to authenticated;

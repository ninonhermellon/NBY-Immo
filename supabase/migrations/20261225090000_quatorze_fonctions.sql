-- Paiements déclarés, plans de paiement, départs, révisions de loyer, candidatures, biens confiés, entretiens, rapprochements, avis, vidéo du bien.

/* ---------- 1. Colonnes ---------- */
alter table public.biens add column video text check (video ~ '^https://www\.youtube\.com/watch\?v=[A-Za-z0-9_-]{11}$');
alter table public.locations add column revision date, add column taux_revision numeric check (taux_revision between 0 and 100);

/* ---------- 2. Tables ---------- */
create table public.paiements_declares (
  id text primary key default gen_random_uuid()::text,
  location_id text not null references public.locations(id) on delete cascade, client_id text references public.clients(id) on delete set null,
  bien_id text references public.biens(id) on delete cascade, agence_id text references public.agences(id),
  mois text not null check (mois ~ '^\d{4}-(0[1-9]|1[0-2])$'), montant bigint not null check (montant between 1 and 1000000000),
  mode text not null check (mode in ('MTN MoMo','Airtel Money','Chèque','Virement bancaire')), reference text check (length(reference) <= 80), date date not null default current_date,
  statut text not null default 'À vérifier' check (statut in ('À vérifier','Validé','Refusé')), motif text check (length(motif) <= 500),
  mouvement_id text references public.mouvements(id) on delete set null, traite_par text, avec_photo boolean not null default false,
  cree timestamp not null default now()
);
create table public.plans_paiement (
  id text primary key default gen_random_uuid()::text,
  location_id text not null references public.locations(id) on delete cascade, client_id text references public.clients(id) on delete set null,
  bien_id text references public.biens(id) on delete cascade, agence_id text references public.agences(id),
  total bigint not null check (total > 0), mois jsonb not null check (jsonb_typeof(mois) = 'array' and jsonb_array_length(mois) between 1 and 60),
  echeances jsonb not null check (jsonb_typeof(echeances) = 'array' and jsonb_array_length(echeances) between 1 and 36),
  -- « deja » : ce qui était payé sur ces mois avant le plan
  deja bigint not null default 0,
  statut text not null default 'En cours' check (statut in ('En cours','Annulé')), notes text check (length(notes) <= 2000),
  cree_par uuid references auth.users(id) on delete set null, auteur text, cree timestamp not null default now()
);
create unique index on public.plans_paiement (location_id) where statut = 'En cours';
create table public.departs (
  id text primary key default gen_random_uuid()::text,
  location_id text not null references public.locations(id) on delete cascade, client_id text references public.clients(id) on delete set null,
  bien_id text references public.biens(id) on delete cascade, agence_id text references public.agences(id),
  origine text not null default 'Agence' check (origine in ('Locataire','Agence')), recu_le date not null default current_date, sortie date not null, motif text check (length(motif) <= 1000),
  cles date, caution_reglee date, remis date,
  statut text not null default 'En cours' check (statut in ('Demandé','En cours','Terminé','Annulé')), notes text check (length(notes) <= 2000),
  cree_par uuid references auth.users(id) on delete set null, cree timestamp not null default now(), check (sortie >= recu_le)
);
create unique index on public.departs (location_id) where statut in ('Demandé','En cours');
create table public.revisions (
  id text primary key default gen_random_uuid()::text,
  location_id text not null references public.locations(id) on delete cascade, client_id text references public.clients(id) on delete set null,
  bien_id text references public.biens(id) on delete cascade, agence_id text references public.agences(id),
  date date not null, ancien bigint not null check (ancien >= 0), nouveau bigint not null check (nouveau > 0), taux numeric, applique date, notes text check (length(notes) <= 2000),
  cree_par uuid references auth.users(id) on delete set null, auteur text, cree timestamp not null default now()
);
create unique index on public.revisions (location_id) where applique is null;
create table public.candidatures (
  id text primary key default gen_random_uuid()::text,
  bien_id text not null references public.biens(id) on delete cascade, agence_id text references public.agences(id),
  nom text not null check (length(trim(nom)) between 2 and 120), tel text not null, email text check (length(email) <= 160), profession text check (length(profession) <= 120), employeur text check (length(employeur) <= 120),
  revenus bigint not null default 0 check (revenus between 0 and 1000000000), foyer smallint check (foyer between 1 and 30), entree date,
  garant_nom text check (length(garant_nom) <= 120), garant_tel text check (length(garant_tel) <= 30), garant_revenus bigint check (garant_revenus between 0 and 1000000000),
  texte text check (length(texte) <= 1000), nb_pieces smallint not null default 0,
  statut text not null default 'Nouvelle' check (statut in ('Nouvelle','À étudier','Retenue','Refusée')), note text check (length(note) <= 2000),
  client_id text references public.clients(id) on delete set null, cree timestamp not null default now()
);
create table public.pieces_jointes (
  id text primary key default gen_random_uuid()::text,
  paiement_id text references public.paiements_declares(id) on delete cascade, candidature_id text references public.candidatures(id) on delete cascade,
  nature text not null check (length(nature) <= 60), contenu text not null check (length(contenu) <= 1100000 and contenu ~ '^data:(image/jpeg|application/pdf);base64,[A-Za-z0-9+/=]+$'),
  cree timestamp not null default now(), check (num_nonnulls(paiement_id, candidature_id) = 1)
);
create index on public.pieces_jointes (paiement_id); create index on public.pieces_jointes (candidature_id);
create table public.biens_confies (
  id text primary key default gen_random_uuid()::text,
  agence_id text references public.agences(id), nom text not null check (length(trim(nom)) between 2 and 120), tel text not null, email text check (length(email) <= 160),
  operation text not null check (operation in ('Location','Vente')), type text not null check (type in ('Maison','Villa','Appartement','Immeuble','Parcelle','Bureau','Boutique')),
  ville text not null check (length(ville) <= 80), quartier text check (length(quartier) <= 80), surface numeric check (surface between 0 and 10000000), chambres smallint check (chambres between 0 and 100), prix bigint check (prix between 0 and 100000000000), texte text check (length(texte) <= 1000),
  statut text not null default 'Nouveau' check (statut in ('Nouveau','Contacté','Accepté','Sans suite')),
  client_id text references public.clients(id) on delete set null, bien_id text references public.biens(id) on delete set null, cree timestamp not null default now()
);
create table public.entretiens (
  id text primary key default gen_random_uuid()::text,
  bien_id text references public.biens(id) on delete cascade, agence_id text references public.agences(id),
  type text not null check (type in ('Groupe électrogène','Climatisation','Forage','Ascenseur','Plomberie','Électricité','Assurance','Contrat de service','Autre')),
  libelle text not null check (length(trim(libelle)) between 1 and 160), prestataire text check (length(prestataire) <= 160), tel text check (length(tel) <= 40), reference text check (length(reference) <= 80),
  prochaine date not null, periodicite smallint not null default 0 check (periodicite between 0 and 120), rappel smallint not null default 15 check (rappel between 0 and 180), cout bigint check (cout >= 0), dernier date, termine boolean not null default false, notes text check (length(notes) <= 2000),
  cree_par uuid references auth.users(id) on delete set null, cree timestamp not null default now()
);
create table public.rapprochements (
  id text primary key default gen_random_uuid()::text,
  agence_id text references public.agences(id), compte text not null check (compte in ('MTN MoMo','Airtel Money','Banque')), du date not null, au date not null, nom text check (length(nom) <= 200),
  lignes jsonb not null check (jsonb_typeof(lignes) = 'array' and jsonb_array_length(lignes) between 1 and 3000), statut text not null default 'En cours' check (statut in ('En cours','Terminé')), note text check (length(note) <= 2000),
  cree_par uuid references auth.users(id) on delete set null, auteur text, cree timestamp not null default now(), check (au >= du)
);
create table public.avis (
  id text primary key default gen_random_uuid()::text,
  visite_id text unique references public.visites(id) on delete cascade, plainte_id text unique references public.plaintes(id) on delete cascade,
  client_id text references public.clients(id) on delete set null, bien_id text references public.biens(id) on delete cascade, employe_id text references public.employes(id) on delete set null, agence_id text references public.agences(id),
  note smallint check (note between 1 and 5), texte text check (length(texte) <= 1000), le date, cree timestamp not null default now(), check (num_nonnulls(visite_id, plainte_id) = 1)
);

/* ---------- 3. Protections communes ---------- */
do $$ declare t text; c text; begin
  foreach t in array array['paiements_declares','plans_paiement','departs','revisions','candidatures','biens_confies','entretiens','rapprochements','avis'] loop
    execute format('create trigger a_tampon before insert or update on public.%I for each row execute function prive.tampon_erp()', t);
    execute format('create trigger zz_audit after insert or update or delete on public.%I for each row execute function prive.audite()', t);
    execute format('create trigger zz_corbeille after delete on public.%I for each row execute function prive.jette()', t);
    execute format('create trigger zz_corbeille_lien after update on public.%I for each row when (pg_trigger_depth() > 0) execute function prive.jette()', t);
    execute format('alter publication supabase_realtime add table public.%I', t);
    for c in select column_name from information_schema.columns where table_schema = 'public' and table_name = t and column_name in ('location_id','client_id','bien_id','agence_id','employe_id','mouvement_id','cree_par') loop
      execute format('create index on public.%I (%I)', t, c); end loop;
  end loop;
  foreach t in array array['paiements_declares','plans_paiement','departs','revisions','candidatures','biens_confies','entretiens','rapprochements','avis','pieces_jointes'] loop
    execute format('alter table public.%I enable row level security', t);
    execute format('revoke all on public.%I from anon, authenticated', t);
    execute format('grant all on public.%I to service_role', t);
  end loop;
end $$;
-- Le client et l'agence viennent de la location
create function prive.client_du_bail() returns trigger language plpgsql security definer set search_path = '' as $$
begin select l.client_id, b.agence_id into new.client_id, new.agence_id from public.locations l join public.biens b on b.id = l.bien_id where l.id = new.location_id; return new; end $$;
create trigger b_client before insert or update of location_id on public.paiements_declares for each row execute function prive.client_du_bail();
create trigger b_client before insert or update of location_id on public.plans_paiement for each row execute function prive.client_du_bail();
create trigger b_client before insert or update of location_id on public.departs for each row execute function prive.client_du_bail();
create trigger b_client before insert or update of location_id on public.revisions for each row execute function prive.client_du_bail();

grant select, delete on public.paiements_declares, public.avis to authenticated;
grant update (statut, motif, mouvement_id, traite_par) on public.paiements_declares to authenticated;
grant select, insert, delete on public.plans_paiement, public.departs, public.revisions, public.entretiens, public.rapprochements to authenticated;
grant update on public.plans_paiement, public.departs, public.entretiens, public.rapprochements to authenticated;
grant update (date, nouveau, taux, notes) on public.revisions to authenticated;
grant select, delete on public.candidatures, public.biens_confies to authenticated;
grant update (statut, note, client_id) on public.candidatures to authenticated;
grant update (statut, client_id, bien_id, agence_id) on public.biens_confies to authenticated;
grant select on public.pieces_jointes to authenticated;

create policy "lire" on public.paiements_declares for select to authenticated using ((select prive.droit('finances','l')) and agence_id in (select prive.mes_agences()));
create policy "modifier" on public.paiements_declares for update to authenticated using ((select prive.droit('finances','c')) and agence_id in (select prive.mes_agences())) with check (agence_id in (select prive.mes_agences()));
create policy "supprimer" on public.paiements_declares for delete to authenticated using ((select prive.droit('finances','s')) and agence_id in (select prive.mes_agences()));
create policy "lire" on public.plans_paiement for select to authenticated using (((select prive.droit('locations','l')) or (select prive.droit('factures','l'))) and bien_id in (select prive.mes_biens()));
create policy "créer" on public.plans_paiement for insert to authenticated with check (((select prive.droit('locations','m')) or (select prive.droit('factures','c'))) and bien_id in (select prive.mes_biens()));
create policy "modifier" on public.plans_paiement for update to authenticated using (((select prive.droit('locations','m')) or (select prive.droit('factures','c'))) and bien_id in (select prive.mes_biens())) with check (bien_id in (select prive.mes_biens()));
create policy "supprimer" on public.plans_paiement for delete to authenticated using ((select prive.est_responsable()));
do $$ declare t text; m text; begin
  foreach t in array array['departs','revisions','entretiens'] loop
    m := case t when 'entretiens' then 'travaux' else 'locations' end;
    execute format('create policy "lire" on public.%I for select to authenticated using ((select prive.droit(%L,''l'')) and (bien_id in (select prive.mes_biens())%s))', t, m, case t when 'entretiens' then ' or (bien_id is null and agence_id in (select prive.mes_agences()))' else '' end);
    execute format('create policy "créer" on public.%I for insert to authenticated with check ((select prive.droit(%L,''c'')) and (bien_id in (select prive.mes_biens())%s))', t, m, case t when 'entretiens' then ' or (bien_id is null and agence_id in (select prive.mes_agences()))' else '' end);
    execute format('create policy "modifier" on public.%I for update to authenticated using ((select prive.droit(%L,''m'')) and (bien_id in (select prive.mes_biens())%s)) with check (bien_id in (select prive.mes_biens())%s)', t, m, case t when 'entretiens' then ' or (bien_id is null and agence_id in (select prive.mes_agences()))' else '' end, case t when 'entretiens' then ' or (bien_id is null and agence_id in (select prive.mes_agences()))' else '' end);
    execute format('create policy "supprimer" on public.%I for delete to authenticated using ((select prive.droit(%L,''s'')) and (bien_id in (select prive.mes_biens())%s))', t, m, case t when 'entretiens' then ' or (bien_id is null and agence_id in (select prive.mes_agences()))' else '' end);
  end loop;
  execute 'create policy "lire" on public.candidatures for select to authenticated using ((select prive.droit(''visites'',''l'')) and (select prive.droit(''clients'',''l'')) and bien_id in (select prive.mes_biens()))';
  execute 'create policy "modifier" on public.candidatures for update to authenticated using ((select prive.droit(''visites'',''m'')) and bien_id in (select prive.mes_biens())) with check (bien_id in (select prive.mes_biens()))';
  execute 'create policy "supprimer" on public.candidatures for delete to authenticated using ((select prive.droit(''visites'',''s'')) and bien_id in (select prive.mes_biens()))';
  foreach t in array array['biens_confies','avis'] loop
    execute format('create policy "lire" on public.%I for select to authenticated using ((select prive.droit(''visites'',''l'')) and (select prive.droit(''clients'',''l'')) and %s)', t, case t when 'avis' then 'bien_id in (select prive.mes_biens())' else '(select prive.toute_agence()) and agence_id in (select prive.mes_agences())' end);
    execute format('create policy "supprimer" on public.%I for delete to authenticated using (%s)', t, case t when 'avis' then '(select prive.est_responsable())' else '(select prive.droit(''visites'',''s'')) and (select prive.toute_agence()) and agence_id in (select prive.mes_agences())' end);
  end loop;
end $$;
create policy "modifier" on public.biens_confies for update to authenticated using ((select prive.droit('visites','m')) and (select prive.toute_agence()) and agence_id in (select prive.mes_agences())) with check (agence_id in (select prive.mes_agences()));
create policy "lire" on public.rapprochements for select to authenticated using ((select prive.droit('finances','l')) and agence_id in (select prive.mes_agences()));
create policy "créer" on public.rapprochements for insert to authenticated with check ((select prive.droit('finances','c')) and agence_id in (select prive.mes_agences()));
create policy "modifier" on public.rapprochements for update to authenticated using ((select prive.droit('finances','c')) and agence_id in (select prive.mes_agences())) with check (agence_id in (select prive.mes_agences()));
create policy "supprimer" on public.rapprochements for delete to authenticated using ((select prive.droit('finances','c')) and agence_id in (select prive.mes_agences()));
-- Une pièce se lit avec le paiement ou la candidature qu'elle accompagne
create policy "lire" on public.pieces_jointes for select to authenticated using (paiement_id in (select id from public.paiements_declares) or candidature_id in (select id from public.candidatures));

/* ---------- 4. Paiements déclarés ---------- */
create function public.declarer_paiement(p_location text, p_mois text, p_montant bigint, p_mode text, p_reference text, p_date date, p_photo text) returns void language plpgsql security definer set search_path = '' as $$
declare moi text := prive.mon_client(); l public.locations; i text; nom text;
begin
  select * into l from public.locations where id = p_location and client_id = moi;
  if moi is null or l.id is null then raise exception 'Cette location n''est pas la vôtre.'; end if;
  if coalesce(p_mois, '') !~ '^\d{4}-(0[1-9]|1[0-2])$' or p_mois < to_char(l.debut, 'YYYY-MM') or p_mois > to_char(current_date + 366, 'YYYY-MM') then raise exception 'Choisissez le mois payé.'; end if;
  if coalesce(p_montant, 0) < 1 or p_montant > 1000000000 then raise exception 'Indiquez le montant payé.'; end if;
  if coalesce(p_mode, '') not in ('MTN MoMo','Airtel Money','Chèque','Virement bancaire') then raise exception 'Choisissez le moyen de paiement.'; end if;
  if coalesce(trim(p_reference), '') = '' and p_photo is null then raise exception 'Ajoutez la référence du paiement ou sa photo.'; end if;
  if p_date is null or p_date > current_date or p_date < current_date - 366 then raise exception 'Vérifiez la date du paiement.'; end if;
  if p_photo is not null and (length(p_photo) > 1100000 or p_photo !~ '^data:image/jpeg;base64,[A-Za-z0-9+/=]+$') then raise exception 'Cette photo ne peut pas être envoyée.'; end if;
  perform pg_advisory_xact_lock(7303);
  if exists (select 1 from public.paiements_declares where client_id = moi and location_id = l.id and mois = p_mois and montant = p_montant and statut = 'À vérifier') then raise exception 'Ce paiement est déjà déclaré. L''agence le vérifie.'; end if;
  if (select count(*) from public.paiements_declares where client_id = moi and cree > now() - interval '1 day') >= 10 then raise exception 'Vous avez déjà déclaré plusieurs paiements aujourd''hui. Appelez l''agence.'; end if;
  insert into public.paiements_declares (location_id, mois, montant, mode, reference, date, avec_photo) values (l.id, p_mois, p_montant, p_mode, nullif(left(trim(p_reference), 80), ''), p_date, p_photo is not null) returning id into i;
  if p_photo is not null then insert into public.pieces_jointes (paiement_id, nature, contenu) values (i, 'Preuve de paiement', p_photo); end if;
end $$;
-- Même règles que la caisse : la personne doit pouvoir enregistrer un encaissement
create function public.valider_paiement(p_id text, p_montant bigint, p_date date, p_libelle text) returns text language plpgsql set search_path = '' as $$
declare d public.paiements_declares; i text;
begin
  select * into d from public.paiements_declares where id = p_id for update;
  if d.id is null then raise exception 'Cette déclaration n''existe plus.'; end if;
  if d.statut <> 'À vérifier' then raise exception 'Cette déclaration est déjà traitée.'; end if;
  insert into public.mouvements (sens, agence_id, date, montant, mode, reference, categorie, libelle, location_id, mois)
    values ('Encaissement', d.agence_id, coalesce(p_date, current_date), p_montant, d.mode, d.reference, 'Loyer', left(p_libelle, 200), d.location_id, d.mois) returning id into i;
  update public.paiements_declares set statut = 'Validé', mouvement_id = i, traite_par = (select nom from public.membres where user_id = auth.uid()) where id = p_id;
  return i;
end $$;
create function prive.suite_paiement() returns trigger language plpgsql security definer set search_path = '' as $$
declare t text := to_char(new.montant, 'FM999G999G999G990');
begin
  t := replace(t, ',', ' ') || ' ' || prive.devise(new.agence_id);
  if tg_op = 'INSERT' then
    perform prive.previens(prive.concernes(new.agence_id, 'finances', 'c'), 'Paiement à vérifier', prive.nom_lie('client_id', new.client_id) || ' déclare ' || t || ' par ' || new.mode, 'declares', 'declare:' || new.id);
  elsif new.statut = 'Refusé' and old.statut <> 'Refusé' then
    perform prive.previens(prive.compte_client(new.client_id), 'Paiement non retrouvé', coalesce(new.motif, 'L''agence n''a pas retrouvé votre paiement de ' || t || '.'), 'cahier', 'declarenon:' || new.id);
  end if;
  return null;
end $$;
create trigger z_suite after insert or update of statut on public.paiements_declares for each row execute function prive.suite_paiement();
-- Le reçu supprimé remet la déclaration à vérifier
create function prive.rouvre_paiement() returns trigger language plpgsql set search_path = '' as $$
begin if old.mouvement_id is not null and new.mouvement_id is null then new.statut := 'À vérifier'; new.traite_par := null; end if; return new; end $$;
create trigger c_rouvre before update on public.paiements_declares for each row execute function prive.rouvre_paiement();

/* ---------- 5. Départs ---------- */
create function public.demander_depart(p_location text, p_sortie date, p_motif text) returns void language plpgsql security definer set search_path = '' as $$
declare moi text := prive.mon_client(); l public.locations; ag text;
begin
  select * into l from public.locations where id = p_location and client_id = moi and (fin is null or fin > current_date);
  if moi is null or l.id is null then raise exception 'Cette location n''est pas la vôtre.'; end if;
  if p_sortie is null or p_sortie <= current_date or p_sortie > current_date + 366 then raise exception 'Choisissez une date de départ dans les douze prochains mois.'; end if;
  if exists (select 1 from public.departs where location_id = l.id and statut in ('Demandé','En cours')) then raise exception 'Un départ est déjà en cours pour ce logement.'; end if;
  if (select count(*) from public.departs where client_id = moi and cree > now() - interval '1 day') >= 3 then raise exception 'Vous avez déjà envoyé plusieurs demandes aujourd''hui. Appelez l''agence.'; end if;
  insert into public.departs (location_id, origine, sortie, motif, statut) values (l.id, 'Locataire', p_sortie, nullif(left(trim(p_motif), 1000), ''), 'Demandé');
  select agence_id into ag from public.biens where id = l.bien_id;
  perform prive.previens(prive.concernes(ag, 'locations', 'm') || prive.compte_employe(l.employe_id), 'Préavis de départ', prive.nom_lie('location_id', l.id) || ', sortie le ' || to_char(p_sortie, 'DD/MM/YYYY'), 'departs', null);
end $$;
create function prive.suite_depart() returns trigger language plpgsql security definer set search_path = '' as $$
begin
  if old.statut = 'Demandé' and new.statut = 'En cours' then
    perform prive.previens(prive.compte_client(new.client_id), 'Départ confirmé', 'Votre sortie est prévue le ' || to_char(new.sortie, 'DD/MM/YYYY') || '. L''agence vous contacte pour l''état des lieux.', 'logement', 'depart:' || new.id);
  elsif old.statut = 'Demandé' and new.statut = 'Annulé' then
    perform prive.previens(prive.compte_client(new.client_id), 'Demande de départ annulée', 'Appelez l''agence pour en savoir plus.', 'logement', 'departnon:' || new.id);
  end if; return null;
end $$;
create trigger z_suite after update of statut on public.departs for each row execute function prive.suite_depart();

/* ---------- 6. Révision des loyers ---------- */
alter table public.signatures drop constraint signatures_objet_check;
alter table public.signatures add constraint signatures_objet_check check (objet in ('mandats','offres','compromis','locations','revisions'));
drop policy "lire" on public.signatures;
create policy "lire" on public.signatures for select to authenticated using ((select prive.est_membre()) and ((objet = 'mandats' and fiche in (select id from public.mandats)) or (objet in ('offres','compromis') and fiche in (select id from public.offres)) or (objet = 'locations' and fiche in (select id from public.locations)) or (objet = 'revisions' and fiche in (select id from public.revisions))));
drop policy "créer" on public.signatures;
create policy "créer" on public.signatures for insert to authenticated with check (((select prive.droit('visites','c')) and ((objet = 'mandats' and fiche in (select id from public.mandats)) or (objet in ('offres','compromis') and fiche in (select id from public.offres))))
  or ((select prive.droit('locations','c')) and ((objet = 'locations' and fiche in (select id from public.locations)) or (objet = 'revisions' and fiche in (select id from public.revisions)))));
create function prive.verifie_revision() returns trigger language plpgsql security definer set search_path = '' as $$
declare l public.locations;
begin
  if tg_op = 'DELETE' then
    if old.applique is not null and pg_trigger_depth() = 1 and coalesce(auth.uid()::text, '') <> '' then raise exception 'Cette révision est appliquée : elle reste dans l''historique du loyer.'; end if;
    return old;
  end if;
  if tg_op = 'UPDATE' and old.applique is not null and (new.date, new.nouveau) is distinct from (old.date, old.nouveau) then raise exception 'Cette révision est déjà appliquée.'; end if;
  if tg_op = 'INSERT' and coalesce(current_setting('prive.restaure', true), '') <> 'oui' then
    select * into l from public.locations where id = new.location_id; new.ancien := l.loyer; new.applique := null;
    if new.date < l.debut then raise exception 'La révision ne peut pas précéder le début du bail.'; end if;
  end if;
  new.taux := case when new.ancien > 0 then round((new.nouveau - new.ancien) * 100.0 / new.ancien, 2) end;
  return new;
end $$;
create trigger c_verifie before insert or update or delete on public.revisions for each row execute function prive.verifie_revision();
create trigger caduque after update or delete on public.revisions for each row execute function prive.caduque('date','nouveau');
-- L'avenant complète le bail : les signatures du bail restent valables
do $$ declare f text := pg_get_functiondef('prive.caduque()'::regprocedure); g text; begin
  g := replace(f, 'n := to_jsonb(new);', 'n := to_jsonb(new); if coalesce(current_setting(''prive.avenant'', true), '''') = ''oui'' then return null; end if;');
  if g = f then raise exception 'caduque'; end if; execute g; end $$;
create function prive.applique_revision(p_id text) returns void language plpgsql security definer set search_path = '' as $$
declare r public.revisions; l public.locations;
begin
  select * into r from public.revisions where id = p_id for update; select * into l from public.locations where id = r.location_id for update;
  if r.id is null then raise exception 'Cette révision n''existe plus.'; end if;
  if r.applique is not null then raise exception 'Cette révision est déjà appliquée.'; end if;
  if r.date > current_date then raise exception 'Le nouveau loyer commence le %.', to_char(r.date, 'DD/MM/YYYY'); end if;
  if l.loyer <> r.ancien then raise exception 'Le loyer a changé depuis cette révision. Supprimez-la puis recommencez.'; end if;
  perform set_config('prive.avenant', 'oui', true);
  update public.locations set loyer = r.nouveau, revision = (r.date + interval '1 year')::date where id = l.id;
  perform set_config('prive.avenant', '', true);
  update public.revisions set applique = current_date where id = p_id;
  perform prive.previens(prive.compte_client(l.client_id), 'Nouveau loyer', 'Votre loyer passe à ' || replace(to_char(r.nouveau, 'FM999G999G999G990'), ',', ' ') || ' ' || prive.devise(r.agence_id) || ' à partir du ' || to_char(r.date, 'DD/MM/YYYY') || '.', 'cahier', 'revision:' || r.id);
end $$;
create function public.appliquer_revision(p_id text) returns void language plpgsql security definer set search_path = '' as $$
begin
  if not prive.droit('locations','m') or not exists (select 1 from public.revisions where id = p_id and bien_id in (select prive.mes_biens())) then raise exception 'Vous n''avez pas le droit de modifier ce loyer.'; end if;
  perform prive.applique_revision(p_id);
end $$;

/* ---------- 7. Page publique : candidature et bien confié ---------- */
create function prive.nombre(t text) returns bigint language sql immutable set search_path = '' as $$ select nullif(left(regexp_replace(coalesce(t, ''), '\D', '', 'g'), 12), '')::bigint $$;
create function public.deposer_candidature(p jsonb) returns void language plpgsql security definer set search_path = '' as $$
declare a text; o text; i text; tt text := regexp_replace(coalesce(p ->> 'tel', ''), '\D', '', 'g'); x jsonb; n int := 0; poids bigint := 0; e date;
begin
  if length(trim(coalesce(p ->> 'nom', ''))) not between 2 and 120 then raise exception 'Indiquez votre nom.'; end if;
  if length(tt) not between 8 and 15 then raise exception 'Vérifiez votre numéro de téléphone.'; end if;
  if coalesce(prive.nombre(p ->> 'revenus'), 0) not between 1 and 1000000000 then raise exception 'Indiquez vos revenus du mois.'; end if;
  if coalesce(prive.nombre(p ->> 'foyer'), 1) not between 1 and 30 then raise exception 'Vérifiez le nombre de personnes.'; end if;
  if coalesce(prive.nombre(p ->> 'garant_revenus'), 0) > 1000000000 then raise exception 'Vérifiez les revenus du garant.'; end if;
  begin e := nullif(p ->> 'entree', '')::date; exception when others then raise exception 'Vérifiez la date d''entrée.'; end;
  select agence_id, operation into a, o from prive.en_vitrine() where id = p ->> 'bien';
  if a is null or o <> 'Location' then raise exception 'Ce bien n''est plus à louer.'; end if;
  if jsonb_typeof(coalesce(p -> 'pieces', '[]')) <> 'array' or jsonb_array_length(coalesce(p -> 'pieces', '[]')) > 6 then raise exception 'Envoyez six pièces au maximum.'; end if;
  select coalesce(sum(length(v ->> 'contenu')), 0) into poids from jsonb_array_elements(coalesce(p -> 'pieces', '[]')) v;
  if poids > 3500000 then raise exception 'Vos pièces sont trop lourdes. Envoyez-en moins, ou apportez-les à l''agence.'; end if;
  perform pg_advisory_xact_lock(7304);
  if exists (select 1 from public.candidatures where bien_id = p ->> 'bien' and right(regexp_replace(tel, '\D', '', 'g'), 8) = right(tt, 8) and statut <> 'Refusée') then raise exception 'Votre dossier est déjà enregistré pour ce bien. L''agence vous rappelle.'; end if;
  if (select count(*) from public.candidatures where right(regexp_replace(tel, '\D', '', 'g'), 8) = right(tt, 8) and cree > now() - interval '1 day') >= 5
    or (select count(*) from public.candidatures where cree > now() - interval '1 day') >= 40 then raise exception 'Trop de dossiers pour le moment. Appelez directement l''agence.'; end if;
  if poids > 0 and (select coalesce(sum(length(contenu)::bigint), 0) from public.pieces_jointes) + poids > 150000000 then raise exception 'Les pièces ne peuvent pas être reçues en ligne pour le moment. Envoyez votre dossier sans pièces, puis apportez-les à l''agence.'; end if;
  insert into public.candidatures (bien_id, agence_id, nom, tel, email, profession, employeur, revenus, foyer, entree, garant_nom, garant_tel, garant_revenus, texte, nb_pieces)
  values (p ->> 'bien', a, trim(p ->> 'nom'), left(trim(p ->> 'tel'), 30), nullif(left(trim(p ->> 'email'), 160), ''), nullif(left(trim(p ->> 'profession'), 120), ''), nullif(left(trim(p ->> 'employeur'), 120), ''), prive.nombre(p ->> 'revenus'), prive.nombre(p ->> 'foyer'), e,
    nullif(left(trim(p ->> 'garant_nom'), 120), ''), nullif(left(trim(p ->> 'garant_tel'), 30), ''), prive.nombre(p ->> 'garant_revenus'), nullif(left(trim(p ->> 'texte'), 1000), ''), jsonb_array_length(coalesce(p -> 'pieces', '[]'))) returning id into i;
  for x in select v from jsonb_array_elements(coalesce(p -> 'pieces', '[]')) v loop
    if coalesce(x ->> 'contenu', '') !~ '^data:(image/jpeg|application/pdf);base64,[A-Za-z0-9+/=]+$' or length(x ->> 'contenu') > 1100000 then raise exception 'Une pièce ne peut pas être envoyée. Choisissez une photo ou un PDF de moins de 800 Ko.'; end if;
    insert into public.pieces_jointes (candidature_id, nature, contenu) values (i, left(coalesce(nullif(trim(x ->> 'nature'), ''), 'Pièce'), 60), x ->> 'contenu');
  end loop;
  perform prive.previens(prive.concernes(a, 'visites', 'm'), 'Nouvelle candidature', trim(p ->> 'nom') || ', ' || prive.nom_lie('bien_id', p ->> 'bien'), 'annonces', 'candidature:' || i);
end $$;
create function public.agences_publiques() returns jsonb language sql stable security definer set search_path = '' as $$
  select coalesce(jsonb_agg(jsonb_build_object('id', id, 'nom', nom, 'ville', ville, 'tel', tels -> 0) order by nom), '[]') from public.agences $$;
create function public.confier_bien(p jsonb) returns void language plpgsql security definer set search_path = '' as $$
declare a public.agences; c text; i text; tt text := regexp_replace(coalesce(p ->> 'tel', ''), '\D', '', 'g');
begin
  if length(trim(coalesce(p ->> 'nom', ''))) not between 2 and 120 then raise exception 'Indiquez votre nom.'; end if;
  if length(tt) not between 8 and 15 then raise exception 'Vérifiez votre numéro de téléphone.'; end if;
  if coalesce(p ->> 'operation', '') not in ('Location','Vente') then raise exception 'Choisissez louer ou vendre.'; end if;
  if coalesce(p ->> 'type', '') not in ('Maison','Villa','Appartement','Immeuble','Parcelle','Bureau','Boutique') then raise exception 'Choisissez le type de bien.'; end if;
  select * into a from public.agences where id = p ->> 'agence'; if a.id is null then raise exception 'Choisissez l''agence la plus proche.'; end if;
  if coalesce(prive.nombre(p ->> 'surface'), 0) > 10000000 or coalesce(prive.nombre(p ->> 'chambres'), 0) > 100 or coalesce(prive.nombre(p ->> 'prix'), 0) > 100000000000 then raise exception 'Vérifiez la surface, les chambres et le prix.'; end if;
  perform pg_advisory_xact_lock(7305);
  if (select count(*) from public.biens_confies where right(regexp_replace(tel, '\D', '', 'g'), 8) = right(tt, 8) and cree > now() - interval '1 day') >= 3
    or (select count(*) from public.biens_confies where cree > now() - interval '1 day') >= 60 then raise exception 'Trop de demandes pour le moment. Appelez directement l''agence.'; end if;
  -- Le propriétaire devient un prospect, sauf s'il est déjà connu de cette agence
  select id into c from public.clients where agence_id = a.id and right(regexp_replace(coalesce(tel, ''), '\D', '', 'g'), 8) = right(tt, 8) order by cree limit 1;
  if c is null then
    insert into public.clients (nom, tel, email, etape, prospect, agence_id, source, notes)
    values (trim(p ->> 'nom'), left(trim(p ->> 'tel'), 30), nullif(left(trim(p ->> 'email'), 160), ''), 'Contact', true, a.id, 'Site internet', 'Souhaite confier un bien : ' || (p ->> 'type') || ', ' || coalesce(nullif(left(trim(p ->> 'ville'), 80), ''), a.ville)) returning id into c;
  end if;
  insert into public.biens_confies (agence_id, nom, tel, email, operation, type, ville, quartier, surface, chambres, prix, texte, client_id)
  values (a.id, trim(p ->> 'nom'), left(trim(p ->> 'tel'), 30), nullif(left(trim(p ->> 'email'), 160), ''), p ->> 'operation', p ->> 'type', coalesce(nullif(left(trim(p ->> 'ville'), 80), ''), a.ville, ''), nullif(left(trim(p ->> 'quartier'), 80), ''),
    prive.nombre(p ->> 'surface'), prive.nombre(p ->> 'chambres'), prive.nombre(p ->> 'prix'), nullif(left(trim(p ->> 'texte'), 1000), ''), c) returning id into i;
  perform prive.previens(prive.concernes(a.id, 'visites', 'm'), 'Un propriétaire confie son bien', trim(p ->> 'nom') || ', ' || (p ->> 'type'), 'annonces', 'confie:' || i);
end $$;
do $$ declare f text := pg_get_functiondef('public.annonces_publiques()'::regprocedure); g text; begin
  g := replace(f, '''photos'', b.photos,', '''photos'', b.photos, ''video'', b.video,'); if g = f then raise exception 'annonces'; end if; execute g; end $$;

/* ---------- 8. Avis ---------- */
create function prive.note_avis(p_id text, p_note int, p_texte text) returns void language plpgsql security definer set search_path = '' as $$
declare v public.avis;
begin
  if coalesce(p_note, 0) not between 1 and 5 then raise exception 'Choisissez une note de 1 à 5.'; end if;
  update public.avis set note = p_note, texte = nullif(left(trim(p_texte), 1000), ''), le = current_date where id = p_id and note is null returning * into v;
  if v.id is null then raise exception 'Votre avis est déjà enregistré. Merci.'; end if;
  perform prive.previens(prive.concernes(v.agence_id, 'visites', 'm') || prive.compte_employe(v.employe_id), 'Nouvel avis : ' || p_note || ' sur 5', coalesce(prive.nom_lie('client_id', v.client_id) || ', ', '') || case when v.visite_id is null then 'plainte' else 'visite' end || ' ' || coalesce(prive.nom_lie('bien_id', v.bien_id), ''), 'avis', 'avis:' || v.id, case when p_note <= 2 then 'alerte' else 'info' end);
end $$;
create function prive.ouvre_avis(p_visite text, p_plainte text) returns text language plpgsql security definer set search_path = '' as $$
declare i text;
begin
  if p_visite is not null then
    insert into public.avis (visite_id, client_id, bien_id, employe_id, agence_id) select v.id, v.client_id, v.bien_id, v.employe_id, b.agence_id from public.visites v left join public.biens b on b.id = v.bien_id where v.id = p_visite and v.statut = 'Effectuée' on conflict (visite_id) do nothing;
    select id into i from public.avis where visite_id = p_visite;
  else
    insert into public.avis (plainte_id, client_id, bien_id, agence_id) select p.id, p.client_id, p.bien_id, b.agence_id from public.plaintes p left join public.biens b on b.id = p.bien_id where p.id = p_plainte and p.statut = 'Résolue' on conflict (plainte_id) do nothing;
    select id into i from public.avis where plainte_id = p_plainte;
  end if;
  if i is null then raise exception 'L''avis se demande après une visite effectuée ou une plainte résolue.'; end if;
  return i;
end $$;
create function public.lien_avis(p_visite text, p_plainte text) returns text language plpgsql security definer set search_path = '' as $$
declare b text;
begin
  select bien_id into b from public.visites where id = p_visite; if p_visite is null then select bien_id into b from public.plaintes where id = p_plainte; end if;
  if not (prive.est_membre() and prive.droit(case when p_visite is null then 'plaintes' else 'visites' end, 'm')) or not (b in (select prive.mes_biens())) then raise exception 'Vous n''avez pas le droit de demander cet avis.'; end if;
  return prive.ouvre_avis(p_visite, p_plainte);
end $$;
create function public.donner_avis(p_visite text, p_plainte text, p_note int, p_texte text) returns void language plpgsql security definer set search_path = '' as $$
declare moi text := prive.mon_client();
begin
  if moi is null or not (exists (select 1 from public.visites where id = p_visite and client_id = moi) or (p_visite is null and exists (select 1 from public.plaintes where id = p_plainte and client_id = moi))) then raise exception 'Cet avis ne vous concerne pas.'; end if;
  perform prive.note_avis(prive.ouvre_avis(p_visite, p_plainte), p_note, p_texte);
end $$;
create function public.avis_demande(p_jeton text) returns jsonb language sql stable security definer set search_path = '' as $$
  select jsonb_build_object('nature', case when a.visite_id is null then 'plainte' else 'visite' end, 'bien', b.titre, 'agence', g.nom, 'fait', a.note is not null) from public.avis a left join public.biens b on b.id = a.bien_id left join public.agences g on g.id = a.agence_id where a.id = p_jeton $$;
create function public.noter_avis(p_jeton text, p_note int, p_texte text) returns void language plpgsql security definer set search_path = '' as $$
begin
  if not exists (select 1 from public.avis where id = p_jeton) then raise exception 'Ce lien n''est plus valable.'; end if;
  perform prive.note_avis(p_jeton, p_note, p_texte);
end $$;

/* ---------- 9. Espace client ---------- */
create function prive.recu_plan(l text, mm jsonb) returns bigint language sql stable security definer set search_path = '' as $$
  select coalesce(sum(m.montant), 0)::bigint from public.mouvements m where m.location_id = l and m.sens = 'Encaissement' and m.categorie = 'Loyer' and mm ? m.mois $$;
create function prive.paye_plan(p public.plans_paiement) returns bigint language sql stable security definer set search_path = '' as $$ select greatest(0, prive.recu_plan(p.location_id, p.mois) - p.deja) $$;
create function prive.depart_plan() returns trigger language plpgsql security definer set search_path = '' as $$ begin
  new.deja := case when tg_op = 'INSERT' then prive.recu_plan(new.location_id, new.mois) when new.mois is distinct from old.mois then prive.recu_plan(new.location_id, new.mois) else old.deja end; return new; end $$;
create trigger d_deja before insert or update on public.plans_paiement for each row execute function prive.depart_plan();
create function prive.espace_services(moi text) returns jsonb language sql stable security definer set search_path = '' as $$
select jsonb_build_object(
  'declares', coalesce((select jsonb_agg(jsonb_build_object('id', d.id, 'locationId', d.location_id, 'mois', d.mois, 'montant', d.montant, 'mode', d.mode, 'reference', d.reference, 'date', d.date, 'statut', d.statut, 'motif', d.motif, 'cree', d.cree) order by d.cree desc) from public.paiements_declares d where d.client_id = moi), '[]'),
  'plans', coalesce((select jsonb_agg(jsonb_build_object('id', p.id, 'locationId', p.location_id, 'total', p.total, 'echeances', p.echeances, 'paye', prive.paye_plan(p), 'cree', p.cree)) from public.plans_paiement p where p.client_id = moi and p.statut = 'En cours'), '[]'),
  'departs', coalesce((select jsonb_agg(jsonb_build_object('id', d.id, 'locationId', d.location_id, 'sortie', d.sortie, 'statut', d.statut, 'cles', d.cles, 'caution_reglee', d.caution_reglee) order by d.cree desc) from public.departs d where d.client_id = moi), '[]'),
  'revisions', coalesce((select jsonb_agg(jsonb_build_object('locationId', r.location_id, 'date', r.date, 'ancien', r.ancien, 'nouveau', r.nouveau, 'applique', r.applique)) from public.revisions r join public.locations l on l.id = r.location_id join public.biens b on b.id = l.bien_id where r.applique is not null and (l.client_id = moi or b.proprietaire_id = moi)), '[]'),
  'anoter', coalesce((select jsonb_agg(x) from (
    select jsonb_build_object('visite', v.id, 'bien', b.titre, 'date', v.date) x from public.visites v left join public.biens b on b.id = v.bien_id where v.client_id = moi and v.statut = 'Effectuée' and v.date > current_date - 60 and not exists (select 1 from public.avis a where a.visite_id = v.id and a.note is not null)
    union all select jsonb_build_object('plainte', p.id, 'bien', b.titre, 'objet', p.objet) from public.plaintes p left join public.biens b on b.id = p.bien_id where p.client_id = moi and p.statut = 'Résolue' and p.cree > now() - interval '120 days' and not exists (select 1 from public.avis a where a.plainte_id = p.id and a.note is not null)) y), '[]')) $$;
do $$ declare f text := pg_get_functiondef('public.mon_espace()'::regprocedure); g text; begin
  g := replace(f, 'from (select prive.espace_client() e) x', '|| prive.espace_services(prive.mon_client()) from (select prive.espace_client() e) x'); if g = f then raise exception 'mon_espace'; end if; execute g; end $$;

/* ---------- 10. Rappels de chaque jour ---------- */
create function prive.rappels_du_jour() returns void language plpgsql security definer set search_path = '' as $$
declare x record; e jsonb; j date := current_date; cumul bigint; d date;
begin
  for x in select p.*, prive.paye_plan(p) paye, prive.nom_lie('location_id', p.location_id) qui from public.plans_paiement p join public.locations l on l.id = p.location_id where p.statut = 'En cours' and not l.demo loop
    cumul := 0;
    for e in select v from jsonb_array_elements(x.echeances) with ordinality t(v, o) order by v ->> 'date', o loop
      cumul := cumul + (e ->> 'montant')::bigint; d := (e ->> 'date')::date; continue when cumul <= x.paye;
      if d between j and j + 3 then
        perform prive.previens(prive.concernes(x.agence_id, 'finances', 'c'), 'Échéance du plan de paiement le ' || to_char(d, 'DD/MM/YYYY'), x.qui, 'recouvrement/' || x.location_id, 'plan:' || x.id || ':' || d);
        perform prive.previens(prive.compte_client(x.client_id), 'Échéance à payer le ' || to_char(d, 'DD/MM/YYYY'), 'Elle fait partie de votre plan de paiement.', 'cahier', 'plan:' || x.id || ':' || d);
      elsif d < j then perform prive.previens(prive.concernes(x.agence_id, 'finances', 'c'), 'Plan de paiement en retard', x.qui || ', échéance du ' || to_char(d, 'DD/MM/YYYY'), 'recouvrement/' || x.location_id, 'planretard:' || x.id || ':' || d, 'alerte');
      end if;
    end loop;
  end loop;
  for x in select r.id from public.revisions r where r.applique is null and r.date <= j and (select count(distinct role) from public.signatures where objet = 'revisions' and fiche = r.id and valide) = 2 loop
    begin perform prive.applique_revision(x.id); exception when others then raise warning 'révision : %', sqlerrm; end;
  end loop;
  for x in select l.id, l.revision, l.employe_id, b.agence_id ag, prive.nom_lie('location_id', l.id) qui from public.locations l join public.biens b on b.id = l.bien_id where not l.demo and l.revision between j and j + 30 and (l.fin is null or l.fin > l.revision) and not exists (select 1 from public.revisions r where r.location_id = l.id and r.applique is null) loop
    perform prive.previens(prive.concernes(x.ag, 'locations', 'm') || prive.compte_employe(x.employe_id), 'Loyer à réviser le ' || to_char(x.revision, 'DD/MM/YYYY'), x.qui, 'revisions', 'reviser:' || x.id || ':' || x.revision);
  end loop;
  for x in select * from public.entretiens where not termine and prochaine <= j + rappel loop
    perform prive.previens(prive.concernes(x.agence_id, 'travaux', 'm'), case when x.prochaine < j then x.type || ' en retard' when x.type in ('Assurance','Contrat de service') then x.type || ' qui expire le ' || to_char(x.prochaine, 'DD/MM/YYYY') else 'Entretien prévu le ' || to_char(x.prochaine, 'DD/MM/YYYY') end, concat_ws(', ', x.libelle, prive.nom_lie('bien_id', x.bien_id)), 'entretiens', 'entretien:' || x.id || ':' || x.prochaine || case when x.prochaine < j then ':retard' else '' end, case when x.prochaine < j then 'alerte' else 'info' end);
  end loop;
  for x in select * from public.departs where statut = 'En cours' and sortie between j and j + 7 loop
    perform prive.previens(prive.concernes(x.agence_id, 'locations', 'm'), 'Sortie prévue le ' || to_char(x.sortie, 'DD/MM/YYYY'), prive.nom_lie('location_id', x.location_id), 'departs', 'sortie:' || x.id || ':' || x.sortie);
  end loop;
  -- Les pièces des candidats ne sont pas gardées plus longtemps que nécessaire
  delete from public.pieces_jointes p using public.candidatures c where c.id = p.candidature_id and (c.cree < j - 180 or (c.statut = 'Refusée' and c.cree < j - 30));
  delete from public.pieces_jointes p using public.paiements_declares c where c.id = p.paiement_id and c.cree < j - 400;
end $$;
do $$ declare f text := pg_get_functiondef('prive.quotidien()'::regprocedure); g text; begin
  g := regexp_replace(f, 'perform prive\.fetes_du_jour\(\);', 'perform prive.fetes_du_jour(); perform prive.rappels_du_jour();'); if g = f then raise exception 'quotidien'; end if; execute g; end $$;

/* ---------- 11. Droits d'exécution ---------- */
revoke all on all functions in schema prive from public;
revoke all on function public.declarer_paiement(text,text,bigint,text,text,date,text), public.valider_paiement(text,bigint,date,text), public.demander_depart(text,date,text), public.appliquer_revision(text), public.lien_avis(text,text), public.donner_avis(text,text,int,text),
  public.deposer_candidature(jsonb), public.confier_bien(jsonb), public.agences_publiques(), public.avis_demande(text), public.noter_avis(text,int,text) from public, anon;
grant execute on function public.declarer_paiement(text,text,bigint,text,text,date,text), public.valider_paiement(text,bigint,date,text), public.demander_depart(text,date,text), public.appliquer_revision(text), public.lien_avis(text,text), public.donner_avis(text,text,int,text) to authenticated;
grant execute on function public.deposer_candidature(jsonb), public.confier_bien(jsonb), public.agences_publiques(), public.avis_demande(text), public.noter_avis(text,int,text) to anon, authenticated;

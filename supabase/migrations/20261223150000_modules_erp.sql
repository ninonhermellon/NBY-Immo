-- Relances de loyers, clôture de caisse, achats, états des lieux, budgets, déclarations, validation des dépenses,
-- écritures comptables, annonces publiques, copropriété, stock, clés et sauvegardes.

/* ---------- 1. Quatre droits de plus : achats, compta, copro, stock ---------- */
create or replace function prive.droits_defaut(r text) returns jsonb language sql immutable set search_path = '' as $$
select case r
  when 'gestionnaire' then '{"biens":"lcms","clients":"lcms","locations":"lcms","visites":"lcms","messages":"lcms","ventes":"lcms","plaintes":"lcms","travaux":"lcms","employes":"lcm","factures":"l","rh":"lcm","achats":"lcm","copro":"lcms","stock":"lcms"}'
  when 'agent' then '{"biens":"lm","clients":"lcm","locations":"lcm","visites":"lcms","messages":"lcms","ventes":"lc","plaintes":"lcm","travaux":"lcm","employes":"l","factures":"l","stock":"l"}'
  when 'comptable' then '{"biens":"l","clients":"lcm","locations":"l","ventes":"lcms","travaux":"l","employes":"l","paie":"lcms","factures":"lcms","finances":"lcms","achats":"lcms","compta":"lcms","copro":"lcm","stock":"l"}'
  when 'caissier' then '{"biens":"l","clients":"lc","locations":"l","employes":"l","paie":"l","factures":"lcms","finances":"lcms","achats":"l","copro":"l"}'
  else '{}' end::jsonb $$;
update public.membres set droits = droits || case role
  when 'gestionnaire' then '{"achats":"lcm","copro":"lcms","stock":"lcms"}'
  when 'agent' then '{"stock":"l"}'
  when 'comptable' then '{"achats":"lcms","compta":"lcms","copro":"lcm","stock":"l"}'
  when 'caissier' then '{"achats":"l","copro":"l"}' else '{}' end::jsonb
where role <> 'client' and not droits ? 'achats' and not droits ? 'stock';

alter table public.reglages
  add column seuil_depense bigint check (seuil_depense >= 0),
  add column cnss_salarie numeric check (cnss_salarie between 0 and 100),
  add column cnss_patronal numeric check (cnss_patronal between 0 and 100),
  add column jour_declaration integer check (jour_declaration between 1 and 28);
alter table public.biens add column en_ligne boolean not null default false;

/* ---------- 2. Tables ---------- */
create table public.relances_loyer (
  id text primary key default gen_random_uuid()::text,
  location_id text not null references public.locations(id) on delete cascade,
  bien_id text not null references public.biens(id) on delete cascade,
  niveau text not null check (niveau in ('Rappel','Relance','Mise en demeure')),
  canal text not null check (canal in ('WhatsApp','SMS','Email','Appel','Courrier','En agence')),
  montant bigint not null default 0 check (montant >= 0), mois integer not null default 0,
  texte text check (length(texte) <= 4000), promesse date, auteur text,
  cree_par uuid references auth.users(id) on delete set null, cree timestamp not null default now()
);
create table public.clotures (
  id text primary key default gen_random_uuid()::text,
  agence_id text not null references public.agences(id) on delete restrict,
  date date not null, comptes jsonb not null, billets jsonb, ecart bigint not null default 0,
  regularise boolean not null default false, note text check (length(note) <= 2000), auteur text,
  cree_par uuid references auth.users(id) on delete set null, cree timestamp not null default now(),
  unique (agence_id, date)
);
create table public.fournisseurs (
  id text primary key default gen_random_uuid()::text,
  nom text not null, activite text, contact text, tel text, email text, adresse text, rccm text, niu text, compte text, notes text,
  actif boolean not null default true,
  cree_par uuid references auth.users(id) on delete set null, cree timestamp not null default now()
);
create table public.achats (
  id text primary key default gen_random_uuid()::text,
  numero text unique, agence_id text not null references public.agences(id) on delete restrict,
  fournisseur_id text not null references public.fournisseurs(id) on delete restrict,
  bien_id text references public.biens(id) on delete restrict,
  etape text not null default 'Devis' check (etape in ('Devis','Bon de commande','Facture','Annulé')),
  nature text not null default 'Autre', objet text not null, date date not null, echeance date, recu_le date, reference text,
  lignes jsonb not null, taxe numeric not null default 0 check (taxe between 0 and 100),
  ht bigint not null default 0, total bigint not null default 0, paye bigint not null default 0,
  nom text, fichier text unique, notes text check (length(notes) <= 2000),
  cree_par uuid references auth.users(id) on delete set null, cree timestamp not null default now(),
  check (echeance is null or echeance >= date)
);
create table public.etats_lieux (
  id text primary key default gen_random_uuid()::text,
  location_id text not null references public.locations(id) on delete cascade,
  bien_id text not null references public.biens(id) on delete cascade,
  type text not null check (type in ('Entrée','Sortie')), date date not null,
  pieces jsonb not null default '[]', compteurs jsonb not null default '{}', cles integer check (cles between 0 and 99),
  observations text check (length(observations) <= 4000), retenue bigint not null default 0 check (retenue >= 0), motif_retenue text,
  signatures jsonb not null default '{}', fichiers text[] not null default '{}',
  cree_par uuid references auth.users(id) on delete set null, cree timestamp not null default now(),
  unique (location_id, type)
);
create table public.budgets (
  id text primary key default gen_random_uuid()::text,
  agence_id text not null references public.agences(id) on delete cascade,
  annee integer not null check (annee between 2000 and 2100),
  sens text not null check (sens in ('Encaissement','Décaissement')), categorie text not null,
  montant bigint not null check (montant >= 0), cree timestamp not null default now(),
  unique (agence_id, annee, sens, categorie)
);
create table public.declarations (
  id text primary key default gen_random_uuid()::text,
  agence_id text not null references public.agences(id) on delete restrict,
  type text not null check (type in ('CNSS','Impôt sur les salaires','TVA','Impôt sur les sociétés','Patente','Taxe foncière','Autre')),
  libelle text, mois text not null check (mois ~ '^\d{4}-(0[1-9]|1[0-2])$'), echeance date not null,
  base bigint not null default 0 check (base >= 0), montant bigint not null default 0 check (montant >= 0),
  part_patronale bigint not null default 0 check (part_patronale >= 0),
  statut text not null default 'À préparer' check (statut in ('À préparer','Déclarée','Payée')),
  depot date, reference text, nom text, fichier text unique, notes text check (length(notes) <= 2000),
  cree_par uuid references auth.users(id) on delete set null, cree timestamp not null default now(),
  check (part_patronale <= montant)
);
create unique index declarations_mois on public.declarations (agence_id, type, mois) where type <> 'Autre';
create table public.demandes_depense (
  id text primary key default gen_random_uuid()::text,
  agence_id text not null references public.agences(id) on delete restrict,
  objet text not null check (length(objet) between 1 and 300), montant bigint not null check (montant > 0),
  categorie text not null, mode text not null default 'Espèces', beneficiaire text, motif text check (length(motif) <= 2000),
  bien_id text references public.biens(id) on delete set null, client_id text references public.clients(id) on delete set null,
  copro_id text, source text,
  statut text not null default 'En attente' check (statut in ('En attente','Accordée','Refusée','Payée')),
  auteur text, reponse text check (length(reponse) <= 2000), decide_par text, decide_le date,
  cree_par uuid references auth.users(id) on delete set null, cree timestamp not null default now()
);
create unique index demandes_source on public.demandes_depense (source) where source is not null and statut in ('En attente','Accordée');
create table public.ecritures (
  id text primary key default gen_random_uuid()::text,
  agence_id text not null references public.agences(id) on delete restrict,
  date date not null, libelle text not null, piece text, lignes jsonb not null,
  cree_par uuid references auth.users(id) on delete set null, cree timestamp not null default now()
);
create table public.demandes_visite (
  id text primary key default gen_random_uuid()::text,
  bien_id text not null references public.biens(id) on delete cascade,
  agence_id text not null references public.agences(id) on delete restrict,
  nom text not null check (length(nom) between 2 and 120), tel text not null check (length(tel) <= 30),
  souhait date, moment text, texte text check (length(texte) <= 1000),
  statut text not null default 'Nouvelle' check (statut in ('Nouvelle','Planifiée','Sans suite')),
  cree timestamp not null default now()
);
create table public.coproprietes (
  id text primary key default gen_random_uuid()::text,
  agence_id text not null references public.agences(id) on delete restrict,
  nom text not null, bien_id text references public.biens(id) on delete set null, adresse text, notes text,
  cree timestamp not null default now()
);
alter table public.demandes_depense add foreign key (copro_id) references public.coproprietes(id) on delete set null;
create table public.lots_copro (
  id text primary key default gen_random_uuid()::text,
  copro_id text not null references public.coproprietes(id) on delete cascade,
  numero text not null, client_id text not null references public.clients(id) on delete restrict,
  tantiemes integer not null check (tantiemes > 0), description text, cree timestamp not null default now(),
  unique (copro_id, numero)
);
create table public.charges_copro (
  id text primary key default gen_random_uuid()::text,
  copro_id text not null references public.coproprietes(id) on delete cascade,
  libelle text not null, date date not null, echeance date not null, montant bigint not null check (montant > 0),
  cree timestamp not null default now(), check (echeance >= date)
);
create table public.appels_copro (
  id text primary key default gen_random_uuid()::text,
  charge_id text not null references public.charges_copro(id) on delete cascade,
  copro_id text not null references public.coproprietes(id) on delete cascade,
  lot_id text not null references public.lots_copro(id) on delete restrict,
  client_id text not null references public.clients(id) on delete restrict,
  montant bigint not null check (montant >= 0), paye bigint not null default 0, cree timestamp not null default now()
);
create table public.articles (
  id text primary key default gen_random_uuid()::text,
  agence_id text not null references public.agences(id) on delete restrict,
  nom text not null, famille text not null default 'Fournitures', unite text not null default 'pièce',
  quantite numeric not null default 0 check (quantite >= 0), seuil numeric not null default 0 check (seuil >= 0),
  prix bigint not null default 0 check (prix >= 0), emplacement text, notes text, cree timestamp not null default now()
);
create table public.stock_mouvements (
  id text primary key default gen_random_uuid()::text,
  article_id text not null references public.articles(id) on delete cascade,
  sens text not null check (sens in ('Entrée','Sortie')), quantite numeric not null check (quantite > 0),
  date date not null, motif text, bien_id text references public.biens(id) on delete set null,
  employe_id text references public.employes(id) on delete set null, auteur text, cree timestamp not null default now()
);
create table public.cles (
  id text primary key default gen_random_uuid()::text,
  agence_id text not null references public.agences(id) on delete restrict,
  bien_id text not null references public.biens(id) on delete cascade,
  repere text not null, nombre integer not null default 1 check (nombre between 1 and 99), emplacement text, notes text,
  cree timestamp not null default now(), unique (agence_id, repere)
);
create table public.cles_sorties (
  id text primary key default gen_random_uuid()::text,
  cle_id text not null references public.cles(id) on delete cascade,
  detenteur text not null, tel text, motif text, sortie date not null, prevu date, rendu date, auteur text,
  cree timestamp not null default now(), check (prevu is null or prevu >= sortie), check (rendu is null or rendu >= sortie)
);
create unique index cles_dehors on public.cles_sorties (cle_id) where rendu is null;
create table public.sauvegardes (
  id text primary key default gen_random_uuid()::text,
  fiches integer not null, taille bigint not null, fichiers boolean not null default false, auteur text,
  cree_par uuid references auth.users(id) on delete set null, cree timestamp not null default now()
);

alter table public.mouvements
  add column achat_id text references public.achats(id) on delete restrict,
  add column declaration_id text unique references public.declarations(id) on delete restrict,
  add column cloture_id text references public.clotures(id) on delete cascade,
  add column appel_id text references public.appels_copro(id) on delete restrict,
  add column copro_id text references public.coproprietes(id) on delete restrict,
  add column demande_id text references public.demandes_depense(id) on delete restrict,
  add column transfert text;

create index on public.relances_loyer (location_id); create index on public.relances_loyer (bien_id);
create index on public.achats (agence_id); create index on public.achats (fournisseur_id); create index on public.achats (bien_id);
create index on public.etats_lieux (bien_id); create index on public.declarations (agence_id);
create index on public.demandes_depense (agence_id); create index on public.demandes_depense (bien_id); create index on public.demandes_depense (client_id); create index on public.demandes_depense (copro_id);
create index on public.ecritures (agence_id); create index on public.demandes_visite (bien_id); create index on public.demandes_visite (agence_id, cree);
create index on public.coproprietes (agence_id); create index on public.coproprietes (bien_id); create index on public.lots_copro (client_id);
create index on public.charges_copro (copro_id); create index on public.appels_copro (charge_id); create index on public.appels_copro (copro_id); create index on public.appels_copro (lot_id); create index on public.appels_copro (client_id);
create index on public.articles (agence_id); create index on public.stock_mouvements (article_id); create index on public.stock_mouvements (bien_id); create index on public.stock_mouvements (employe_id);
create index on public.cles (bien_id); create index on public.cles_sorties (cle_id);
create index on public.mouvements (achat_id); create index on public.mouvements (cloture_id); create index on public.mouvements (appel_id); create index on public.mouvements (copro_id); create index on public.mouvements (demande_id); create index on public.mouvements (transfert);
do $$ declare t text; begin
  foreach t in array array['relances_loyer','clotures','fournisseurs','achats','etats_lieux','declarations','demandes_depense','ecritures','sauvegardes'] loop
    execute format('create index on public.%I (cree_par)', t);
  end loop;
end $$;

/* ---------- 3. Règles ---------- */
-- Agence, auteur et bien d'une fiche, sans dépendre de ce que l'écran envoie
create function prive.tampon_erp() returns trigger language plpgsql security definer set search_path = '' as $$
declare j jsonb := to_jsonb(new); a text;
begin
  if j ? 'cree_par' then
    if tg_op = 'UPDATE' then new.cree_par := old.cree_par; elsif auth.uid() is not null then new.cree_par := auth.uid(); end if;
  end if;
  if j ? 'auteur' then
    if tg_op = 'UPDATE' then new.auteur := old.auteur; elsif auth.uid() is not null then new.auteur := (select nom from public.membres where user_id = auth.uid()); end if;
  end if;
  if j ? 'location_id' then select bien_id into new.bien_id from public.locations where id = new.location_id; end if;
  if j ? 'agence_id' then if new.agence_id is null then
    if j ->> 'bien_id' is not null then select agence_id into a from public.biens where id = j ->> 'bien_id'; end if;
    new.agence_id := coalesce(a, prive.mon_agence(), 'principale');
  end if; end if;
  return new;
end $$;
do $$ declare t text; begin
  foreach t in array array['relances_loyer','clotures','fournisseurs','achats','etats_lieux','declarations','demandes_depense','ecritures','coproprietes','articles','stock_mouvements','cles','cles_sorties','sauvegardes'] loop
    execute format('create trigger a_tampon before insert or update on public.%I for each row execute function prive.tampon_erp()', t);
  end loop;
end $$;

-- Achats : total calculé par la base, payé calculé d'après la caisse
create function prive.verifie_achat() returns trigger language plpgsql security definer set search_path = '' as $$
declare s numeric;
begin
  if tg_op = 'INSERT' then new.numero := prive.numero('ACH', new.date); new.paye := 0;
  else new.numero := old.numero; if pg_trigger_depth() = 1 then new.paye := old.paye; end if; end if;
  if jsonb_typeof(new.lignes) <> 'array' or jsonb_array_length(new.lignes) not between 1 and 60 then raise exception 'Ajoutez au moins une ligne.'; end if;
  select sum(round((x ->> 'qte')::numeric * (x ->> 'prix')::numeric)) into s from jsonb_array_elements(new.lignes) x where (x ->> 'qte')::numeric > 0 and (x ->> 'prix')::numeric >= 0;
  new.ht := coalesce(s, 0); new.total := round(new.ht * (1 + new.taxe / 100));
  if new.total <= 0 then raise exception 'Indiquez au moins un prix.'; end if;
  if new.paye > new.total then raise exception 'Le total ne peut pas être inférieur à ce qui est déjà payé.'; end if;
  if new.paye > 0 and new.etape in ('Devis','Annulé') then raise exception 'Cet achat a des paiements : supprimez-les d''abord dans Finances.'; end if;
  if new.paye > 0 and tg_op = 'UPDATE' and new.agence_id <> old.agence_id then raise exception 'Cet achat a des paiements : son agence ne peut plus changer.'; end if;
  return new;
end $$;
create trigger verifie before insert or update on public.achats for each row execute function prive.verifie_achat();

-- Clôture : la base calcule ce qu'il devrait y avoir, compte par compte
create function prive.verifie_cloture() returns trigger language plpgsql security definer set search_path = '' as $$
declare c text; v bigint; t bigint; r jsonb := '[]'; e bigint := 0; d date;
begin
  perform 1 from public.agences where id = new.agence_id for update;
  if new.date > current_date + 1 then raise exception 'Une journée à venir ne peut pas être clôturée.'; end if;
  select max(date) into d from public.clotures where agence_id = new.agence_id;
  if d >= new.date then raise exception 'La caisse est déjà clôturée au %.', to_char(d, 'DD/MM/YYYY'); end if;
  foreach c in array array['Espèces','MTN MoMo','Airtel Money','Banque'] loop
    select (x ->> 'compte')::bigint into v from jsonb_array_elements(new.comptes) x where x ->> 'nom' = c;
    if v is null then raise exception 'Indiquez le montant compté pour : %.', c; end if;
    select coalesce(sum(case sens when 'Encaissement' then montant else -montant end), 0) into t from public.mouvements
      where agence_id = new.agence_id and date <= new.date and case when mode in ('Chèque','Virement bancaire') then 'Banque' else mode end = c;
    r := r || jsonb_build_object('nom', c, 'theorique', t, 'compte', v, 'ecart', v - t); e := e + abs(v - t); v := null;
  end loop;
  new.comptes := r; new.ecart := (select sum((x ->> 'ecart')::bigint) from jsonb_array_elements(r) x);
  if e = 0 then new.regularise := false; elsif coalesce(trim(new.note), '') = '' then raise exception 'Expliquez l''écart en quelques mots.'; end if;
  return new;
end $$;
create trigger verifie before insert on public.clotures for each row execute function prive.verifie_cloture();
create function prive.regularise_cloture() returns trigger language plpgsql security definer set search_path = '' as $$
declare x jsonb; v bigint;
begin
  if new.regularise then
    for x in select * from jsonb_array_elements(new.comptes) loop
      v := (x ->> 'ecart')::bigint;
      if v <> 0 then insert into public.mouvements (sens, agence_id, date, montant, mode, categorie, libelle, cloture_id)
        values (case when v > 0 then 'Encaissement' else 'Décaissement' end, new.agence_id, new.date, abs(v), case x ->> 'nom' when 'Banque' then 'Virement bancaire' else x ->> 'nom' end,
          'Écart de caisse', 'Écart de caisse du ' || to_char(new.date, 'DD/MM/YYYY'), new.id); end if;
    end loop;
  end if;
  return null;
end $$;
create trigger regularise after insert on public.clotures for each row execute function prive.regularise_cloture();

-- État des lieux : modifier le contenu annule une signature ; signé par les deux, il ne change plus
create function prive.verifie_etat() returns trigger language plpgsql security definer set search_path = '' as $$
begin
  if jsonb_typeof(new.pieces) <> 'array' or jsonb_array_length(new.pieces) > 60 then raise exception 'Trop de pièces.'; end if;
  if length(new.signatures::text) > 600000 or length(new.pieces::text) > 200000 then raise exception 'Cet état des lieux est trop lourd.'; end if;
  select coalesce(array_agg(f), '{}') into new.fichiers from jsonb_array_elements(new.pieces) p, jsonb_array_elements_text(case when jsonb_typeof(p -> 'photos') = 'array' then p -> 'photos' else '[]' end) f;
  if tg_op = 'UPDATE' then
    if (new.location_id, new.type, new.date, new.pieces, new.compteurs, new.retenue) is distinct from (old.location_id, old.type, old.date, old.pieces, old.compteurs, old.retenue)
      or new.cles is distinct from old.cles or new.observations is distinct from old.observations or new.motif_retenue is distinct from old.motif_retenue then
      if old.signatures ? 'client' and old.signatures ? 'agence' then raise exception 'Cet état des lieux est signé : il ne peut plus être modifié.'; end if;
      new.signatures := '{}';
    elsif old.signatures ? 'client' and old.signatures ? 'agence' then new.signatures := old.signatures; end if;
  end if;
  return new;
end $$;
create trigger verifie before insert or update on public.etats_lieux for each row execute function prive.verifie_etat();

create function prive.verifie_declaration() returns trigger language plpgsql security definer set search_path = '' as $$
declare p boolean := tg_op = 'UPDATE' and exists (select 1 from public.mouvements where declaration_id = new.id);
begin
  if p and (new.montant <> old.montant or new.agence_id <> old.agence_id) then raise exception 'Cette déclaration est payée. Supprimez d''abord le paiement dans Finances.'; end if;
  if p then new.statut := 'Payée'; elsif new.statut = 'Payée' then new.statut := 'Déclarée'; end if;
  if new.statut <> 'À préparer' and new.depot is null then new.depot := current_date; end if;
  return new;
end $$;
create trigger verifie before insert or update on public.declarations for each row execute function prive.verifie_declaration();

create function prive.verifie_demande() returns trigger language plpgsql security definer set search_path = '' as $$
begin
  if auth.uid() is null or pg_trigger_depth() > 1 then return new; end if;
  if tg_op = 'INSERT' then new.statut := 'En attente'; new.reponse := null; new.decide_par := null; new.decide_le := null; return new; end if;
  if not prive.est_responsable() then raise exception 'Seule la direction peut répondre à cette demande.'; end if;
  if old.statut = 'Payée' or new.statut = 'Payée' then raise exception 'Une demande payée ne change plus.'; end if;
  new := jsonb_populate_record(old, jsonb_build_object('statut', new.statut, 'reponse', new.reponse));
  if new.statut = 'Refusée' and coalesce(trim(new.reponse), '') = '' then raise exception 'Expliquez le refus en quelques mots.'; end if;
  new.decide_par := (select nom from public.membres where user_id = auth.uid()); new.decide_le := current_date;
  return new;
end $$;
create trigger verifie before insert or update on public.demandes_depense for each row execute function prive.verifie_demande();

create function prive.verifie_ecriture() returns trigger language plpgsql set search_path = '' as $$
declare d numeric; c numeric;
begin
  if jsonb_typeof(new.lignes) <> 'array' or jsonb_array_length(new.lignes) not between 2 and 40 then raise exception 'Une écriture a au moins deux lignes.'; end if;
  if exists (select 1 from jsonb_array_elements(new.lignes) x where coalesce(x ->> 'compte', '') !~ '^[1-9][0-9]{1,7}$' or coalesce((x ->> 'debit')::numeric, 0) < 0 or coalesce((x ->> 'credit')::numeric, 0) < 0) then raise exception 'Vérifiez les numéros de compte et les montants.'; end if;
  select sum(coalesce((x ->> 'debit')::numeric, 0)), sum(coalesce((x ->> 'credit')::numeric, 0)) into d, c from jsonb_array_elements(new.lignes) x;
  if d <> c or d = 0 then raise exception 'Le total des débits doit être égal au total des crédits.'; end if;
  return new;
end $$;
create trigger verifie before insert or update on public.ecritures for each row execute function prive.verifie_ecriture();

-- Charges de copropriété : réparties selon les tantièmes, l'arrondi va au plus gros lot
create function prive.repartit_charge() returns trigger language plpgsql security definer set search_path = '' as $$
declare t bigint;
begin
  select sum(tantiemes) into t from public.lots_copro where copro_id = new.copro_id;
  if t is null then raise exception 'Ajoutez d''abord les lots de cette copropriété.'; end if;
  insert into public.appels_copro (charge_id, copro_id, lot_id, client_id, montant)
  select new.id, new.copro_id, l.id, l.client_id, floor(new.montant::numeric * l.tantiemes / t) + case when row_number() over (order by l.tantiemes desc, l.id) = 1 then new.montant - sum(floor(new.montant::numeric * l.tantiemes / t)) over () else 0 end
  from public.lots_copro l where l.copro_id = new.copro_id;
  return null;
end $$;
create trigger repartit after insert on public.charges_copro for each row execute function prive.repartit_charge();

-- Stock : la quantité vient des entrées et des sorties
create function prive.quantite_stock() returns trigger language plpgsql security definer set search_path = '' as $$
declare m public.stock_mouvements := case when tg_op = 'DELETE' then old else new end; q numeric := case m.sens when 'Entrée' then m.quantite else -m.quantite end; r numeric;
begin
  if tg_op = 'DELETE' then q := -q; end if;
  select quantite + q into r from public.articles where id = m.article_id for update;
  if r < 0 then raise exception 'Il n''en reste pas assez en stock.'; end if;
  update public.articles set quantite = r where id = m.article_id; return null;
end $$;
create trigger quantite after insert or delete on public.stock_mouvements for each row execute function prive.quantite_stock();
create function prive.protege_stock() returns trigger language plpgsql set search_path = '' as $$
begin if pg_trigger_depth() = 1 then new.quantite := case when tg_op = 'INSERT' then 0 else old.quantite end; end if; return new; end $$;
create trigger b_quantite before insert or update on public.articles for each row execute function prive.protege_stock();

-- Contrôle de chaque opération de caisse : journée clôturée, origine, plafond et accord de la direction
create function prive.controle_mouvement() returns trigger language plpgsql security definer set search_path = '' as $$
declare m public.mouvements := case when tg_op = 'DELETE' then old else new end; libre boolean := auth.uid() is null or prive.est_responsable(); neuf boolean := tg_op <> 'UPDATE';
  ac public.achats; de public.declarations; ap public.appels_copro; dd public.demandes_depense; seuil bigint; vu bigint; src text; du bigint; f date;
begin
  if tg_op = 'UPDATE' then
    neuf := (new.date, new.montant, new.mode, new.agence_id) is distinct from (old.date, old.montant, old.mode, old.agence_id);
    new.achat_id := old.achat_id; new.declaration_id := old.declaration_id; new.cloture_id := old.cloture_id; new.appel_id := old.appel_id; new.transfert := old.transfert; new.demande_id := old.demande_id;
    if old.transfert is not null and (neuf or new.categorie <> old.categorie) then raise exception 'Un transfert ne se modifie pas. Supprimez-le puis refaites-le.'; end if;
    if old.cloture_id is not null and (neuf or new.categorie <> old.categorie) then raise exception 'Cette ligne vient d''une clôture de caisse.'; end if;
    if (old.achat_id is not null or old.declaration_id is not null or old.appel_id is not null) then new.categorie := old.categorie; new.agence_id := old.agence_id; new.copro_id := old.copro_id; end if;
  end if;
  if tg_op = 'DELETE' and old.cloture_id is not null and pg_trigger_depth() = 1 then raise exception 'Cette ligne vient d''une clôture de caisse. Supprimez la clôture.'; end if;
  if neuf and not libre and not (m.cloture_id is not null and pg_trigger_depth() > 1) then
    select max(date) into f from public.clotures where agence_id = m.agence_id;
    if f >= m.date or (tg_op = 'UPDATE' and f >= old.date) then raise exception 'La caisse de cette agence est clôturée au %. Choisissez une date plus récente, ou demandez à la direction.', to_char(f, 'DD/MM/YYYY'); end if;
  end if;
  if tg_op = 'DELETE' then return old; end if;

  if (new.categorie = 'Transfert interne') <> (new.transfert is not null) or (tg_op = 'INSERT' and new.transfert is not null and coalesce(current_setting('prive.transfert', true), '') <> 'oui') then raise exception 'Un transfert se fait depuis la page Clôture de caisse.'; end if;
  if tg_op = 'INSERT' and ((new.categorie = 'Écart de caisse') <> (new.cloture_id is not null) or (new.cloture_id is not null and pg_trigger_depth() = 1)) then raise exception 'Un écart de caisse vient d''une clôture.'; end if;
  if tg_op = 'UPDATE' and new.categorie is distinct from old.categorie and new.categorie in ('Fournisseur','Charges de copropriété','Écart de caisse') then raise exception 'Ce motif ne se choisit pas ici.'; end if;
  if (new.categorie = 'Fournisseur') <> (new.achat_id is not null) then raise exception 'Un fournisseur se paie depuis la page Achats.'; end if;
  if (new.categorie = 'Charges de copropriété') <> (new.appel_id is not null) then raise exception 'Une charge se règle depuis la page Copropriété.'; end if;
  if new.categorie = 'Dépense de copropriété' then
    if new.copro_id is null or new.sens <> 'Décaissement' or not exists (select 1 from public.coproprietes where id = new.copro_id and agence_id = new.agence_id) then raise exception 'Choisissez une copropriété de cette agence.'; end if;
  elsif new.appel_id is null then new.copro_id := null; end if;

  if new.achat_id is not null then
    select * into ac from public.achats where id = new.achat_id for update;
    if new.sens <> 'Décaissement' or ac.etape not in ('Bon de commande','Facture') then raise exception 'Seul un bon de commande ou une facture se paie.'; end if;
    if ac.agence_id <> new.agence_id then raise exception 'Cet achat dépend d''une autre agence.'; end if;
    select ac.total - coalesce(sum(montant), 0) into du from public.mouvements where achat_id = ac.id and id <> new.id;
    if new.montant > du then raise exception 'Ce paiement dépasse le reste à payer (% FCFA).', du; end if;
    new.bien_id := ac.bien_id; select nom into new.beneficiaire from public.fournisseurs where id = ac.fournisseur_id;
  end if;
  if new.declaration_id is not null then
    select * into de from public.declarations where id = new.declaration_id for update;
    if new.sens <> 'Décaissement' or new.categorie <> 'Taxes' or de.agence_id <> new.agence_id or de.montant <> new.montant then raise exception 'Le paiement doit être égal au montant déclaré.'; end if;
  end if;
  if new.appel_id is not null then
    select * into ap from public.appels_copro where id = new.appel_id for update;
    if new.sens <> 'Encaissement' or not exists (select 1 from public.coproprietes where id = ap.copro_id and agence_id = new.agence_id) then raise exception 'Cette charge dépend d''une autre agence.'; end if;
    select ap.montant - coalesce(sum(montant), 0) into du from public.mouvements where appel_id = ap.id and id <> new.id;
    if new.montant > du then raise exception 'Ce paiement dépasse le reste à payer (% FCFA).', du; end if;
    new.client_id := ap.client_id; new.copro_id := ap.copro_id;
  end if;

  -- Au-dessus du montant fixé dans Paramètres, la direction donne d'abord son accord
  if new.sens = 'Décaissement' and new.transfert is null and (tg_op = 'INSERT' or new.montant > old.montant or new.categorie <> old.categorie) and not libre then
    select seuil_depense into seuil from public.reglages where id = 'agence';
    vu := greatest(new.montant, coalesce(ac.total, 0));
    if new.categorie = 'Salaire' then
      select coalesce((select k.salaire from public.carrieres k where k.employe_id = c.employe_id and k.salaire > 0 and k.date >= c.debut and to_char(k.date, 'YYYY-MM') <= new.mois order by k.date desc limit 1), c.salaire)
        + coalesce((select sum(p.montant) from public.primes p where p.employe_id = c.employe_id and not p.retenue and p.debut <= new.mois and (p.fin is null or p.fin >= new.mois)), 0) into du
      from public.contrats c where c.employe_id = new.employe_id and to_char(c.debut, 'YYYY-MM') <= new.mois and (coalesce(c.rupture, c.fin) is null or to_char(coalesce(c.rupture, c.fin), 'YYYY-MM') >= new.mois) order by c.debut desc limit 1;
      if new.montant <= du then vu := 0; end if;
    end if;
    if (coalesce(seuil, 0) > 0 and vu > seuil) or new.demande_id is not null then
      src := case when new.travaux_id is not null then 'travaux:' || new.travaux_id when new.vente_id is not null then 'vente:' || new.vente_id when new.achat_id is not null then 'achat:' || new.achat_id
        when new.declaration_id is not null then 'declaration:' || new.declaration_id when new.cloture_id is not null then 'cloture:' || new.agence_id || ':' || new.date
        when new.avance_id is not null then 'avance:' || new.employe_id || ':' || new.mois when new.categorie = 'Salaire' then 'salaire:' || new.employe_id || ':' || new.mois end;
      if src is not null then select * into dd from public.demandes_depense where source = src and statut = 'Accordée' for update;
      else select * into dd from public.demandes_depense where id = new.demande_id and source is null for update; end if;
      if dd.id is null or not (dd.statut = 'Accordée' or (tg_op = 'UPDATE' and dd.id = old.demande_id)) or dd.agence_id <> new.agence_id or dd.montant < vu or dd.categorie <> new.categorie then
        raise exception using errcode = 'NB001', message = format('Au-dessus de %s FCFA, une dépense demande l''accord de la direction.', replace(to_char(coalesce(seuil, 0), 'FM999,999,999,999'), ',', ' ')),
          detail = jsonb_build_object('source', src, 'montant', vu, 'categorie', new.categorie, 'objet', left(new.libelle, 300), 'mode', new.mode, 'beneficiaire', new.beneficiaire, 'agence_id', new.agence_id, 'bien_id', new.bien_id, 'client_id', new.client_id, 'copro_id', new.copro_id)::text;
      end if;
      new.demande_id := dd.id;
    end if;
  end if;
  return new;
end $$;
create trigger z_controle before insert or update or delete on public.mouvements for each row execute function prive.controle_mouvement();
create function prive.suite_mouvement() returns trigger language plpgsql security definer set search_path = '' as $$
declare m public.mouvements := case when tg_op = 'DELETE' then old else new end;
begin
  if m.achat_id is not null then update public.achats set paye = (select coalesce(sum(montant), 0) from public.mouvements where achat_id = m.achat_id) where id = m.achat_id; end if;
  if m.appel_id is not null then update public.appels_copro set paye = (select coalesce(sum(montant), 0) from public.mouvements where appel_id = m.appel_id) where id = m.appel_id; end if;
  if m.declaration_id is not null then update public.declarations set statut = case when tg_op = 'DELETE' then 'Déclarée' else 'Payée' end where id = m.declaration_id; end if;
  if m.demande_id is not null then update public.demandes_depense set statut = case when tg_op = 'DELETE' or (m.achat_id is not null and exists (select 1 from public.achats where id = m.achat_id and paye < total)) then 'Accordée' else 'Payée' end where id = m.demande_id; end if;
  if tg_op = 'DELETE' and old.transfert is not null then delete from public.mouvements where transfert = old.transfert; end if;
  return null;
end $$;
create trigger z_suite after insert or update or delete on public.mouvements for each row execute function prive.suite_mouvement();

-- Passer de l'argent d'un compte à l'autre : les deux lignes, ou aucune
create function public.transferer_fonds(p_agence text, p_de text, p_vers text, p_montant bigint, p_date date, p_reference text) returns void language plpgsql security invoker set search_path = '' as $$
declare t text := gen_random_uuid()::text; s bigint;
begin
  if p_de = p_vers then raise exception 'Choisissez deux comptes différents.'; end if;
  if coalesce(p_montant, 0) <= 0 then raise exception 'Indiquez un montant.'; end if;
  if not prive.droit('finances','c') then raise exception 'Vous n''avez pas le droit de faire un transfert.'; end if;
  select coalesce(sum(case sens when 'Encaissement' then montant else -montant end), 0) into s from public.mouvements where agence_id = p_agence and (mode = p_de or (p_de = 'Virement bancaire' and mode = 'Chèque'));
  if s < p_montant then raise exception 'Il n''y a pas assez sur ce compte (% FCFA).', s; end if;
  perform set_config('prive.transfert', 'oui', true);
  insert into public.mouvements (sens, agence_id, date, montant, mode, categorie, libelle, reference, transfert) values
    ('Décaissement', p_agence, p_date, p_montant, p_de, 'Transfert interne', 'Transfert vers ' || case p_vers when 'Virement bancaire' then 'la banque' else p_vers end, p_reference, t),
    ('Encaissement', p_agence, p_date, p_montant, p_vers, 'Transfert interne', 'Transfert depuis ' || case p_de when 'Virement bancaire' then 'la banque' else p_de end, p_reference, t);
  perform set_config('prive.transfert', '', true);
end $$;

/* ---------- 4. Accès ---------- */
do $$ declare t text; m text; p text; act text; mon text := 'agence_id = (select prive.mon_agence())'; dir text := '(select prive.est_responsable()) or '; begin
  foreach t in array array['relances_loyer','clotures','fournisseurs','achats','etats_lieux','budgets','declarations','demandes_depense','ecritures','demandes_visite','coproprietes','lots_copro','charges_copro','appels_copro','articles','stock_mouvements','cles','cles_sorties','sauvegardes'] loop
    execute format('alter table public.%I enable row level security', t);
    execute format('revoke all on public.%I from anon, authenticated', t);
    execute format('grant select, insert, update, delete on public.%I to authenticated', t);
    execute format('grant all on public.%I to service_role', t);
    execute format('alter publication supabase_realtime add table public.%I', t);
  end loop;
  for t, m, p in values
    ('clotures','finances', dir || mon), ('fournisseurs','achats','true'), ('achats','achats', dir || mon),
    ('etats_lieux','locations','bien_id in (select prive.mes_biens())'),
    ('budgets','compta', dir || mon), ('declarations','compta', dir || mon), ('ecritures','compta', dir || mon),
    ('coproprietes','copro', dir || mon), ('lots_copro','copro','copro_id in (select id from public.coproprietes)'),
    ('charges_copro','copro','copro_id in (select id from public.coproprietes)'), ('appels_copro','copro','copro_id in (select id from public.coproprietes)'),
    ('articles','stock', dir || mon), ('stock_mouvements','stock','article_id in (select id from public.articles)'),
    ('cles','stock', dir || mon), ('cles_sorties','stock','cle_id in (select id from public.cles)')
  loop
    execute format('create policy "lire" on public.%I for select to authenticated using ((select prive.droit(%L,''l'')) and (%s))', t, m, p);
    if t <> 'appels_copro' then
      execute format('create policy "créer" on public.%I for insert to authenticated with check ((select prive.droit(%L,''c'')) and (%s))', t, m, p);
      execute format('create policy "modifier" on public.%I for update to authenticated using ((select prive.droit(%L,''m'')) and (%s)) with check (%s)', t, m, p, p);
      if t <> 'clotures' then execute format('create policy "supprimer" on public.%I for delete to authenticated using ((select prive.droit(%L,''s'')) and (%s))', t, m, p); end if;
    end if;
  end loop;
end $$;
revoke update on public.clotures, public.charges_copro, public.appels_copro, public.stock_mouvements, public.relances_loyer, public.sauvegardes from authenticated;
revoke insert, delete on public.appels_copro from authenticated; revoke insert on public.demandes_visite from authenticated;
drop policy "modifier" on public.clotures; drop policy "modifier" on public.charges_copro; drop policy "modifier" on public.stock_mouvements;
create policy "supprimer" on public.clotures for delete to authenticated using ((select prive.est_responsable()));
-- Le magasinier note qui a rendu une clé sans avoir le droit de tout modifier : le droit de créer suffit
drop policy "modifier" on public.cles_sorties;
create policy "modifier" on public.cles_sorties for update to authenticated using (((select prive.droit('stock','m')) or (select prive.droit('stock','c'))) and cle_id in (select id from public.cles)) with check (cle_id in (select id from public.cles));
create policy "lire" on public.relances_loyer for select to authenticated using (((select prive.droit('factures','l')) or (select prive.droit('locations','l'))) and bien_id in (select prive.mes_biens()));
create policy "créer" on public.relances_loyer for insert to authenticated with check (((select prive.droit('locations','m')) or (select prive.droit('factures','c'))) and bien_id in (select prive.mes_biens()));
create policy "supprimer" on public.relances_loyer for delete to authenticated using ((select prive.est_responsable()) or cree_par = (select auth.uid()));
create policy "lire" on public.demandes_depense for select to authenticated using ((select prive.est_responsable()) or ((select prive.est_membre()) and agence_id = (select prive.mon_agence()) and (cree_par = (select auth.uid()) or (select prive.droit('finances','l')))));
create policy "créer" on public.demandes_depense for insert to authenticated with check ((select prive.est_responsable()) or ((select prive.est_membre()) and agence_id = (select prive.mon_agence())));
create policy "modifier" on public.demandes_depense for update to authenticated using ((select prive.est_responsable())) with check ((select prive.est_responsable()));
create policy "supprimer" on public.demandes_depense for delete to authenticated using (statut <> 'Payée' and ((select prive.est_responsable()) or (cree_par = (select auth.uid()) and statut = 'En attente')));
create policy "lire" on public.demandes_visite for select to authenticated using ((select prive.droit('visites','l')) and ((select prive.est_responsable()) or bien_id in (select prive.mes_biens())));
create policy "modifier" on public.demandes_visite for update to authenticated using ((select prive.droit('visites','m')) and ((select prive.est_responsable()) or bien_id in (select prive.mes_biens()))) with check ((select prive.est_responsable()) or bien_id in (select prive.mes_biens()));
create policy "supprimer" on public.demandes_visite for delete to authenticated using ((select prive.est_responsable()));
create policy "lire" on public.sauvegardes for select to authenticated using ((select prive.est_responsable()));
create policy "créer" on public.sauvegardes for insert to authenticated with check ((select prive.est_responsable()));
revoke delete on public.sauvegardes from authenticated;

-- Photos d'état des lieux, factures de fournisseurs et déclarations : privées, elles suivent les droits de leur fiche
drop policy "documents : lecture selon les droits" on storage.objects;
drop policy "documents : suppression selon les droits" on storage.objects;
create policy "documents : lecture selon les droits" on storage.objects for select to authenticated using (bucket_id = 'documents'
  and (owner_id = (select auth.uid())::text or name in (select fichier from public.documents) or name in (select fichier from public.pieces) or name in (select fichier from public.candidats where fichier is not null)
    or name in (select unnest(fichiers) from public.etats_lieux) or name in (select fichier from public.achats where fichier is not null) or name in (select fichier from public.declarations where fichier is not null)));
create policy "documents : suppression selon les droits" on storage.objects for delete to authenticated using (bucket_id = 'documents'
  and (owner_id = (select auth.uid())::text or ((select prive.droit('biens','m')) and name in (select fichier from public.documents)) or ((select prive.droit('paie','s')) and name in (select fichier from public.pieces))
    or ((select prive.droit('rh','m')) and name in (select fichier from public.candidats where fichier is not null))
    or ((select prive.droit('achats','s')) and name in (select fichier from public.achats where fichier is not null)) or ((select prive.droit('compta','s')) and name in (select fichier from public.declarations where fichier is not null))));

/* ---------- 5. Ce que le public voit : rien d'autre que les biens mis en ligne ---------- */
create function prive.en_vitrine() returns setof public.biens language sql stable security definer set search_path = '' as $$
select b.* from public.biens b where b.en_ligne and not b.demo and b.statut = 'Disponible'
  and (b.type in ('Immeuble','Parcelle') or not exists (select 1 from public.locations l where l.bien_id = b.id and l.debut <= current_date and (l.fin is null or l.fin > current_date))) $$;
create function public.annonces_publiques() returns jsonb language sql stable security definer set search_path = '' as $$
select coalesce(jsonb_agg(jsonb_build_object('id', b.id, 'titre', b.titre, 'type', b.type, 'operation', b.operation, 'prix', b.prix, 'quartier', b.quartier, 'arrondissement', b.arrondissement, 'ville', b.ville,
  'surface', b.surface, 'pieces', b.pieces, 'chambres', b.chambres, 'etat', b.etat, 'description', b.description, 'photo', b.photo, 'agence', a.nom, 'tel', a.tels -> 0) order by b.cree desc), '[]')
from prive.en_vitrine() b join public.agences a on a.id = b.agence_id $$;
create function public.demander_visite(p_bien text, p_nom text, p_tel text, p_souhait date, p_moment text, p_texte text) returns void language plpgsql security definer set search_path = '' as $$
declare a text; t text := regexp_replace(coalesce(p_tel, ''), '\D', '', 'g');
begin
  if length(trim(coalesce(p_nom, ''))) not between 2 and 120 then raise exception 'Indiquez votre nom.'; end if;
  if length(t) not between 8 and 15 then raise exception 'Vérifiez votre numéro de téléphone.'; end if;
  if p_souhait is not null and p_souhait not between current_date and current_date + 90 then raise exception 'Choisissez une date dans les trois prochains mois.'; end if;
  if length(coalesce(p_texte, '')) > 1000 then raise exception 'Votre message est trop long.'; end if;
  select agence_id into a from prive.en_vitrine() where id = p_bien;
  if a is null then raise exception 'Ce bien n''est plus disponible.'; end if;
  perform pg_advisory_xact_lock(7302);
  if exists (select 1 from public.demandes_visite where bien_id = p_bien and right(regexp_replace(tel, '\D', '', 'g'), 8) = right(t, 8) and cree > now() - interval '1 day') then raise exception 'Votre demande est déjà enregistrée. L''agence vous rappelle.'; end if;
  if (select count(*) from public.demandes_visite where right(regexp_replace(tel, '\D', '', 'g'), 8) = right(t, 8) and cree > now() - interval '1 day') >= 5
    or (select count(*) from public.demandes_visite where cree > now() - interval '1 hour') >= 60 then raise exception 'Trop de demandes pour le moment. Appelez directement l''agence.'; end if;
  insert into public.demandes_visite (bien_id, agence_id, nom, tel, souhait, moment, texte)
  values (p_bien, a, trim(p_nom), left(trim(p_tel), 30), p_souhait, case when p_moment in ('Matin','Après-midi') then p_moment end, nullif(trim(p_texte), ''));
end $$;

do $$ declare f record; begin
  for f in select p.oid::regprocedure s from pg_catalog.pg_proc p join pg_catalog.pg_namespace n on n.oid = p.pronamespace
    where n.nspname = 'prive' and p.proname in ('tampon_erp','verifie_achat','verifie_cloture','regularise_cloture','verifie_etat','verifie_declaration','verifie_demande','verifie_ecriture','repartit_charge','quantite_stock','protege_stock','controle_mouvement','suite_mouvement','en_vitrine')
  loop execute format('revoke all on function %s from public', f.s); end loop;
end $$;
revoke all on function public.transferer_fonds(text, text, text, bigint, date, text) from public, anon;
grant execute on function public.transferer_fonds(text, text, text, bigint, date, text) to authenticated;
revoke all on function public.annonces_publiques(), public.demander_visite(text, text, text, date, text, text) from public;
grant execute on function public.annonces_publiques(), public.demander_visite(text, text, text, date, text, text) to anon, authenticated;

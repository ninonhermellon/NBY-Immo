-- NBY Immo : schéma initial. Toutes les données sont réservées aux membres de l'agence.
create schema if not exists prive;
revoke all on schema prive from public;
grant usage on schema prive to authenticated, service_role;

create table public.membres (
  user_id uuid primary key references auth.users(id) on delete cascade,
  nom text not null,
  email text not null,
  role text not null default 'agent' check (role in ('responsable','agent')),
  cree timestamptz not null default now()
);

-- Code à usage unique pour créer le premier compte (lu seulement par la fonction « equipe »)
create table public.activation (
  empreinte text primary key,
  cree timestamptz not null default now()
);

create function prive.est_membre() returns boolean language sql stable security definer set search_path = '' as
$$ select exists (select 1 from public.membres where user_id = (select auth.uid())) $$;
create function prive.est_responsable() returns boolean language sql stable security definer set search_path = '' as
$$ select exists (select 1 from public.membres where user_id = (select auth.uid()) and role = 'responsable') $$;
revoke all on function prive.est_membre(), prive.est_responsable() from public;
grant execute on function prive.est_membre(), prive.est_responsable() to authenticated;

create table public.biens (
  id text primary key default gen_random_uuid()::text,
  titre text not null,
  type text not null check (type in ('Villa','Appartement','Terrain','Commercial')),
  operation text not null check (operation in ('Vente','Location')),
  prix bigint not null default 0 check (prix >= 0),
  statut text not null default 'Disponible' check (statut in ('Disponible','Réservé','Vendu','Loué')),
  quartier text, ville text, surface numeric, chambres numeric,
  proprietaire text, mandat text, description text, photo text,
  demo boolean not null default false,
  cree timestamp not null default now()
);
create table public.clients (
  id text primary key default gen_random_uuid()::text,
  nom text not null, tel text, email text,
  etape text not null default 'Contact' check (etape in ('Contact','Visite','Offre','Signé','Perdu')),
  budget bigint, agent text, recherche text, notes text,
  bien_id text references public.biens(id) on delete set null,
  demo boolean not null default false,
  cree timestamp not null default now()
);
create table public.visites (
  id text primary key default gen_random_uuid()::text,
  nature text not null default 'Visite',
  statut text not null default 'À confirmer' check (statut in ('À confirmer','Confirmée','Effectuée','Annulée')),
  date date not null,
  heure text not null check (heure ~ '^[0-2][0-9]:[0-5][0-9]$'),
  bien_id text references public.biens(id) on delete set null,
  client_id text references public.clients(id) on delete set null,
  agent text, notes text,
  demo boolean not null default false,
  cree timestamp not null default now()
);
create table public.ventes (
  id text primary key default gen_random_uuid()::text,
  libelle text not null, quartier text,
  operation text not null default 'Vente' check (operation in ('Vente','Location')),
  date date not null,
  montant bigint not null check (montant >= 0),
  commission bigint not null check (commission >= 0),
  bien_id text references public.biens(id) on delete set null,
  client_id text references public.clients(id) on delete set null,
  agent text,
  demo boolean not null default false,
  cree timestamp not null default now()
);
create table public.messages (
  id text primary key default gen_random_uuid()::text,
  client_id text references public.clients(id) on delete set null,
  canal text not null, sens text not null check (sens in ('Reçu','Envoyé')),
  texte text not null, date timestamp not null default now(),
  traite boolean not null default false,
  demo boolean not null default false,
  cree timestamp not null default now()
);
create table public.reglages (
  id text primary key default 'agence' check (id = 'agence'),
  nom text not null default 'NBY Immo', responsable text, email text, tel text,
  ville text default 'Brazzaville', taux numeric not null default 5, objectif bigint, agents text
);
insert into public.reglages (id) values ('agence');

create index on public.clients (bien_id);
create index on public.visites (bien_id);
create index on public.visites (client_id);
create index on public.ventes (bien_id);
create index on public.ventes (client_id);
create index on public.messages (client_id);

-- Droits : rien pour les visiteurs, lecture et écriture pour les membres
alter table public.membres enable row level security;
alter table public.activation enable row level security;
alter table public.reglages enable row level security;
revoke all on all tables in schema public from anon, authenticated;
grant all on all tables in schema public to service_role;
grant select on public.membres to authenticated;
grant select, update on public.reglages to authenticated;

create policy "membres : lecture par l'équipe" on public.membres for select to authenticated using ((select prive.est_membre()));
create policy "reglages : lecture par l'équipe" on public.reglages for select to authenticated using ((select prive.est_membre()));
create policy "reglages : modification par le responsable" on public.reglages for update to authenticated
  using ((select prive.est_responsable())) with check ((select prive.est_responsable()));

do $$ declare t text; begin
  foreach t in array array['biens','clients','visites','ventes','messages'] loop
    execute format('alter table public.%I enable row level security', t);
    execute format('grant select, insert, update, delete on public.%I to authenticated', t);
    execute format('create policy "équipe" on public.%I for all to authenticated using ((select prive.est_membre())) with check ((select prive.est_membre()))', t);
    execute format('alter publication supabase_realtime add table public.%I', t);
  end loop;
end $$;
alter publication supabase_realtime add table public.reglages;

-- Photos : visibles par lien, envoi réservé aux membres
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('photos', 'photos', true, 5242880, array['image/jpeg']);
create policy "photos : lecture par l'équipe" on storage.objects for select to authenticated using (bucket_id = 'photos' and (select prive.est_membre()));
create policy "photos : envoi par l'équipe" on storage.objects for insert to authenticated with check (bucket_id = 'photos' and (select prive.est_membre()));
create policy "photos : suppression par l'équipe" on storage.objects for delete to authenticated using (bucket_id = 'photos' and (select prive.est_membre()));

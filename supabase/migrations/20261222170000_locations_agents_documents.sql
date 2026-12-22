-- Propriétaires, locataires, locations, agents affectés, documents et adresses détaillées.

-- 1. Rôle de gestionnaire d'agence
alter table public.membres drop constraint membres_role_check;
alter table public.membres add constraint membres_role_check check (role in ('responsable','gestionnaire','agent'));
create function prive.est_gestion() returns boolean language sql stable security definer set search_path = '' as
$$ select exists (select 1 from public.membres where user_id = (select auth.uid()) and role in ('responsable','gestionnaire')) $$;
revoke all on function prive.est_gestion() from public;
grant execute on function prive.est_gestion() to authenticated;

-- 2. Clients : une même personne peut être propriétaire, locataire et prospect
alter table public.clients
  add column prospect boolean not null default false,
  add column proprietaire boolean not null default false,
  add column locataire boolean not null default false,
  add column adresse text;
update public.clients set prospect = true;

-- 3. Biens : propriétaire obligatoire, dimensions, état, adresse
alter table public.biens
  add column proprietaire_id text references public.clients(id) on delete restrict,
  add column etat text check (etat in ('Neuf','Bon état','À rafraîchir','À rénover','En construction')),
  add column longueur numeric check (longueur > 0),
  add column largeur numeric check (largeur > 0),
  add column pieces integer check (pieces >= 0),
  add column logements integer check (logements > 0),
  add column numero text, add column rue text, add column reference text, add column arrondissement text;

insert into public.clients (nom, proprietaire, demo)
select coalesce(nullif(trim(proprietaire), ''), 'Propriétaire à préciser'), true, bool_and(demo)
from public.biens group by 1;
update public.biens b set proprietaire_id = (
  select c.id from public.clients c where c.proprietaire
    and c.nom = coalesce(nullif(trim(b.proprietaire), ''), 'Propriétaire à préciser') limit 1);
alter table public.biens alter column proprietaire_id set not null;
alter table public.biens drop column proprietaire;

alter table public.biens drop constraint biens_type_check;
update public.biens set type = case type when 'Terrain' then 'Parcelle' when 'Commercial' then 'Boutique' else type end;
alter table public.biens add constraint biens_type_check
  check (type in ('Maison','Villa','Appartement','Immeuble','Parcelle','Bureau','Boutique'));
create index on public.biens (proprietaire_id);

-- 4. Locations : un locataire peut louer plusieurs biens ; « fin » est le jour de sortie
create table public.locations (
  id text primary key default gen_random_uuid()::text,
  bien_id text not null references public.biens(id) on delete restrict,
  client_id text not null references public.clients(id) on delete restrict,
  lot text,
  loyer bigint not null check (loyer >= 0),
  caution bigint check (caution >= 0),
  debut date not null,
  fin date check (fin >= debut),
  agent text, notes text,
  demo boolean not null default false,
  cree timestamp not null default now()
);
create index on public.locations (bien_id);
create index on public.locations (client_id);

-- Immeuble et parcelle : un locataire par logement. Autres biens : un seul locataire à la fois.
create function prive.verifie_location() returns trigger language plpgsql set search_path = '' as $$
declare t text;
begin
  select type into t from public.biens where id = new.bien_id for update;
  new.lot := nullif(trim(new.lot), '');
  if t in ('Immeuble','Parcelle') then
    if new.lot is null then raise exception 'Indiquez le logement occupé dans cet immeuble ou cette parcelle.'; end if;
  else new.lot := null;
  end if;
  if exists (select 1 from public.locations l where l.bien_id = new.bien_id and l.id <> new.id
      and lower(coalesce(l.lot, '')) = lower(coalesce(new.lot, ''))
      and daterange(l.debut, l.fin) && daterange(new.debut, new.fin)) then
    raise exception '%', case when new.lot is null then 'Ce bien a déjà un locataire sur cette période.'
      else 'Ce logement a déjà un locataire sur cette période.' end;
  end if;
  return new;
end $$;
create trigger verifie before insert or update on public.locations for each row execute function prive.verifie_location();

create function prive.verifie_type() returns trigger language plpgsql set search_path = '' as $$
begin
  if (new.type in ('Immeuble','Parcelle')) <> (old.type in ('Immeuble','Parcelle'))
    and exists (select 1 from public.locations where bien_id = new.id and (fin is null or fin > current_date)) then
    raise exception 'Ce bien a un locataire en cours. Terminez la location avant de changer ce type.';
  end if;
  return new;
end $$;
create trigger verifie_type before update of type on public.biens for each row execute function prive.verifie_type();

-- 5. Employés, avec ou sans compte
create table public.employes (
  id text primary key default gen_random_uuid()::text,
  nom text not null,
  fonction text not null default 'Agent immobilier',
  tel text, email text, embauche date, notes text,
  statut text not null default 'Actif' check (statut in ('Actif','Inactif')),
  user_id uuid unique references public.membres(user_id) on delete set null,
  demo boolean not null default false,
  cree timestamp not null default now()
);
create function prive.employe_du_membre() returns trigger language plpgsql security definer set search_path = '' as $$
begin
  update public.employes set user_id = new.user_id
  where id = (select id from public.employes where user_id is null and lower(email) = lower(new.email) limit 1);
  if not found then
    insert into public.employes (nom, email, user_id, fonction) values (new.nom, new.email, new.user_id,
      case new.role when 'agent' then 'Agent immobilier' when 'gestionnaire' then 'Gestionnaire d''agence' else 'Responsable d''agence' end);
  end if;
  return new;
end $$;
revoke all on function prive.employe_du_membre(), prive.verifie_location(), prive.verifie_type() from public;
create trigger employe after insert on public.membres for each row execute function prive.employe_du_membre();
insert into public.employes (nom, email, user_id, fonction)
select nom, email, user_id, case role when 'agent' then 'Agent immobilier' else 'Responsable d''agence' end from public.membres;
insert into public.employes (nom, demo)
select distinct trim(a), exists (select 1 from public.biens where demo)
from public.reglages, unnest(string_to_array(agents, ',')) a
where trim(a) <> '' and trim(a) not in (select nom from public.employes);
alter table public.reglages drop column agents;

-- 6. Agents affectés à un bien
create table public.affectations (
  id text primary key default gen_random_uuid()::text,
  bien_id text not null references public.biens(id) on delete cascade,
  employe_id text not null references public.employes(id) on delete cascade,
  demo boolean not null default false,
  cree timestamp not null default now(),
  unique (bien_id, employe_id)
);
create index on public.affectations (employe_id);

-- 7. Documents d'un bien
create table public.documents (
  id text primary key default gen_random_uuid()::text,
  bien_id text not null references public.biens(id) on delete restrict,
  nature text not null, nom text not null, fichier text not null unique, taille bigint,
  demo boolean not null default false,
  cree timestamp not null default now()
);
create index on public.documents (bien_id);

-- Droits
do $$ declare t text; begin
  foreach t in array array['locations','documents','employes','affectations'] loop
    execute format('alter table public.%I enable row level security', t);
    execute format('revoke all on public.%I from anon, authenticated', t);
    execute format('grant select, insert, update, delete on public.%I to authenticated', t);
    execute format('grant all on public.%I to service_role', t);
    execute format('alter publication supabase_realtime add table public.%I', t);
  end loop;
  foreach t in array array['locations','documents'] loop
    execute format('create policy "équipe" on public.%I for all to authenticated using ((select prive.est_membre())) with check ((select prive.est_membre()))', t);
  end loop;
  foreach t in array array['employes','affectations'] loop
    execute format('create policy "lecture par l''équipe" on public.%I for select to authenticated using ((select prive.est_membre()))', t);
    execute format('create policy "ajout par la gestion" on public.%I for insert to authenticated with check ((select prive.est_gestion()))', t);
    execute format('create policy "modification par la gestion" on public.%I for update to authenticated using ((select prive.est_gestion())) with check ((select prive.est_gestion()))', t);
    execute format('create policy "suppression par la gestion" on public.%I for delete to authenticated using ((select prive.est_gestion()))', t);
  end loop;
end $$;

-- Fichiers privés : jamais visibles par simple lien
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('documents', 'documents', false, 15728640, array['application/pdf','image/jpeg','image/png','image/webp',
  'application/msword','application/vnd.openxmlformats-officedocument.wordprocessingml.document']);
create policy "documents : lecture par l'équipe" on storage.objects for select to authenticated using (bucket_id = 'documents' and (select prive.est_membre()));
create policy "documents : envoi par l'équipe" on storage.objects for insert to authenticated with check (bucket_id = 'documents' and (select prive.est_membre()));
create policy "documents : suppression par l'équipe" on storage.objects for delete to authenticated using (bucket_id = 'documents' and (select prive.est_membre()));

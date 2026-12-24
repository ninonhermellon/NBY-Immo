-- Photos : seuls les comptes de l'agence envoient une photo de profil, et la photo d'un bien ne disparaît que par une personne qui peut modifier ce bien.

drop policy "avatars : envoi du sien" on storage.objects;
create policy "avatars : envoi du sien" on storage.objects for insert to authenticated with check (bucket_id = 'avatars' and name like (select auth.uid())::text || '/%'
  and exists (select 1 from public.membres m where m.user_id = (select prive.qui()) and m.actif));

-- Une photo encore utilisée quelque part, corbeille comprise
create function prive.photo_utilisee(n text) returns boolean language sql stable security definer set search_path = '' as $$
  select exists (select 1 from public.biens where photo = n or photos ? n) or exists (select 1 from public.visites where photos ? n)
    or exists (select 1 from public.communiques where image = n) or exists (select 1 from public.fetes where image = n)
    or exists (select 1 from public.corbeille where strpos(donnees::text, n) > 0) $$;

-- Suppression directe : son propre envoi, s'il n'a servi nulle part (par exemple après une erreur de réseau)
drop policy "photos : suppression par l'équipe" on storage.objects;
create policy "photos : suppression de son envoi non utilisé" on storage.objects for delete to authenticated
  using (bucket_id = 'photos' and (select prive.est_membre()) and owner_id = (select auth.uid())::text and not prive.photo_utilisee(name));

-- Photo retirée d'un bien : la base efface le fichier elle-même au passage suivant
create function prive.photos_menage() returns trigger language plpgsql security definer set search_path = '' as $$
begin
  insert into prive.fichiers_a_supprimer select 'photos', f from (
    select old.photo f union select jsonb_array_elements_text(case when jsonb_typeof(old.photos) = 'array' then old.photos else '[]' end)) x
    where f ~ '^[0-9a-f-]{36}\.jpg$' and not prive.photo_utilisee(f) on conflict do nothing;
  return null;
end $$;
create trigger zy_photos after update of photo, photos on public.biens for each row
  when (old.photo is distinct from new.photo or old.photos is distinct from new.photos) execute function prive.photos_menage();

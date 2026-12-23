-- Modèles de documents : un fichier Word, PDF ou image de l'agence peut servir de fond, l'application complète le texte
alter table public.modeles alter column texte drop not null,
  add column mode text not null default 'texte' check (mode in ('texte','fichier')),
  add column support jsonb check (support is null or jsonb_typeof(support) = 'object' and length(support::text) <= 6000),
  add column champs jsonb not null default '[]' check (jsonb_typeof(champs) = 'array' and jsonb_array_length(champs) <= 300 and length(champs::text) <= 60000),
  add constraint modele_rempli check (case mode when 'texte' then texte is not null else support is not null end);

insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('modeles', 'modeles', false, 15728640, array['image/jpeg','application/vnd.openxmlformats-officedocument.wordprocessingml.document']);

-- Le premier dossier du chemin est le pays : seuls la direction et le directeur de ce pays y déposent un fichier
create function prive.gere_modeles(p_pays text) returns boolean language sql stable security definer set search_path = '' as $$
  select prive.est_responsable() or (prive.est_directeur() and p_pays in (select a.pays from public.agences a where a.id in (select prive.mes_agences())))
$$;
revoke all on function prive.gere_modeles(text) from public, anon;
grant execute on function prive.gere_modeles(text) to authenticated;
create policy "modeles : lecture par l'équipe" on storage.objects for select to authenticated using (bucket_id = 'modeles' and (select prive.est_membre()));
create policy "modeles : envoi par la direction" on storage.objects for insert to authenticated with check (bucket_id = 'modeles' and prive.gere_modeles(split_part(name, '/', 1)));
-- Un fichier encore utilisé par un modèle ne peut pas être supprimé
create policy "modeles : suppression par la direction" on storage.objects for delete to authenticated
  using (bucket_id = 'modeles' and prive.gere_modeles(split_part(name, '/', 1)) and not exists (select 1 from public.modeles m where m.support -> 'fichiers' ? name));

-- Fichiers remplacés, ou modèle sorti de la corbeille pour de bon : ils sont effacés avec la prochaine tournée
create function prive.modele_menage() returns trigger language plpgsql security definer set search_path = '' as $$
declare s jsonb := case tg_table_name when 'modeles' then to_jsonb(old) -> 'support' else to_jsonb(old) -> 'donnees' -> 'support' end;
begin
  if jsonb_typeof(s -> 'fichiers') = 'array' then
    insert into prive.fichiers_a_supprimer select 'modeles', f from jsonb_array_elements_text(s -> 'fichiers') f
      where not exists (select 1 from public.modeles m where m.support -> 'fichiers' ? f) on conflict do nothing;
  end if;
  return null;
end $$;
revoke all on function prive.modele_menage() from public, anon, authenticated;
create trigger zy_menage after update of support on public.modeles for each row when (old.support is distinct from new.support) execute function prive.modele_menage();
create trigger zy_menage after delete on public.corbeille for each row when (old.objet = 'modeles') execute function prive.modele_menage();

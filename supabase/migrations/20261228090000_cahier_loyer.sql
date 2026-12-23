-- Cahier de loyer, fiche de renseignements et quittance. Tout est ajouté, rien n'est retiré.

/* ---------- 1. Ce que les fiches papier demandent et que l'application ne gardait pas ---------- */
alter table public.clients add column nationalite text check (length(nationalite) <= 80), add column profession text check (length(profession) <= 120);
alter table public.locations
  add column caution_mois numeric check (caution_mois between 0 and 60), add column avance_mois numeric check (avance_mois between 0 and 60), add column caution_le date,
  -- Une observation par mois : {"2026-12": "RAS"}
  add column observations jsonb not null default '{}' check (jsonb_typeof(observations) = 'object' and length(observations::text) <= 60000);

/* ---------- 2. Signatures d'un loyer payé : le gérant et le locataire ---------- */
alter table public.signatures drop constraint signatures_objet_check;
alter table public.signatures add constraint signatures_objet_check check (objet in ('mandats','offres','compromis','locations','revisions','mouvements'));
create policy "lire loyers" on public.signatures for select to authenticated using ((select prive.est_membre()) and objet = 'mouvements' and fiche in (select id from public.mouvements));
create policy "créer loyers" on public.signatures for insert to authenticated with check ((select prive.droit('finances','c')) and objet = 'mouvements' and role in ('agence','client')
  and fiche in (select id from public.mouvements where sens = 'Encaissement' and categorie = 'Loyer' and annule_le is null));
create trigger caduque after update or delete on public.mouvements for each row execute function prive.caduque('location_id','client_id','mois','montant','date','annule_le');
-- Les signatures d'un cahier : pour l'équipe selon ses droits, et pour le locataire du logement
create function public.signatures_loyer(p_location text) returns jsonb language plpgsql stable security definer set search_path = '' as $$
declare l public.locations; moi text := prive.mon_client();
begin
  select * into l from public.locations where id = p_location;
  if l.id is null or not coalesce(l.client_id = moi or (prive.est_membre() and prive.droit('factures','l') and (prive.est_responsable() or l.bien_id in (select prive.mes_biens()))), false) then return '[]'; end if;
  return coalesce((select jsonb_agg(jsonb_build_object('fiche', s.fiche, 'role', s.role, 'nom', s.nom, 'cree', s.cree, 'image', s.image) order by s.cree)
    from public.signatures s join public.mouvements m on m.id = s.fiche where s.objet = 'mouvements' and s.valide and m.location_id = l.id), '[]');
end $$;
revoke all on function public.signatures_loyer(text) from public, anon;
grant execute on function public.signatures_loyer(text) to authenticated;

/* ---------- 3. L'espace du locataire reçoit de quoi remplir son cahier et ses quittances ---------- */
do $$ declare f text := pg_get_functiondef('prive.espace_client()'::regprocedure); g text; begin
  g := replace(f, '''caution'', l.caution, ''debut'', l.debut,', '''caution'', l.caution, ''caution_mois'', l.caution_mois, ''avance_mois'', l.avance_mois, ''observations'', l.observations, ''bailleur'', (select p.nom from public.clients p where p.id = b.proprietaire_id), ''debut'', l.debut,');
  if g = f then raise exception 'espace_client : location'; end if; f := g;
  g := replace(f, 'jsonb_build_object(''id'', id, ''nom'', nom) from public.clients where id = moi', 'jsonb_build_object(''id'', id, ''nom'', nom, ''tel'', tel) from public.clients where id = moi');
  if g = f then raise exception 'espace_client : client'; end if; execute g;
end $$;

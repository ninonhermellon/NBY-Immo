-- Retour en arrière du script 20261226090000_cahiers.sql. À lancer seulement si l'application est revenue à la version « avant-cahiers ».
-- Aucune fiche n'est perdue. Les opérations déjà annulées restent annulées, avec leur ligne inverse.
begin;
CREATE OR REPLACE FUNCTION prive.qui()
 RETURNS uuid
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
select auth.uid() where coalesce(auth.jwt() ->> 'aal', 'aal1') = 'aal2'
  or not exists (select 1 from auth.mfa_factors f where f.user_id = auth.uid() and f.status = 'verified') $function$;
CREATE OR REPLACE FUNCTION prive.previens(p_qui uuid[], p_titre text, p_texte text, p_lien text, p_cle text DEFAULT NULL::text, p_genre text DEFAULT 'info'::text, p_moi boolean DEFAULT false)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
begin
  insert into public.notifications (user_id, genre, titre, texte, lien, cle)
  select distinct u, p_genre, left(p_titre, 120), left(p_texte, 300), p_lien, p_cle from unnest(p_qui) u
  where u is not null and (p_moi or u is distinct from auth.uid()) and exists (select 1 from public.membres where user_id = u and actif) on conflict (user_id, cle) do nothing;
exception when others then raise warning 'notification : %', sqlerrm; end $function$;
CREATE OR REPLACE FUNCTION prive.verifie_demande()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
begin
  if auth.uid() is null or pg_trigger_depth() > 1 then return new; end if;
  if tg_op = 'INSERT' then new.statut := 'En attente'; new.reponse := null; new.decide_par := null; new.decide_le := null; return new; end if;
  if not prive.est_responsable() then raise exception 'Seule la direction peut répondre à cette demande.'; end if;
  if old.statut = 'Payée' or new.statut = 'Payée' then raise exception 'Une demande payée ne change plus.'; end if;
  new := jsonb_populate_record(old, jsonb_build_object('statut', new.statut, 'reponse', new.reponse));
  if new.statut = 'Refusée' and coalesce(trim(new.reponse), '') = '' then raise exception 'Expliquez le refus en quelques mots.'; end if;
  new.decide_par := (select nom from public.membres where user_id = auth.uid()); new.decide_le := current_date;
  return new;
end $function$;
CREATE OR REPLACE FUNCTION prive.verifie_commission()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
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
end $function$;
CREATE OR REPLACE FUNCTION public.signale(p_quoi text, p_detail text DEFAULT NULL::text)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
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
end $function$;
CREATE OR REPLACE FUNCTION prive.quotidien()
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare x record; j date := current_date; m text := to_char(current_date, 'YYYY-MM'); av int; auto boolean; n int; mois text;
begin
  insert into prive.passages (jour) values (j) on conflict do nothing; if not found then return; end if;
  perform prive.fetes_du_jour(); perform prive.rappels_du_jour();
  for x in select c.* from public.communiques c where c.debut = j and c.cree < j loop perform prive.signale_communique(c) from public.communiques c where c.id = x.id; end loop;
  delete from public.communiques c where c.auto and c.fin < j - 90; delete from prive.communiques_auto where cree < now() - interval '400 days';
  select coalesce(rappel_fin, 30), coalesce(loyers_auto, '') = 'oui' into av, auto from public.reglages where id = 'agence'; av := coalesce(av, 30);
  if auto then
    mois := (array['janvier','février','mars','avril','mai','juin','juillet','août','septembre','octobre','novembre','décembre'])[extract(month from j)::int] || ' ' || extract(year from j);
    for x in select l.*, c.nom client, b.titre bien, b.agence_id ag from public.locations l join public.clients c on c.id = l.client_id join public.biens b on b.id = l.bien_id
      where not l.demo and l.debut <= j and (l.fin is null or l.fin > j) and not exists (select 1 from public.factures f where f.location_id = l.id and f.mois = m and f.statut <> 'Annulé') loop
      begin
        insert into public.factures (type, agence_id, client_id, bien_id, location_id, mois, destinataire, objet, date, echeance, lignes, statut)
        values ('Facture', x.ag, x.client_id, x.bien_id, x.id, m, x.client, 'Loyer ' || mois, j, greatest(j, (m || '-' || lpad(coalesce(x.echeance, 5)::text, 2, '0'))::date),
          jsonb_build_array(jsonb_build_object('libelle', concat_ws(', ', 'Loyer mensuel', x.bien, x.lot), 'qte', 1, 'prix', x.loyer)), 'Envoyé');
      exception when others then raise warning 'loyer automatique : %', sqlerrm; end;
    end loop;
  end if;
  for x in select l.id, l.fin, c.nom, b.titre, b.agence_id ag, l.employe_id from public.locations l join public.clients c on c.id = l.client_id join public.biens b on b.id = l.bien_id where l.fin between j and j + av loop
    perform prive.previens(prive.concernes(x.ag, 'locations', 'm') || prive.compte_employe(x.employe_id), 'Fin de bail le ' || to_char(x.fin, 'DD/MM/YYYY'), x.nom || ', ' || x.titre, 'locations', 'bail:' || x.id || ':' || x.fin); end loop;
  for x in select a.id, a.fin, a.numero, b.titre, a.agence_id ag, a.employe_id from public.mandats a join public.biens b on b.id = a.bien_id where a.resilie is null and a.fin between j and j + av loop
    perform prive.previens(prive.concernes(x.ag, 'visites', 'm') || prive.compte_employe(x.employe_id), 'Fin de mandat le ' || to_char(x.fin, 'DD/MM/YYYY'), x.numero || ', ' || x.titre, 'offres', 'mandat:' || x.id || ':' || x.fin); end loop;
  for x in select f.agence_id ag, count(*) nb from public.factures f where f.type = 'Facture' and f.statut = 'Envoyé' and f.echeance = j - 1 and f.paye < f.total group by 1 loop
    perform prive.previens(prive.concernes(x.ag, 'factures', 'm'), case when x.nb = 1 then 'Une facture en retard' else x.nb || ' factures en retard' end, 'Leur échéance est passée hier.', 'recouvrement', 'retard:' || x.ag || ':' || j); end loop;
  for x in select f.id, f.objet, f.client_id, f.total - f.paye du, f.agence_id ag from public.factures f where f.type = 'Facture' and f.statut = 'Envoyé' and f.echeance = j + 2 and f.paye < f.total loop
    perform prive.previens(prive.compte_client(x.client_id), 'Paiement à faire', x.objet || ', ' || prive.somme(x.du, x.ag) || ' avant deux jours', 'factures', 'rappel:' || x.id); end loop;
  for x in select e.user_id, count(*) nb, min(t.titre) titre from public.taches t join public.employes e on e.id = t.employe_id where t.statut <> 'Faite' and t.date <= j and e.user_id is not null group by 1 loop
    perform prive.previens(array[x.user_id], case when x.nb = 1 then 'Une tâche pour aujourd''hui' else x.nb || ' tâches pour aujourd''hui' end, x.titre, 'taches', 'taches:' || j); end loop;
  for x in select e.user_id, count(*) nb from public.relances r join public.employes e on e.id = r.employe_id where not r.fait and r.date <= j and e.user_id is not null group by 1 loop
    perform prive.previens(array[x.user_id], case when x.nb = 1 then 'Un client à relancer' else x.nb || ' clients à relancer' end, 'Prévu aujourd''hui ou avant.', 'accueil', 'relances:' || j); end loop;
  for x in select d.id, d.libelle, d.echeance, d.agence_id ag from public.declarations d where d.statut = 'À préparer' and d.echeance between j and j + 5 loop
    perform prive.previens(prive.concernes(x.ag, 'compta', 'm'), 'Déclaration à faire avant le ' || to_char(x.echeance, 'DD/MM'), x.libelle, 'declarations', 'decl:' || x.id); end loop;
  insert into prive.fichiers_a_supprimer select 'documents', donnees ->> 'fichier' from public.corbeille where cree < now() - interval '30 days' and donnees ->> 'fichier' is not null on conflict do nothing;
  delete from public.corbeille where cree < now() - interval '30 days';
  delete from public.notifications where cree < now() - interval '60 days';
  delete from prive.passages where jour < j - 60;
  perform prive.reveille();
end $function$;
CREATE OR REPLACE FUNCTION prive.audite()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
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
    case tg_op when 'INSERT' then case when current_setting('prive.restaure', true) = 'oui' then 'restauration' else 'ajout' end when 'UPDATE' then 'modification' else 'suppression' end, t, coalesce(r ->> 'id', r ->> 'user_id'),
    left(coalesce(case t when 'profils' then concat_ws(' ', r ->> 'prenom', r ->> 'nom') when 'budgets' then concat_ws(' ', r ->> 'categorie', r ->> 'annee') end, r ->> 'titre', r ->> 'libelle', case when t <> 'signatures' then r ->> 'objet' end, r ->> 'designation', r ->> 'nom', r ->> 'repere', r ->> 'numero'), 200),
    ctx, det, left(pq, 300), prive.decode(prive.entete('x-page')), ag, (select nom from public.agences where id = ag), prive.ip(), left(prive.entete('user-agent'), 300), au;
  return null;
exception when others then
  -- Le journal ne doit jamais empêcher l'agence de travailler
  raise warning 'journal d''audit : %', sqlerrm; return null;
end $function$;
CREATE OR REPLACE FUNCTION prive.espace_client()
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare moi text := prive.mon_client();
begin
  if moi is null then raise exception 'Ce compte n''a pas d''espace client.'; end if;
  return jsonb_build_object(
  'client', (select jsonb_build_object('id', id, 'nom', nom) from public.clients where id = moi),
  'agence', (select jsonb_build_object('nom', a.nom, 'adresse', a.adresse, 'ville', a.ville, 'tel', a.tel, 'email', a.email) from public.agences a join public.clients c on c.agence_id = a.id where c.id = moi),
  'biens', coalesce((select jsonb_agg(prive.carte_bien(b) || jsonb_build_object('prix', b.prix,
      'locations', coalesce((select jsonb_agg(jsonb_build_object('id', l.id, 'nom', c.nom, 'lot', l.lot, 'loyer', l.loyer, 'debut', l.debut, 'fin', l.fin, 'suivi', l.suivi, 'echeance', l.echeance) order by l.lot)
        from public.locations l join public.clients c on c.id = l.client_id where l.bien_id = b.id), '[]'),
      'revenus', coalesce((select jsonb_agg(jsonb_build_object('locationId', m.location_id, 'mois', m.mois, 'date', m.date, 'montant', m.montant) order by m.date desc)
        from public.mouvements m where m.bien_id = b.id and m.sens = 'Encaissement' and m.categorie = 'Loyer'), '[]'),
      'travaux', coalesce((select jsonb_agg(jsonb_build_object('titre', t.titre, 'description', t.description, 'prestataire', t.prestataire, 'cout', t.cout, 'charge', t.charge, 'statut', t.statut, 'debut', t.debut, 'fin', t.fin) order by t.cree desc)
        from public.travaux t where t.bien_id = b.id), '[]'),
      'plaintes', coalesce((select jsonb_agg(jsonb_build_object('id', p.id, 'objet', p.objet, 'texte', p.texte, 'urgence', p.urgence, 'statut', p.statut, 'reponse', p.reponse, 'cree', p.cree, 'nom', c.nom) order by p.cree desc)
        from public.plaintes p left join public.clients c on c.id = p.client_id where p.bien_id = b.id), '[]')) order by b.titre)
    from public.biens b where b.proprietaire_id = moi), '[]'),
  'loues', coalesce((select jsonb_agg(jsonb_build_object('id', l.id, 'lot', l.lot, 'loyer', l.loyer, 'caution', l.caution, 'debut', l.debut, 'fin', l.fin, 'suivi', l.suivi, 'echeance', l.echeance, 'bien', prive.carte_bien(b)) order by l.debut desc)
    from public.locations l join public.biens b on b.id = l.bien_id where l.client_id = moi), '[]'),
  'factures', coalesce((select jsonb_agg(jsonb_build_object('id', f.id, 'numero', f.numero, 'type', f.type, 'destinataire', f.destinataire, 'objet', f.objet, 'date', f.date, 'echeance', f.echeance, 'lignes', f.lignes,
      'remise', f.remise, 'taxe', f.taxe, 'total', f.total, 'paye', f.paye, 'statut', f.statut, 'note', f.note, 'mois', f.mois) order by f.date desc)
    from public.factures f where f.client_id = moi and f.statut <> 'Brouillon'), '[]'),
  'mouvements', coalesce((select jsonb_agg(jsonb_build_object('id', m.id, 'numero', m.numero, 'sens', m.sens, 'date', m.date, 'montant', m.montant, 'mode', m.mode, 'reference', m.reference, 'categorie', m.categorie,
      'libelle', m.libelle, 'mois', m.mois, 'locationId', m.location_id, 'factureId', m.facture_id) order by m.date desc)
    from public.mouvements m where m.client_id = moi and (m.sens = 'Encaissement' or m.categorie = 'Versement propriétaire')), '[]'),
  'plaintes', coalesce((select jsonb_agg(jsonb_build_object('id', p.id, 'objet', p.objet, 'texte', p.texte, 'urgence', p.urgence, 'statut', p.statut, 'reponse', p.reponse, 'cree', p.cree, 'bien', b.titre) order by p.cree desc)
    from public.plaintes p join public.biens b on b.id = p.bien_id where p.client_id = moi), '[]'));
end $function$;
CREATE OR REPLACE FUNCTION prive.droits_defaut(r text)
 RETURNS jsonb
 LANGUAGE sql
 IMMUTABLE
 SET search_path TO ''
AS $function$
select case r when 'standard' then '{"biens":"lm","clients":"lcm","locations":"lcm","visites":"lcms","messages":"lcms","ventes":"lc","plaintes":"lcm","travaux":"lcm","employes":"l","factures":"l","stock":"l"}' else '{}' end::jsonb $function$;
drop policy "modifier" on public.demandes_depense;
create policy "modifier" on public.demandes_depense for update to authenticated using ((select prive.est_responsable())) with check ((select prive.est_responsable()));
drop trigger aa_piece on public.mouvements; drop trigger aa_piece on public.factures; drop trigger aa_piece on public.ecritures; drop trigger aa_ajout on public.mouvements;
drop trigger a_tampon on public.mouvements; CREATE TRIGGER a_tampon BEFORE INSERT OR UPDATE ON public.mouvements FOR EACH ROW EXECUTE FUNCTION prive.tampon();
drop trigger b_prepare on public.mouvements; CREATE TRIGGER b_prepare BEFORE INSERT OR UPDATE ON public.mouvements FOR EACH ROW EXECUTE FUNCTION prive.prepare_mouvement();
drop trigger c_depense on public.mouvements; CREATE TRIGGER c_depense BEFORE INSERT OR UPDATE ON public.mouvements FOR EACH ROW EXECUTE FUNCTION prive.verifie_depense();
drop trigger solde on public.mouvements; CREATE TRIGGER solde AFTER INSERT OR DELETE OR UPDATE ON public.mouvements FOR EACH ROW EXECUTE FUNCTION prive.solde_facture();
drop trigger z_controle on public.mouvements; CREATE TRIGGER z_controle BEFORE INSERT OR DELETE OR UPDATE ON public.mouvements FOR EACH ROW EXECUTE FUNCTION prive.controle_mouvement();
drop trigger z_suite on public.mouvements; CREATE TRIGGER z_suite AFTER INSERT OR DELETE OR UPDATE ON public.mouvements FOR EACH ROW EXECUTE FUNCTION prive.suite_mouvement();
drop trigger zz_annonce on public.mouvements; CREATE TRIGGER zz_annonce AFTER INSERT OR UPDATE ON public.mouvements FOR EACH ROW EXECUTE FUNCTION prive.annonce();
drop trigger zz_audit on public.mouvements; CREATE TRIGGER zz_audit AFTER INSERT OR DELETE OR UPDATE ON public.mouvements FOR EACH ROW EXECUTE FUNCTION prive.audite();
drop trigger zz_corbeille on public.mouvements; CREATE TRIGGER zz_corbeille AFTER DELETE ON public.mouvements FOR EACH ROW EXECUTE FUNCTION prive.jette();
do $$ declare t text; begin for t in select tgrelid::regclass::text from pg_trigger where tgname = 'zz_modifie' loop
  execute format('drop trigger zz_modifie on %s', t); execute format('alter table %s drop column modifie_le, drop column modifie_par', t); end loop; end $$;
drop function public.definir_metiers(uuid, text[]), public.mon_acces(), public.annuler_mouvement(text, text), public.extourner(text, text), public.signaler_erreur(text, text, text), public.copie_base(text), public.copie_faite(text, date, text, bigint, jsonb), public.lancer_copie();
drop function prive.alertes_direction(date), prive.appareil_connu(uuid), prive.famille(text), prive.modifie(), prive.garde_piece(), prive.garde_ajout(), prive.annule(), prive.double_exigee(uuid), prive.sensible(public.membres), public.espace_utilise();
drop table public.preferences, public.erreurs, public.copies, prive.appareils;
drop policy "sauvegardes : lecture par la direction" on storage.objects;
alter table public.membres drop column metiers;
alter table public.agences drop column presentation;
alter table public.reglages drop column mfa_des;
commit;

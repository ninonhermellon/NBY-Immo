-- 1. Supabase refuse un « delete » sans condition venant d'une fonction serveur : ni les notifications sur téléphone ni la copie de nuit ne partaient
-- 2. L'alerte « nouvel appareil » existait déjà (déclencheur sur le journal) : la seconde ferait doublon
do $$ declare d text; n text; begin
  d := pg_get_functiondef('public.push_lot(text)'::regprocedure);
  n := replace(d, 'delete from prive.fichiers_a_supprimer returning', 'delete from prive.fichiers_a_supprimer where seau is not null returning');
  if n = d then raise exception 'push_lot'; end if; execute n;
  d := pg_get_functiondef('public.signale(text,text)'::regprocedure);
  n := replace(d, 'if p_quoi = ''connexion'' then perform prive.appareil_connu(u); end if;', '');
  if n = d then raise exception 'signale'; end if; execute n;
end $$;
drop function prive.appareil_connu(uuid);
drop table prive.appareils;

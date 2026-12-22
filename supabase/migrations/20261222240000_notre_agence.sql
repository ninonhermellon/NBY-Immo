-- Page « Notre agence » : autres réseaux sociaux, et la fiche de l'entreprise dans l'espace client.
alter table public.reglages
  add column whatsapp text check (whatsapp like 'https://%'), add column messenger text check (messenger like 'https://%'), add column twitter text check (twitter like 'https://%'),
  add column pinterest text check (pinterest like 'https://%'), add column tiktok text check (tiktok like 'https://%');

create or replace function public.mon_espace() returns jsonb language sql stable security definer set search_path = '' as $$
select e || jsonb_build_object(
  'agence', (e -> 'agence') || jsonb_build_object('tels', (select a.tels from public.agences a join public.clients c on c.agence_id = a.id where c.id = prive.mon_client())),
  'agences', (select jsonb_agg(jsonb_build_object('nom', nom, 'adresse', adresse, 'ville', ville, 'tels', tels, 'email', email) order by nom) from public.agences),
  'entreprise', (select jsonb_build_object('raison', raison, 'forme', forme, 'capital', capital, 'siege', siege, 'rccm', rccm, 'agrement', agrement, 'representant', representant,
    'slogan', slogan, 'creation', creation, 'presentation', presentation, 'services', services, 'chiffres', chiffres, 'juridique', juridique,
    'facebook', facebook, 'instagram', instagram, 'linkedin', linkedin, 'whatsapp', whatsapp, 'messenger', messenger, 'twitter', twitter, 'pinterest', pinterest, 'tiktok', tiktok)
    from public.reglages where id = 'agence'))
from (select prive.espace_client() e) x $$;

-- Plusieurs numéros par agence, et la fiche de l'entreprise : présentation, services, mentions légales, réseaux sociaux.

alter table public.agences add column tels jsonb not null default '[]' check (jsonb_typeof(tels) = 'array');
update public.agences set tels = jsonb_build_array(tel) where coalesce(tel, '') <> '';
-- « tel » reste le premier numéro de la liste
create function prive.premier_numero() returns trigger language plpgsql set search_path = '' as $$
begin new.tel := new.tels ->> 0; return new; end $$;
create trigger premier before insert or update on public.agences for each row execute function prive.premier_numero();
revoke all on function prive.premier_numero() from public;

alter table public.reglages
  add column slogan text, add column creation integer check (creation between 1900 and 2100), add column presentation text,
  add column services jsonb not null default '[]' check (jsonb_typeof(services) = 'array'),
  add column chiffres jsonb not null default '[]' check (jsonb_typeof(chiffres) = 'array'),
  add column raison text, add column forme text, add column capital bigint check (capital >= 0), add column siege text, add column representant text,
  add column rccm text, add column agrement text,
  add column facebook text check (facebook like 'https://%'), add column instagram text check (instagram like 'https://%'), add column linkedin text check (linkedin like 'https://%'),
  add column juridique text;

update public.reglages set
  slogan = '1er réseau d’agences immobilières au Congo',
  creation = 2006,
  presentation = 'Créé en 2006, NBY Immobilier Conseils, Société de gestion et transaction immobilière est le 1er réseau d’agences immobilières à avoir vu le jour au Congo. Aujourd’hui c’est deux agences à Brazzaville et Pointe-Noire.',
  services = '["Louer","Acheter","Faire gérer / vendre","Construire"]',
  chiffres = '["+20 années d’expérience","2 agences au Congo","+100 gestions locatives"]',
  raison = 'NBY Immobilier Conseils',
  forme = 'Société Anonyme Pluripersonnelle',
  capital = 10000000,
  siege = 'Arrondissement 3, Poto-Poto centre-ville, cité du Clairon, Appartement 3, résidence Ericka',
  representant = 'Yana LOEMBA DELHO',
  rccm = 'CG BZV-RCCM-09-B-1547',
  agrement = 'Arrêté n°2044/MCUHRF-MEFB du 28 mai 2023',
  juridique = $j$Au Congo, l’immobilier n’est pas totalement encadré par des lois fixant les prix des loyers, ou même régissant réellement la profession.
Récemment, un travail a été fait dans ce sens, pour permettre de mieux encadrer la profession, avec l’arrivée de deux lois permettant de nous repérer correctement et de pratiquer le métier en toute sérénité : les lois n° 37-2011 réglementant les professions d’agent et de courtier immobiliers et n° 37-2012 portant réglementation de la location à usage d’habitation.

La première, en son article 2, définit les appellations dans la profession :
- agent immobilier : toute personne physique ou morale qui, ayant la qualité de commerçant, accomplit d’une manière professionnelle ou habituelle des opérations immobilières ;
- courtier immobilier : toute personne physique ou morale qui, ayant la qualité de commerçant, accomplit d’une manière professionnelle ou habituelle des opérations immobilières, sert d’intermédiaire dans l’accomplissement des opérations immobilières et en fait sa profession habituelle ;
- agence immobilière : tout établissement privé où s’exercent des activités relatives aux opérations immobilières ;
- agence de courtage immobilier : tout établissement privé où s’exercent comme intermédiaires des opérations immobilières ;
- mandat : convention écrite et bilatérale établie sous forme d’acte sous seing privé et soumise à la formalité d’enregistrement, par laquelle l’agent immobilier appelé mandataire s’engage à accomplir des opérations immobilières pour le compte et au profit d’une personne déterminée appelée mandant.

L’article 3 définit plutôt la nature des opérations immobilières :
- l’achat, la vente, la location ou la sous-location des immeubles bâtis ou non bâtis, en nu ou meublés ;
- l’achat, la vente, la location ou la sous-location des fonds de commerce ;
- la souscription, l’achat, la vente d’actions ou des parts des sociétés immobilières ayant vocation à une attribution des locaux en jouissance ou en propriété ;
- l’achat et la vente des parts sociales non négociables, quand l’actif social comprend un immeuble ou un fonds de commerce ;
- la gestion immobilière.

Au-delà de ces précisions, la loi n° 37-2012 portant réglementation de la location à usage d’habitation n’apporte pas vraiment d’aide sur la fixation des prix, qui se fait toujours de façon arbitraire ou en faisant de la spéculation un élément de fixation. Il reste quand même que cette loi fixe les règles des quelques mandats existant au Congo ainsi que les modalités pour pratiquer les indexations de loyers. Les commissions et autres avantages accordés à l’agence sont donc à la discrétion de chacune des agences immobilières.

Les articles 36 et 37 par exemple traitent de la révision du loyer :
« Lorsque le contrat de location prévoit la révision du loyer, celle-ci intervient chaque année à la date convenue entre les deux parties, ou à défaut, au terme de chaque année de contrat. L’augmentation du loyer qui résulte d’une clause de révision ne peut excéder 2% du montant initial du loyer par année. »

Travailler avec une agence immobilière, c’est donc s’assurer que vos biens soient bien gérés et bien protégés par des contrats et procédures juridiques.
L’agent immobilier travaille uniquement sous un mandat signé entre lui et le client. Il existe plusieurs types de mandats qui autorisent l’agent immobilier à travailler pour le compte d’un client (propriétaire ou celui qui recherche un bien) :

Le mandat de vente : au Congo, le mandat de vente est toujours un mandat simple, le propriétaire confie la vente de son bien à plusieurs professionnels. Ce type de mandat lui permet aussi de vendre par lui-même. Cependant, le gros inconvénient est que le bien peut se retrouver en vente à différents prix selon la commission prise par les professionnels, et les agents immobiliers concurrents se marchent souvent sur les pattes, ayant parfois les mêmes prospects, sans compter parfois sur le propriétaire lui-même qui fait ses recherches pour trouver un prospect. Cette situation cependant est contractualisée par un mandat écrit et signé des deux parties, permettant un minimum de garantie pour les deux parties.

Le mandat de gestion locative : celui-ci est le mandat que nous pratiquons le plus à NBY Immobilier Conseils. Il est confié par un propriétaire de biens immobiliers à notre agence dans le but de lui faire gérer ses biens. L’agence peut alors être chargée (selon les conditions énoncées dans le mandat) de rechercher des locataires, d’envoyer les avis d’échéances, d’envoyer les quittances de loyer et de percevoir les loyers avant de les rétribuer au propriétaire lors de redditions que nous faisons par trimestre. Dans ce type de mandat devront être obligatoirement précisés la méthode de suivi des comptes, le montant des honoraires de gestion courante (commissions) ainsi que d’éventuels frais supplémentaires.

Le mandat de placement (ou mandat « (de) recherche ») est confié par un acquéreur potentiel selon ses critères à un ou plusieurs mandataires. Il s’agit ici d’un prospect en recherche d’un bien à la location ou en recherche d’un client pour son bien mais qui ne vous confie pas la gestion dudit bien. Ici c’est un mandat ponctuel qui est rémunéré par une commission (en général l’équivalent d’un mois de loyer). À ce moment l’agence n’a qu’une seule mission : trouver un client ou un bien, et tout engagement s’arrête après l’obtention de ce qui est demandé. La commission est normalement à la charge de celui qui recherche le client, mais nous observons parfois des propriétaires qui demandent que la commission soit payée par celui qui trouve le bien par ce biais.$j$;

-- L'espace client reçoit aussi tous les numéros de son agence et les mentions légales des factures
alter function public.mon_espace() set schema prive;
alter function prive.mon_espace() rename to espace_client;
revoke all on function prive.espace_client() from public, anon, authenticated;
create function public.mon_espace() returns jsonb language sql stable security definer set search_path = '' as $$
select e || jsonb_build_object(
  'agence', (e -> 'agence') || jsonb_build_object('tels', (select a.tels from public.agences a join public.clients c on c.agence_id = a.id where c.id = prive.mon_client())),
  'entreprise', (select jsonb_build_object('raison', raison, 'forme', forme, 'capital', capital, 'siege', siege, 'rccm', rccm, 'agrement', agrement) from public.reglages where id = 'agence'))
from (select prive.espace_client() e) x $$;
revoke all on function public.mon_espace() from public, anon;
grant execute on function public.mon_espace() to authenticated;

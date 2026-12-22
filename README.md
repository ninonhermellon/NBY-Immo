# NBY-Immo
NBY Immobilier Conseils, 1er réseau d’agences immobilières au Congo

Application de gestion de l'agence : biens, propriétaires, locataires, locations, visites, messages, ventes, commissions (FCFA) et équipe.
En ligne : https://nby-immo.vercel.app

## Organisation

| Dossier | Contenu |
| --- | --- |
| `public/` | Le site : `index.html`, `styles.css`, `app.js`, `config.js`. Aucune compilation. |
| `public/img/` | Photos des fiches d'exemple, de la connexion et de l'accueil (Unsplash, licence Unsplash). |
| `supabase/migrations/` | Structure de la base et règles d'accès (RLS). |
| `supabase/functions/equipe/` | Création et retrait des comptes de l'équipe. |
| `public/img/logo.svg` | Logo officiel en vectoriel. Les icônes et `partage.jpg` (aperçu des réseaux sociaux) en sont tirés. |
| `vercel.json` | Dossier publié et en-têtes de sécurité. |

Chaque envoi sur `main` met le site à jour sur Vercel.

## Règles

- Un bien appartient à un seul propriétaire, obligatoire. Un propriétaire peut avoir plusieurs biens.
- Un immeuble ou une parcelle accueille un locataire par logement ; les autres biens, un seul à la fois. Un locataire peut louer plusieurs biens.
- Le statut « Loué » se déduit des locations en cours. La date de sortie est le jour où le bien redevient libre.
- Seuls le Super Administrateur et le gestionnaire d'agence attribuent ou révoquent un agent et modifient les employés.
- Les documents sont privés : ils ne s'ouvrent qu'une fois connecté.

## Comptes

Personne ne s'inscrit seul. Le premier compte (responsable) se crée sur `/#activation` avec un code à usage unique ;
le responsable ajoute ensuite les agents et gestionnaires dans **Équipe > Utilisateurs**. Un compte absent de la table `membres` ne lit aucune donnée.

Pour générer un nouveau code d'activation, dans l'éditeur SQL de Supabase :

```sql
insert into public.activation (empreinte) values (encode(sha256('VOTRE-CODE-LONG-ET-ALEATOIRE'::bytea), 'hex'));
```

Responsable sans mot de passe : Supabase > Authentication > Users permet de le changer.

## Travailler en local

```sh
npx serve public
```

Le site local utilise la même base que le site en ligne.

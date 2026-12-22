# NBY-Immo
NBY Immobilier Conseils, 1er réseau d’agences immobilières au Congo

Application de gestion de l'agence : biens, visites, clients, messages, ventes et commissions (FCFA).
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

## Comptes

Personne ne s'inscrit seul. Le premier compte (responsable) se crée sur `/#activation` avec un code à usage unique ;
le responsable ajoute ensuite les agents dans **Paramètres > Équipe**. Un compte absent de la table `membres` ne lit aucune donnée.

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

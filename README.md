# NBY-Immo
NBY Immobilier Conseils, 1er réseau d’agences immobilières au Congo

Application de gestion de l'agence : biens, propriétaires, locataires, locations, visites, messages, ventes, commissions (FCFA), factures, finances, plaintes, travaux et personnel. Les clients ont leur propre espace.
En ligne : https://nby-immo.vercel.app

## Organisation

| Dossier | Contenu |
| --- | --- |
| `public/` | Le site : `index.html`, `styles.css`, `app.js`, `config.js`. Aucune compilation. |
| `public/img/` | Photos des fiches d'exemple, de la connexion et de l'accueil (Unsplash, licence Unsplash). |
| `supabase/migrations/` | Structure de la base et règles d'accès (RLS). |
| `supabase/functions/equipe/` | Création et retrait des comptes. |
| `public/img/logo.svg` | Logo officiel en vectoriel. Les icônes et `partage.jpg` (aperçu des réseaux sociaux) en sont tirés. |
| `vercel.json` | Dossier publié et en-têtes de sécurité. |

Chaque envoi sur `main` met le site à jour sur Vercel.

## Règles

- Un bien appartient à un seul propriétaire, obligatoire. Un propriétaire peut avoir plusieurs biens.
- Un immeuble ou une parcelle accueille un locataire par logement ; les autres biens, un seul à la fois. Un locataire peut louer plusieurs biens.
- Le statut « Loué » se déduit des locations en cours. La date de sortie est le jour où le bien redevient libre.
- Les documents sont privés : ils ne s'ouvrent qu'une fois connecté.
- Totaux, numéros et montants payés des factures sont calculés par la base. Une seule facture de loyer par location et par mois.
- Une agence a autant de numéros de téléphone que voulu. La fiche de l'entreprise (services, mentions légales, réseaux, cadre juridique) se modifie dans **Paramètres** ; les mentions légales s'impriment au bas des factures et reçus.
- Stage : 2 mois au minimum. CDD : 1 an au minimum. CDI : sans date de fin.
- Un salaire payé et des travaux « Terminé » deviennent un décaissement. Les cotisations et impôts ne sont pas calculés.

## Rôles

| Rôle | Portée |
| --- | --- |
| Super Administrateur, Directeur général | Tout, dans toutes les agences |
| Administrateur | Tout dans son agence ; factures et finances en lecture |
| Gestionnaire, Agent, Comptable, Caissier | Selon les droits voir, créer, modifier, supprimer donnés dans **Équipe > Utilisateurs** |
| Client | Son espace : propriétaire (biens, revenus, travaux) ou locataire (logement, cahier de loyer, reçus, plaintes) |

En dehors de la direction, seuls le comptable et le caissier écrivent dans les factures et les finances. Ces règles sont appliquées par la base (RLS), l'écran ne fait que les refléter.

## Comptes

Personne ne s'inscrit seul. Le premier compte (responsable) se crée sur `/#activation` avec un code à usage unique ;
les comptes des employés se créent dans **Équipe > Utilisateurs**, ceux des clients depuis leur fiche. Un compte absent de la table `membres` ne lit aucune donnée.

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

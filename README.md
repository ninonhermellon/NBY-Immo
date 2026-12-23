# NBY-Immo
NBY Immobilier Conseils, 1er réseau d’agences immobilières au Congo

Application de gestion de l'agence : biens, propriétaires, locataires, locations, visites, messages, ventes, commissions (FCFA), factures, finances, plaintes, travaux et personnel. Les clients ont leur propre espace.
En ligne : https://nby-immo.vercel.app

## Organisation

| Dossier | Contenu |
| --- | --- |
| `public/` | Le site : `index.html`, `styles.css`, `app.js`, `config.js`. Aucune compilation. |
| `public/img/` | Photos des fiches d'exemple, de la connexion et de l'accueil (Unsplash, licence Unsplash). |
| `public/agence*.html`, `public/site.css` | Pages publiques, lues par Google : l'agence, Brazzaville, Pointe-Noire. Adresses et téléphones y sont écrits en dur, dans le texte et dans le bloc `ld+json` : les corriger aux deux endroits. |
| `public/annonces.html`, `public/annonces.js` | Page publique des biens mis en ligne et demande de visite. Elle ne lit que `annonces_publiques()` et n'écrit que par `demander_visite()`. |
| `public/robots.txt`, `public/sitemap.xml` | Référencement. |
| `public/img/intro/`, `public/theme.js` | Présentation en trois écrans : 2 secondes par écran, à chaque ouverture de l'application installée. Depuis le menu du compte, elle défile plus lentement. Dans un navigateur, elle ne se joue qu'une fois. |
| `public/img/lancement/` | Fond de lancement iPhone et iPad : le dégradé de la charte, sans logo. |
| `supabase/migrations/` | Structure de la base et règles d'accès (RLS). |
| `supabase/functions/equipe/` | Création et retrait des comptes. |
| `public/img/logo.svg` | Logo officiel en vectoriel. Les icônes et les images de partage `partage.jpg`, `partage-carre.jpg`, `partage-vertical.jpg` en sont tirées. `apercu-application.jpg` est l'image d'aperçu du lien de l'application. |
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

- Une opération de caisse ou une écriture ne se supprime plus : elle s'annule avec une raison, et une contre-opération la compense.

## Rôles

| Rôle | Portée |
| --- | --- |
| Super Administrateur, Directeur général | Tout, dans toutes les agences |
| Administrateur | Tout dans son agence ; factures et finances en lecture |
| Gestionnaire, Agent, Comptable, Caissier | Selon les droits voir, créer, modifier, supprimer donnés dans **Équipe > Utilisateurs** |
| Client | Son espace : propriétaire (biens, revenus, travaux) ou locataire (logement, cahier de loyer, reçus, plaintes) |

En dehors de la direction, seuls le comptable et le caissier écrivent dans les factures et les finances. Ces règles sont appliquées par la base (RLS), l'écran ne fait que les refléter.

Deux droits s'ajoutent : **Valider** (commissions, dépenses), vérifié par la base, et **Exporter**, vérifié par l'écran seulement.

Le **métier** (direction, responsable, agent, gestionnaire, comptable, administrateur) choisit le menu et le tableau de bord. Il ne donne aucun droit.

La double vérification devient obligatoire pour la direction et les finances à la date fixée dans **Paramètres**. Une session sans activité se ferme après 30 minutes pour ces profils, 8 heures pour les autres.

## Revenir en arrière

- Une personne : menu du compte, **Revenir à l'ancienne présentation**.
- Une agence : **Paramètres > Présentation de l'application**.
- Le code : la branche git `avant-cahiers` garde la version précédente.
- La base : `supabase/retour/20261226090000_cahiers_retour.sql` remet les règles précédentes sans effacer de fiche.
- Les données : une copie des fiches chaque nuit, gardée 30 jours, dans le seau privé `sauvegardes`.

## Ressources humaines

- **Droits** : `rh` (congés, présences, évaluations, formations, discipline, matériel, recrutement) ; contrats, salaires et carrières restent sous `paie`. Une avance demande le droit de créer dans les finances.
- Hors direction, personne n'écrit dans son propre dossier. Chacun demande et annule ses congés depuis **Mon profil**.
- Un changement de carrière met à jour la fiche le jour venu. Le supprimer remet la fiche comme avant.
- Congés en jours ouvrables, du lundi au samedi. Le nombre de jours par an se règle dans **Paramètres**.
- Une avance sort de la caisse le jour même, puis se déduit du salaire du mois choisi. CNSS et impôts se saisissent comme retenues.
- La migration `ressources_humaines` doit être appliquée avant la mise en ligne de `app.js`.

## Gestion et comptabilité

- **Loyers impayés** : message prêt à envoyer par WhatsApp, SMS ou email ; l'envoi se fait d'un clic, jamais tout seul. La relance est notée avec la date de paiement promise.
- **Clôture de caisse** : une journée clôturée ne change plus, sauf par la direction. Un transfert entre comptes ne compte ni en recette ni en dépense.
- **Dépenses à valider** : au-dessus du montant fixé dans **Paramètres**, la base refuse le paiement sans accord de la direction. Vide, aucun accord n'est demandé.
- **Comptabilité** : écritures déduites des factures, achats, opérations de caisse et déclarations, selon le plan OHADA. À valider par un comptable.
- **Déclarations** : les taux de CNSS et le jour limite se saisissent dans **Paramètres** ; aucun taux n'est fourni.
- **États des lieux** : signés par les deux parties, ils ne changent plus. Les photos sont privées.
- **Copropriété** : les charges se partagent selon les tantièmes.
- **Sauvegarde** : fichier ZIP fabriqué sur l'appareil, réservé à la direction, avec un rappel chaque semaine.
- La migration `modules_erp` doit être appliquée avant la mise en ligne de `app.js`.

## Agent commercial

- **Activité** (tableau de bord) : à faire aujourd'hui, alertes, relances, comptes rendus de visite, objectif du mois.
- **Offres et mandats** : durée et exclusivité des mandats, contre-offres, étapes jusqu'à la vente. Une offre acceptée réserve le bien.
- **Commissions** : due, validée, payée. La part de l'agent se règle dans les paramètres ou par employé ; payée, elle devient un décaissement.
- **Documents** : mandats, offres, compromis et baux à signer à l'écran. Modèles de départ, à faire relire par un notaire ou un juriste. Changer les termes annule la signature.
- **Journal** : chaque changement de prix, de statut et de commission, en lecture seule.
- **Hors connexion** : les fiches restent lisibles 7 jours sur l'appareil ; clients, visites, relances, échanges et offres s'enregistrent et partent au retour du réseau. Photos, factures et finances demandent une connexion. `public/sw.js` garde l'application : changer `nby-app-7` si la liste des fichiers change.

## Comptes

Personne ne s'inscrit seul. Le premier compte (responsable) se crée sur `/#activation` avec un code à usage unique ;
les comptes des employés se créent dans **Équipe > Utilisateurs**, ceux des clients depuis leur fiche. Le bouton **Créer son accès** (liste ou fiche de l'employé) ouvre le compte avec l'email de la fiche et un rôle proposé selon la fonction. Un compte absent de la table `membres` ne lit aucune donnée.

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

## Modèles de documents tirés d'un fichier

- Bail, mandat, quittance et reçu : la direction écrit le texte, ou choisit un document Word (.docx), un PDF ou des images (`public/modeles.js`).
- Cahier de loyer, fiche de renseignements et quittance en deux exemplaires, remplis avec les paiements et signés à l'écran ou sur papier (`public/cahier.js`).
- Word : les espaces en pointillés, les noms entre accolades (`{locataire}`) et les textes choisis sont remplacés dans le fichier lui-même. PDF et images : les informations sont posées sur les pages.
- Les fichiers sont dans l'espace privé `modeles`, un dossier par pays, lisible par l'équipe seulement. La copie de nuit ne les contient pas ; la sauvegarde avec fichiers, oui.
- La lecture se fait sur l'appareil avec pdf.js, docx-preview (Apache 2.0) et JSZip (MIT), dans `public/vendor`.

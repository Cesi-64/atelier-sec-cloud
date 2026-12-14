# Atelier 1 · Qui protège quoi ?

**Durée** : 1 h 30 · **Format** : groupes de 3 ou 4, sur papier ou dans le tableur fourni · **Cours** : Jour 1, partie 4 « La responsabilité partagée »

## Objectifs

- Appliquer le **modèle de responsabilité partagée** à une entreprise qui utilise à la fois du SaaS, du PaaS et de l'IaaS.
- Construire une **matrice RACI** de la sécurité, avec un fournisseur et un infogérant.
- **Actualiser une carte des risques** publiée en 2020 à la lumière des menaces de 2025-2026.
- Choisir et **argumenter** trois mesures prioritaires.

## Le cas Verdalis

Verdalis est une PME de 180 personnes, spécialisée dans le négoce de matériel agricole. Elle vend en ligne aux exploitants et aux coopératives. Son système d'information est entièrement dans le cloud Microsoft :

| Service | Modèle | Qui l'exploite |
|---|---|---|
| Microsoft 365 Business Premium : messagerie, Teams, OneDrive, SharePoint | **SaaS** | Le DSI de Verdalis administre le tenant |
| Site e-commerce sur **Azure App Service**, base **Azure SQL Database** | **PaaS** | Une agence web a développé le site. Le DSI déploie les mises à jour |
| ERP sur deux **VM Windows Server** avec SQL Server | **IaaS** | **InfoGest**, infogérant, sous contrat : supervision, correctifs, sauvegardes |

**L'incident qui déclenche l'atelier.** Un commercial a partagé la grille tarifaire avec un client par un lien OneDrive de type « Tout le monde ». Ce fichier contenait les marges fournisseurs. Le lien a été transféré, puis le fichier s'est retrouvé chez un concurrent. En cherchant l'origine de la fuite, le DSI découvre deux autres problèmes :

- un ancien technicien d'InfoGest, parti depuis six mois, a encore un compte invité actif ;
- personne ne sait qui doit conserver les journaux de connexion, ni pendant combien de temps.

La direction demande : « Qui est responsable de quoi, chez nous, chez Microsoft et chez InfoGest ? »

## 1. La matrice RACI (40 min)

Téléchargez la grille [verdalis-atelier1-raci.xlsx](ressources/verdalis-atelier1-raci.xlsx) ou recopiez le tableau ci-dessous. Pour chaque activité, indiquez **R**, **A**, **C** ou **I** pour chacun des trois acteurs.

!!! info "Rappel RACI"
    - **R** (Responsible) : réalise l'activité.
    - **A** (Accountable) : rend des comptes. **Un seul A par ligne.**
    - **C** (Consulted) : est consulté avant.
    - **I** (Informed) : est informé après.

    Une case peut rester vide si l'acteur n'a aucun rôle.

| N° | Activité | Service | Verdalis | Microsoft | InfoGest |
|---|---|---|---|---|---|
| 1 | Sécurité physique des datacenters | Tous | | | |
| 2 | Correctifs du système d'exploitation des VM de l'ERP | IaaS | | | |
| 3 | Correctifs de la plateforme App Service (OS, moteur d'exécution géré) | PaaS | | | |
| 4 | Mise à jour du code du site et de ses dépendances | PaaS | | | |
| 5 | Création et suppression des comptes (arrivées, départs, invités) | SaaS | | | |
| 6 | Politique MFA et accès conditionnel | SaaS | | | |
| 7 | Paramétrage du partage externe OneDrive et SharePoint | SaaS | | | |
| 8 | Sauvegarde des données Microsoft 365 (courriels, OneDrive) | SaaS | | | |
| 9 | Sauvegarde des VM de l'ERP | IaaS | | | |
| 10 | Règles NSG des VM de l'ERP | IaaS | | | |
| 11 | Pare-feu de la base Azure SQL (adresses autorisées) | PaaS | | | |
| 12 | Chiffrement au repos : activation, choix de la gestion des clés | Tous | | | |
| 13 | Collecte et conservation des journaux (connexions, activité) | Tous | | | |
| 14 | Détection et traitement des incidents de sécurité | Tous | | | |
| 15 | Notification d'une violation de données à la CNIL | Tous | | | |

!!! question "Questions"
    1. Sur quelles lignes avez-vous hésité ? Pourquoi ?
    2. Quelles lignes ont un **A** chez Verdalis mais un **R** chez InfoGest ? Qu'est-ce que cela impose d'écrire dans le contrat d'infogérance ?
    3. La ligne 8 : que dit le modèle de responsabilité partagée ? Que croyait probablement la direction ?
    4. Quelles cases du modèle de responsabilité partagée vu en cours (données, identités, appareils) retrouvez-vous dans l'incident ?

## 2. La carte des risques Microsoft 365, version 2026 (35 min)

En novembre 2020, le CLUSIF a publié une **cartographie des risques Office 365** : une quarantaine de risques classés par famille, chacun noté selon sa probabilité et ses conséquences. Elle n'a pas été rééditée depuis. Votre mission : actualiser une sélection de ces risques pour Verdalis en 2026.

Voici les familles de la carte de 2020 : risques stratégiques (RS), développement (RD), collaboration (RC), messagerie (RM), gestion du tenant (RG), appareils (RA), bureautique (RB) et lois (RL).

| Code 2020 | Risque (intitulé CLUSIF 2020) | Note 2026 pour Verdalis | Qu'est-ce qui a changé depuis 2020 ? | Mesure |
|---|---|---|---|---|
| RS01 | Vol et usurpation d'identité | | | |
| RS03 | Mauvaise gestion des identités et des accès | | | |
| RS02 | Non-maîtrise de la réversibilité | | | |
| RD03 | Mauvais paramétrage OAuth | | | |
| RC01 | Fuite via des partages trop permissifs | | | |
| RC04 | Fuite via le partage d'un lien anonyme | | | |
| RM02 | Ingénierie sociale (hameçonnage) ciblée | | | |
| RM06 | Utilisation d'anciens protocoles (IMAP, POP3) | | | |
| RG01 | Mauvaise gestion des arrivées et départs | | | |
| RG03 | Perte de traçabilité des actions des administrateurs | | | |
| RG05 | Absence de surveillance des comptes à privilèges | | | |
| RG12 | Mauvaise gestion des droits des invités | | | |
| RA03 | Usage depuis un appareil non maîtrisé | | | |
| RL01 | Non-conformité réglementaire | | | |

Notez chaque risque **Probable**, **Possible** ou **Peu probable**, puis **conséquences Importantes, Moyennes ou Limitées**, comme dans la carte d'origine.

Ajoutez ensuite **au moins trois risques nouveaux**, absents de la carte de 2020, en vous appuyant sur le panorama des menaces du cours.

!!! tip "Pistes pour les risques nouveaux"
    Pensez à ce qui a changé dans Microsoft 365 et chez les attaquants depuis 2020 :

    - les assistants d'IA intégrés ;
    - les jetons de session volés ;
    - les intégrations SaaS autorisées par OAuth ;
    - les usages de Teams avec l'extérieur.

!!! question "Questions"
    5. Quel risque de 2020 a le plus **augmenté** selon vous ? Lequel a **diminué** grâce à une évolution de Microsoft ?
    6. Parmi vos risques, lesquels relèvent de **Microsoft**, et lesquels relèvent de **Verdalis** ?

## 3. Trois mesures prioritaires (15 min)

Avec un budget limité et une équipe de trois personnes, Verdalis ne peut pas tout faire. Choisissez **trois mesures** et rédigez pour chacune :

- le ou les **risques** traités (codes de votre carte) ;
- **qui** la met en œuvre (selon votre RACI) ;
- son **coût** approximatif : gratuit, inclus dans la licence ou payant ;
- comment on **vérifie** qu'elle fonctionne.

## Restitution (au moins 10 min)

Chaque groupe présente sa matrice, en 3 minutes. Concentrez-vous sur les lignes discutées et sur vos trois mesures. On compare ensuite les choix des groupes.

## Ce qu'il faut retenir

- Les **données**, les **identités** et les **appareils** restent toujours à la charge du client, même en SaaS.
- Confier une tâche à un infogérant transfère le **R**, pas le **A**. Le contrat doit le dire.
- Une carte des risques **vieillit**. Les risques de fond demeurent, mais les techniques d'attaque et les fonctions des produits changent : il faut la revoir chaque année.
- Les meilleures mesures pour une PME sont souvent **incluses dans la licence** (MFA, accès conditionnel, paramétrage du partage) : encore faut-il les activer.

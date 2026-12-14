# Atelier 2 · Évaluer un fournisseur

**Durée** : 1 h 30 · **Format** : groupes de 3 ou 4, avec un navigateur · **Cours** : Jour 1, parties 6 et 7 « Référentiels » et « Évaluer un fournisseur cloud »

## Objectifs

- Construire une **grille d'évaluation** à partir de référentiels gratuits : le CAIQ-Lite de la CSA et le kit cloud de confiance du CIGREF.
- **Chercher des preuves**, pas des promesses : certificats, rapports d'audit, registres publics.
- Distinguer **preuve auditée**, **déclaration du fournisseur** et **absence d'information**.
- Rédiger une **recommandation** argumentée.

## Le besoin de Verdalis

Après l'atelier 1, Verdalis veut ouvrir un **espace client** en ligne. Les professionnels pourront y consulter leurs commandes, leurs factures et leurs contrats de maintenance. Il contiendra des **données personnelles** (contacts, historiques d'achat) et des **données commerciales** (prix négociés). Il ne contient ni données de santé, ni données de paiement, ni données classifiées.

Trois hébergements sont envisagés :

| Candidat | Description |
|---|---|
| **A · Microsoft Azure**, région France Centre | La continuité avec l'existant : App Service, Azure SQL, Entra ID |
| **B · Amazon Web Services**, région Europe (Paris) | Proposé par l'agence web, qui connaît mieux AWS |
| **C · Une offre qualifiée SecNumCloud** | Au choix du groupe, dans la liste ANSSI des offres qualifiées (IaaS ou PaaS) |

!!! info "Les contraintes de Verdalis"
    - **Budget** limité.
    - **Équipe** de trois personnes, formée sur Microsoft.
    - Mise en ligne dans **six mois**.
    - Le dirigeant a lu un article sur le « CLOUD Act » et pose la question de la souveraineté.

## 1. La grille (20 min)

Téléchargez [verdalis-atelier2-grille.xlsx](ressources/verdalis-atelier2-grille.xlsx). La grille contient **20 questions en 5 thèmes**, tirées du CAIQ-Lite et du kit CIGREF :

| Thème | Questions |
|---|---|
| Gouvernance et conformité | Q1 à Q4 : certifications ISO, rapport SOC 2, CSA STAR |
| Identités et accès | Q5 à Q8 : MFA, droits fins, accès du personnel du fournisseur |
| Données et chiffrement | Q9 à Q12 : localisation, clés, TLS, suppression |
| Journalisation et incidents | Q13 à Q16 : journaux, notification, tests d'intrusion |
| Contrat et souveraineté | Q17 à Q20 : droit applicable, sous-traitants, réversibilité, SLA |

Avant de chercher, **pondérez** chaque thème : un coefficient de 1 à 3, selon l'importance pour Verdalis. Justifiez vos poids en une phrase.

## 2. La chasse aux preuves (45 min)

Répartissez les candidats entre les membres du groupe. Pour chaque question, notez :

- la **réponse** trouvée ;
- la **source** : lien, nom du document, page ;
- le **type de preuve** :
    - **Audit** : certificat, rapport d'auditeur ;
    - **Déclaration** : documentation ou CAIQ rempli par le fournisseur ;
    - **Rien** : aucune information trouvée ;
- une **note de 0 à 3** :
    - **0** : non, ou rien trouvé ;
    - **1** : partiel ;
    - **2** : oui, par déclaration ;
    - **3** : oui, avec une preuve auditée.

### Où chercher

| Source | Contenu | Accès |
|---|---|---|
| [CSA STAR Registry](https://cloudsecurityalliance.org/star/registry) | CAIQ remplis, certifications STAR de niveau 2 | Libre |
| [Microsoft Service Trust Portal](https://servicetrust.microsoft.com/) | Certificats ISO, rapports SOC, tests d'intrusion d'Azure | Compte Microsoft (gratuit) |
| [AWS Compliance Programs](https://aws.amazon.com/compliance/programs/) | Liste des certifications d'AWS. Les rapports complets sont dans AWS Artifact, avec un compte AWS | Libre |
| [Liste ANSSI SecNumCloud](https://cyber.gouv.fr/secnumcloud) | Offres qualifiées et en cours de qualification | Libre |
| [CSA Cloud Controls Matrix et CAIQ](https://cloudsecurityalliance.org/research/cloud-controls-matrix) | Le référentiel et le questionnaire, en Excel | Inscription gratuite |
| [CLUSIF, 15 critères (2024)](https://clusif.fr/wp-content/uploads/2024/06/20240611-Dossier-de-presse-Souverainete-1.pdf) | Critères de confiance numérique d'un hébergeur | Libre |
| Kit d'appel d'offres CIGREF « cloud de confiance » | Cahier des clauses techniques (CCTP) et grille de réponse Excel | Gratuit sur cigref.fr, rubrique Publications |

!!! warning "Pièges classiques"
    - **Logo ≠ certificat** : on cherche le certificat, avec son **périmètre** (quels services, quelles régions) et sa **date de validité**.
    - **Certificat du fournisseur ≠ sécurité de votre application** : la responsabilité partagée s'applique toujours.
    - **SOC 2 Type I ≠ Type II** : seul le Type II montre que les contrôles ont fonctionné sur une période.
    - **Région française ≠ immunité juridique** : la localisation ne protège pas du droit extra-européen.

!!! question "Questions"
    1. Pour quel candidat avez-vous trouvé le plus de **preuves auditées** ? Le moins ?
    2. Trouvez dans un rapport SOC 2 (ou sa description publique) un exemple de **CUEC**, c'est-à-dire de contrôle laissé au client. À quelle ligne de la matrice RACI de l'atelier 1 correspond-il ?
    3. Que répond chaque candidat à la question 17, sur le droit applicable ? Sur quel type de preuve ?

## 3. La recommandation (15 min)

Calculez le score pondéré de chaque candidat : le tableur le fait automatiquement. Puis rédigez **une page** pour la direction de Verdalis :

1. le candidat recommandé et le **score** obtenu ;
2. les **trois arguments** principaux ;
3. les **risques résiduels** et les **mesures compensatoires** : chiffrement, clauses, sauvegarde indépendante, etc. ;
4. ce qui ferait **changer** la recommandation (par exemple, des données de santé ou un contrat avec l'État).

!!! tip "Le score n'est pas la décision"
    Un candidat peut avoir le meilleur score et ne pas convenir : compétences de l'équipe, délai, coût. Votre recommandation doit le dire.

## Restitution (au moins 10 min)

Chaque groupe annonce son choix et son argument principal. On confronte ensuite les groupes qui n'ont pas fait le même choix.

## Ce qu'il faut retenir

- On évalue un fournisseur avec des **preuves de tiers**, en vérifiant leur **périmètre** et leur **date**.
- Les grands fournisseurs publient beaucoup de preuves. Il faut savoir où les trouver et comment les **lire**.
- Le choix d'un hébergeur dépend de la **sensibilité des données** et des **contraintes** de l'organisation. La souveraineté se traite avec la classification des données, le chiffrement et le contrat, pas seulement avec la localisation.

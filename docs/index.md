# INF250 · Ateliers sécurité du cloud

Ce site accompagne le module **INF250 · Sécurité du cloud** (CESI, cursus MICSI, 2 jours). Il contient les énoncés des quatre ateliers et le déroulé complet des démonstrations Azure.

## Les quatre ateliers

| Atelier | Jour | Format | Durée | Partie du cours |
|---|---|---|---|---|
| [1 · Qui protège quoi ?](atelier1-responsabilite.md) | 1 | Papier, en groupes | 1 h 30 | Responsabilité partagée |
| [2 · Évaluer un fournisseur](atelier2-fournisseur.md) | 1 | Recherche documentaire, en groupes | 1 h 30 | Évaluer un fournisseur cloud |
| [3 · Du code vulnérable au code conforme](atelier3-iac.md) | 2 | Démonstration Azure commentée | 1 h 30 | La sécurité dans le code |
| [4 · Détecter, réagir, restaurer](atelier4-detection.md) | 2 | Démonstration Azure commentée | 1 h 30 | Supervision, PCA / PRA |

```mermaid
flowchart LR
  A1["Atelier 1<br/>Qui protège quoi ?"] --> A2["Atelier 2<br/>Évaluer un fournisseur"]
  A2 --> A3["Atelier 3<br/>Code vulnérable → conforme"]
  A3 --> A4["Atelier 4<br/>Détecter, réagir, restaurer"]
```

Les quatre ateliers suivent la même entreprise fictive, **Verdalis**, une PME de 180 personnes. On décide d'abord qui protège quoi (atelier 1), puis on choisit un hébergeur (atelier 2). On construit ensuite une infrastructure et on la corrige (atelier 3). Enfin, on la surveille et on la restaure après une attaque simulée (atelier 4).

## Comment se passent les démonstrations

Les ateliers 3 et 4 demandent des droits qu'un compte étudiant n'a pas :

- attribuer des rôles ;
- attribuer des Azure Policy ;
- activer Microsoft Sentinel ;
- créer un paramètre de diagnostic sur l'abonnement.

Ils sont donc **réalisés en démonstration** par l'enseignant, sur son abonnement.

!!! info "Ce que vous faites pendant une démonstration"
    - Vous suivez le déroulé sur ce site, étape par étape.
    - Chaque étape indique **ce qu'on fait**, **pourquoi** et **ce qu'on doit voir**.
    - Les encadrés **Question** sont à traiter en groupe pendant que les commandes s'exécutent.
    - Si vous avez votre propre abonnement Azure, vous pouvez rejouer la démonstration chez vous après le cours. Lisez d'abord [Avant les démonstrations](preparation.md), en particulier les coûts et le nettoyage.

## Le fil rouge : Verdalis

| Élément | Détail |
|---|---|
| Activité | Négoce de matériel agricole, vente en ligne aux professionnels |
| Effectif | 180 personnes, 3 sites en Occitanie |
| SaaS | Microsoft 365 Business Premium (messagerie, Teams, OneDrive, SharePoint) |
| PaaS | Site e-commerce sur **Azure App Service** et base **Azure SQL Database** |
| IaaS | ERP sur deux **VM Windows Server** Azure, avec SQL Server |
| Prestataire | **InfoGest**, infogérant, exploite les VM de l'ERP |
| Équipe interne | 1 DSI, 2 techniciens, aucun spécialiste sécurité |

## Dépôt et fichiers

- `atelier3/` : code Terraform (vulnérable et corrigé), scripts de scan, de déploiement et de politiques.
- `atelier4/` : scripts de préparation, de simulation et de restauration, règles KQL.
- `scripts/env.sh` : variables communes, à sourcer avant toute démonstration.
- Grilles Excel : [atelier 1 · RACI et carte des risques](ressources/verdalis-atelier1-raci.xlsx) · [atelier 2 · évaluation des hébergeurs](ressources/verdalis-atelier2-grille.xlsx).
- [Référentiels gratuits](annexes/referentiels.md) : tous les liens du cours.

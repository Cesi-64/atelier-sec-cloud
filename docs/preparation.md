# Avant les démonstrations

**Pour qui** : l'enseignant, ou un étudiant qui rejoue les démonstrations sur son propre abonnement.
**Quand** : la veille du jour 2, au moins pour l'atelier 3. Les deux ateliers ont un délai d'attente côté Azure : évaluation de Defender for Cloud, arrivée des journaux, activation de la restauration à un instant donné.

## 1. Le compte Azure à utiliser

Il faut un abonnement où vous êtes **Owner**, ou bien **Contributor** et **User Access Administrator**. Pour l'atelier 4, il faut aussi pouvoir créer un **paramètre de diagnostic au niveau de l'abonnement**.

!!! warning "Pourquoi pas le compte étudiant"
    L'outil de comptes étudiants donne le rôle **Contributor** sur un seul groupe de ressources. Ce rôle ne permet ni d'attribuer un rôle, ni d'attribuer une Azure Policy, ni de configurer le journal d'activité de l'abonnement. Les démonstrations utilisent ces trois actions.

!!! note "Abonnement personnel (Azure for Students, paiement à l'utilisation)"
    - Les démonstrations fonctionnent sur un abonnement personnel où vous êtes Owner.
    - Vérifiez la **liste des régions autorisées** : Azure for Students limite parfois les régions. Si `francecentral` est refusée, faites `export LOC=<région autorisée>` avant `source scripts/env.sh`.
    - L'essai gratuit de Microsoft Sentinel s'applique aux **nouveaux** espaces de travail Log Analytics. Vérifiez les conditions du moment sur la page de tarification de Sentinel.

!!! info "MFA obligatoire pour Azure CLI et Terraform"
    Depuis le **1er octobre 2025**, Microsoft impose progressivement le MFA aux opérations de création, de modification et de suppression faites avec Azure CLI, PowerShell et les outils IaC. C'est la phase 2 du MFA obligatoire. Connectez-vous avec un compte protégé par MFA : `az login` ouvre le navigateur.

## 2. Les outils sur le poste

| Outil | Version | Vérifier | Rôle dans les ateliers |
|---|---|---|---|
| Azure CLI | **2.90 ou plus** | `az version` | Toutes les commandes Azure |
| Terraform | 1.9 ou plus | `terraform version` | Atelier 3 : déploiement |
| Python | 3.10 ou plus | `python3 --version` | Atelier 3 : Checkov |
| Trivy | version vérifiée, **jamais la v0.69.4** | `trivy --version` | Atelier 3 : second scanner |
| `curl`, `jq` | toute version récente | `jq --version` | Scripts |

Pourquoi Azure CLI 2.90 ? Les versions récentes utilisent l'API Key Vault **2026-02-01**. Avec cette API, les nouveaux coffres ont le **modèle d'accès Azure RBAC par défaut**.

!!! danger "Installer Trivy proprement"
    En mars 2026, le dépôt de Trivy a été compromis :

    - 76 tags de l'action GitHub `trivy-action` ont été réécrits ;
    - une version piégée, la **v0.69.4**, a été publiée (CVE-2026-33634).

    Installez Trivy depuis le dépôt de paquets officiel ou depuis une release dont vous avez vérifié la somme de contrôle. Le script `atelier3/scripts/scan.sh` refuse de s'exécuter avec la v0.69.4. C'est la leçon du cours : **on épingle et on vérifie ses outils de sécurité**.

## 3. Récupérer le dépôt et préparer la session

```bash
git clone <url-du-dépôt> inf250-ateliers
cd inf250-ateliers
az login
az account set --subscription "<nom ou id de l'abonnement de démonstration>"
source scripts/env.sh
```

Sortie attendue de `source scripts/env.sh` (valeurs propres à votre compte) :

```text
Abonnement : Démo INF250 (xxxxxxxx-xxxx-xxxx-xxxx-xxxxxxxxxxxx)
Compte     : prenom.nom@exemple.fr
Région     : francecentral
Groupes    : atelier 3 = rg-inf250-a3 · atelier 4 = rg-inf250-a4
IP publique: 203.0.113.42
```

## 4. Calendrier conseillé

| Quand | Quoi | Pourquoi |
|---|---|---|
| Veille, fin de journée | Atelier 3, étapes 1 à 3 : scanner et **déployer le code vulnérable** | Defender for Cloud peut mettre **jusqu'à 24 h** à évaluer de nouvelles ressources |
| Veille, fin de journée | Atelier 4, étapes 1 et 2 : **préparer et journaliser** | La restauration à un instant donné ne peut pas revenir avant l'activation de sa politique. Les premiers journaux mettent quelques minutes à arriver |
| Jour 2, matin | Atelier 3 en séance : on montre le code et les scans, puis Defender, Policy et la correction | Les recommandations sont déjà là |
| Jour 2, après-midi | Atelier 4 en séance, à partir de l'étape 3 | Règle, playbook, attaque simulée, restauration |
| Jour 2, fin de journée | **Nettoyage** des deux ateliers | Coûts et hygiène |

## 5. Coûts estimés

| Atelier | Ressources facturées | Ordre de grandeur |
|---|---|---|
| 3 | Compte de stockage, Key Vault, VNet, NSG (pas de VM) | **Quelques centimes** sur 24 h |
| 4 | Log Analytics (quelques Mo), Sentinel, Logic App (quelques exécutions), compte de stockage avec versionnage | **Moins de quelques euros**, souvent quelques centimes |

!!! warning "Ce qui peut coûter plus"
    - Activer un plan **Defender payant** (Defender for Storage, Defender for Servers) : ce n'est **pas** nécessaire. Les ateliers utilisent le niveau gratuit de Defender for Cloud.
    - Laisser le paramètre de diagnostic de l'abonnement actif pendant des semaines : le volume reste faible, mais il s'accumule.
    - Oublier le nettoyage. Créez un **budget** avec une alerte à 5 € sur l'abonnement de démonstration : c'est aussi une bonne pratique du cours.

## 6. Nettoyage global

Chaque atelier a son script de nettoyage. Pour tout supprimer d'un coup :

```bash
source scripts/env.sh
bash atelier3/scripts/nettoyage.sh
bash atelier4/scripts/99-nettoyage.sh
```

Voici ce qui **reste** après nettoyage, sans coût :

- le **Key Vault** de l'atelier 3, en suppression réversible pendant 7 jours : la protection contre la purge empêche de le purger, c'est voulu ;
- l'**espace Log Analytics** de l'atelier 4, en suppression réversible pendant 14 jours.

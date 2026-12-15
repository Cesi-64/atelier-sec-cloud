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
| Trivy | **0.69.3**, épinglée (jamais 0.69.4 à 0.69.6) | `trivy --version` | Atelier 3 : second scanner |
| `curl`, `jq` | toute version récente | `jq --version` | Scripts |

Pourquoi Azure CLI 2.90 ? Les versions récentes utilisent l'API Key Vault **2026-02-01**. Avec cette API, les nouveaux coffres ont le **modèle d'accès Azure RBAC par défaut**.

!!! danger "Installer Trivy proprement"
    En mars 2026, le dépôt de Trivy a été compromis :

    - le **19 mars**, une version piégée, la **v0.69.4**, a été publiée pendant environ 3 heures (CVE-2026-33634). Elle est passée par **tous les canaux officiels** : releases GitHub, dépôts de paquets **deb et rpm**, images GHCR, ECR Public et Docker Hub ;
    - les **22 et 23 mars**, des images Docker Hub piégées ont été poussées sous les étiquettes **0.69.5** et **0.69.6**. Ces versions n'existent pas sur GitHub ;
    - 76 des 77 tags de l'action GitHub `trivy-action` et tous les tags de `setup-trivy` ont été réécrits vers du code malveillant. Les versions corrigées sont `trivy-action` **0.35.0** et `setup-trivy` **0.2.6**.

    Conséquence : **le dépôt officiel n'est pas une garantie**. Quiconque a installé ou mis à jour Trivy pendant ces fenêtres a reçu le code piégé. Il faut donc :

    - **épingler** une version précise, reconnue saine, au lieu de prendre « la dernière » ;
    - **vérifier** l'archive : somme de contrôle et, mieux, signature Sigstore ;
    - **bloquer** les mises à jour automatiques de l'outil.

    Le script `atelier3/scripts/scan.sh` refuse de s'exécuter avec les versions 0.69.4, 0.69.5 et 0.69.6. C'est la leçon du cours : **on épingle et on vérifie ses outils de sécurité**.

!!! info "Pourquoi la v0.69.3 ?"
    Les ateliers épinglent Trivy en **v0.69.3**. Quatre raisons :

    1. **C'est la dernière version publiée avant l'attaque.** La version suivante est la v0.69.4 piégée du 19 mars 2026.
    2. **Elle ne peut pas avoir été modifiée après coup.** Le projet a activé les *immutable releases* de GitHub le 3 mars 2026, avant de publier la v0.69.3. Le tag et les fichiers d'une telle release sont figés : même avec les identifiants volés du projet, l'attaquant ne pouvait pas remplacer son contenu. Il a dû publier une **nouvelle** version, la v0.69.4.
    3. **L'avis de sécurité officiel la déclare saine** : [GHSA-69fq-xp46-6x23](https://github.com/aquasecurity/trivy/security/advisories/GHSA-69fq-xp46-6x23).
    4. **Elle est vérifiable.** Ses fichiers ont une somme de contrôle et une signature Sigstore (signatures fournies depuis la v0.68.1).

    Le raisonnement compte plus que le numéro : on choisit une version **dont on peut démontrer l'intégrité**, pas la plus récente.

    La contrepartie : une version épinglée **vieillit**. Elle n'a pas les correctifs et les nouveautés des versions suivantes. Réévaluez ce choix avant chaque session du module. Pour passer à une version plus récente, lisez l'avis de sécurité, vérifiez la signature de la nouvelle release, puis changez le numéro dans cette page et dans `scan.sh` (variable `TRIVY_EPINGLE`).

### Installer les outils

Les scripts sont écrits en **bash**. Sous Windows, travaillez dans **WSL** (Ubuntu) : `wsl --install` dans un PowerShell administrateur, puis suivez l'onglet Ubuntu.

Préférez toujours les **dépôts de paquets officiels**, signés, aux commandes `curl … | bash`. Pour chaque outil, la procédure de référence est sur le site de l'éditeur :

- Azure CLI : learn.microsoft.com, page *Install the Azure CLI on Linux* ;
- Terraform : developer.hashicorp.com, page *Install Terraform* ;
- Trivy : trivy.dev, page *Installation*.

=== "Ubuntu / WSL"

    **Paquets de base** (Python avec `venv`, `jq`, `curl`, `gpg`) :

    ```bash
    sudo apt-get update
    sudo apt-get install -y python3 python3-venv python3-pip jq curl gnupg lsb-release ca-certificates
    ```

    Le paquet `python3-venv` est **indispensable** : sans lui, `scan.sh` ne peut pas créer l'environnement isolé de Checkov.

    **Azure CLI** (dépôt Microsoft) :

    ```bash
    sudo mkdir -p /etc/apt/keyrings
    curl -sLS https://packages.microsoft.com/keys/microsoft.asc \
      | gpg --dearmor | sudo tee /etc/apt/keyrings/microsoft.gpg > /dev/null
    sudo chmod go+r /etc/apt/keyrings/microsoft.gpg
    echo "Types: deb
    URIs: https://packages.microsoft.com/repos/azure-cli/
    Suites: $(lsb_release -cs)
    Components: main
    Architectures: $(dpkg --print-architecture)
    Signed-by: /etc/apt/keyrings/microsoft.gpg" | sudo tee /etc/apt/sources.list.d/azure-cli.sources
    sudo apt-get update
    sudo apt-get install -y azure-cli
    ```

    **Terraform** (dépôt HashiCorp) :

    ```bash
    wget -O - https://apt.releases.hashicorp.com/gpg \
      | sudo gpg --dearmor -o /usr/share/keyrings/hashicorp-archive-keyring.gpg
    echo "deb [arch=$(dpkg --print-architecture) signed-by=/usr/share/keyrings/hashicorp-archive-keyring.gpg] https://apt.releases.hashicorp.com $(lsb_release -cs) main" \
      | sudo tee /etc/apt/sources.list.d/hashicorp.list
    sudo apt-get update
    sudo apt-get install -y terraform
    ```

    **Trivy** (dépôt Aqua Security), épinglé en **0.69.3**. Ce dépôt a distribué la v0.69.4 pendant la compromission : ne lancez jamais `apt-get install trivy` sans numéro de version. Si `apt-cache madison` ne propose pas la 0.69.3, utilisez l'onglet « Trivy depuis une release ».

    ```bash
    wget -qO - https://aquasecurity.github.io/trivy-repo/deb/public.key \
      | gpg --dearmor | sudo tee /usr/share/keyrings/trivy.gpg > /dev/null
    echo "deb [signed-by=/usr/share/keyrings/trivy.gpg] https://aquasecurity.github.io/trivy-repo/deb generic main" \
      | sudo tee /etc/apt/sources.list.d/trivy.list
    sudo apt-get update
    apt-cache madison trivy                 # versions disponibles : 0.69.3 doit y figurer
    sudo apt-get install -y trivy=0.69.3    # version épinglée
    sudo apt-mark hold trivy                # pas de mise à jour silencieuse
    ```

=== "macOS"

    Avec [Homebrew](https://brew.sh) pour les outils, **sauf Trivy** :

    ```bash
    brew update
    brew install azure-cli jq python
    brew tap hashicorp/tap
    brew install hashicorp/tap/terraform
    ```

    Homebrew installe toujours la **dernière** version de Trivy : on ne peut pas y épingler la 0.69.3. Installez Trivy depuis la release (onglet « Trivy depuis une release »), avec l'archive macOS : `trivy_0.69.3_macOS-ARM64.tar.gz` (puces Apple) ou `trivy_0.69.3_macOS-64bit.tar.gz` (Intel).

=== "Trivy depuis une release"

    Sans dépôt de paquets, ou sous macOS : téléchargez l'archive **et** le fichier de sommes de contrôle de la release v0.69.3 sur la page GitHub `aquasecurity/trivy`, puis vérifiez avant d'installer :

    ```bash
    V=0.69.3
    A="trivy_${V}_Linux-64bit.tar.gz"   # macOS : trivy_${V}_macOS-ARM64.tar.gz ou trivy_${V}_macOS-64bit.tar.gz
    curl -sLO "https://github.com/aquasecurity/trivy/releases/download/v${V}/${A}"
    curl -sLO "https://github.com/aquasecurity/trivy/releases/download/v${V}/trivy_${V}_checksums.txt"
    grep " ${A}\$" "trivy_${V}_checksums.txt" | shasum -a 256 -c -   # doit afficher : OK
    tar -xzf "${A}" trivy
    sudo install -m 0755 trivy /usr/local/bin/trivy
    trivy --version | head -n 1          # Version: 0.69.3
    ```

    La somme de contrôle prouve que l'archive n'a pas été altérée **en route**. Elle ne protège pas d'une release piégée **à la source**, comme la v0.69.4 : le fichier de sommes vient de la même release que l'archive. D'où l'importance de choisir une version **reconnue saine**, et pas simplement « la dernière ».

    Pour aller plus loin, vérifiez la **signature Sigstore**. Depuis la v0.68.1, chaque fichier d'une release GitHub a son paquet de signature. La signature prouve que l'archive a été produite par le pipeline officiel du projet. Attention : elle ne prouve pas que ce pipeline était sain. C'est pourquoi on combine la signature avec le choix d'une version reconnue saine. La commande `cosign verify-blob` est donnée sur la page *Signature verification* de trivy.dev.

**Checkov** ne s'installe pas à la main. Au premier lancement, `atelier3/scripts/scan.sh` crée un environnement Python isolé (`atelier3/.venv`) et l'installe d'après `atelier3/requirements-scan.txt`, ou d'après `atelier3/checkov.lock` si la version a été figée.

**Vérifier l'ensemble** :

```bash
az version --query '"azure-cli"' -o tsv
terraform version | head -n 1
python3 -m venv --help > /dev/null && echo "venv OK"
trivy --version | head -n 1
jq --version
```

Ce qu'on doit voir (les numéros dépendent de la date d'installation) :

```text
2.9x.x
Terraform v1.x.x
venv OK
Version: 0.69.3
jq-1.x
```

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

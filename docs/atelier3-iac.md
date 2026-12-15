# Atelier 3 · Du code vulnérable au code conforme

**Durée** : 1 h 30 en séance (déploiement initial la veille) · **Format** : démonstration commentée sur l'abonnement de l'enseignant · **Coût** : quelques centimes · **Cours** : Jour 2, partie 4 « La sécurité dans le code »

## Objectifs

- Lire du code Terraform et y **repérer des erreurs de sécurité**.
- Utiliser deux **scanners d'IaC** (Checkov, Trivy) et comparer leurs résultats.
- Voir les mêmes erreurs **après déploiement**, dans Defender for Cloud.
- Poser un **garde-fou** en production avec Azure Policy, en mode Deny.
- Corriger le code, **rescanner**, redéployer, et vérifier que l'exposition a disparu.

```mermaid
flowchart LR
  C["Code vulnérable"] --> S1["Scan<br/>Checkov + Trivy"]
  S1 --> D["Déploiement"]
  D --> DF["Defender for Cloud<br/>recommandations"]
  DF --> P["Azure Policy<br/>Deny"]
  P --> CC["Code corrigé"]
  CC --> S2["Rescan"]
  S2 --> D2["Redéploiement<br/>en place"]
  D2 --> V["Vérification<br/>accès anonyme refusé"]
```

## Ce qu'on déploie

Une petite partie de l'infrastructure de Verdalis :

- un **compte de stockage** pour les exports commerciaux ;
- un **réseau** pour une future application ;
- un **Key Vault** pour le mot de passe de la base SQL.

Il n'y a **pas de VM** : c'est inutile pour la démonstration, et cela évite tout coût horaire.

| Fichier | Rôle |
|---|---|
| `atelier3/terraform/vulnerable/` | Le code avec **5 erreurs plantées** |
| `atelier3/terraform/corrige/` | Le même code corrigé, avec les **mêmes adresses de ressources** : Terraform corrige en place |
| `atelier3/scripts/scan.sh` | Lance Checkov et Trivy, enregistre les rapports dans `atelier3/rapports/` |
| `atelier3/scripts/deployer.sh` | Copie une version dans `atelier3/.travail/`, puis `terraform plan` et `apply` (avec confirmation) |
| `atelier3/scripts/verifier.sh` | Dépose un fichier puis tente de le lire **anonymement** depuis Internet |
| `atelier3/scripts/defender.sh` | Liste les recommandations Defender for Cloud du groupe |
| `atelier3/scripts/politiques.sh` | Attribue deux Azure Policy intégrées en **Deny** |
| `atelier3/scripts/tester-politiques.sh` | Tente de créer des ressources non conformes : elles doivent être refusées |
| `atelier3/scripts/nettoyage.sh` | Supprime tout |

## 1. Lire le code (10 min)

Ouvrez `atelier3/terraform/vulnerable/main.tf`. Les commentaires `ERREUR` sont là pour l'enseignant. **Avant de les lire**, cherchez vous-mêmes.

!!! question "Question 1"
    Trouvez au moins **cinq** problèmes de sécurité dans ce code. Pour chacun, indiquez la menace du jour 1 qu'il favorise. Par exemple : mauvaise configuration, vol d'identité, rançongiciel.

??? info "Indice"
    Regardez ces paramètres :

    - `min_tls_version`, `https_traffic_only_enabled`, `allow_nested_items_to_be_public`, `shared_access_key_enabled` ;
    - `container_access_type` ;
    - `source_address_prefix` ;
    - `purge_protection_enabled`, `enable_rbac_authorization` ;
    - la valeur du secret.

    Puis demandez-vous ce qui **manque**.

## 2. Scanner avant de déployer (15 min)

```bash
source scripts/env.sh
bash atelier3/scripts/scan.sh vulnerable
```

**Ce qu'on fait.** On analyse le code **sans rien déployer**. Checkov s'installe dans un environnement Python isolé (`atelier3/.venv`). Trivy doit être installé au préalable, en **v0.69.3**, la version épinglée pour les ateliers : voir [Avant les démonstrations, « Installer les outils »](preparation.md#installer-les-outils).

**Ce qu'on doit voir.** Une liste de contrôles en échec. Extrait typique de Checkov (les identifiants et les nombres exacts dépendent de la version) :

```text
Check: CKV_AZURE_44: "Ensure Storage Account is using the latest version of TLS encryption"
	FAILED for resource: azurerm_storage_account.data
Check: CKV_AZURE_10: "Ensure that SSH access is restricted from the internet"
	FAILED for resource: azurerm_network_security_group.app
Check: CKV_AZURE_42: "Ensure the key vault is recoverable"
	FAILED for resource: azurerm_key_vault.kv
...
Checkov : 2x contrôles réussis, 2x en échec
```

Trivy (`trivy config`) produit un tableau par fichier, avec une sévérité : CRITICAL, HIGH, MEDIUM ou LOW.

!!! info "Pourquoi deux scanners ?"
    Ils n'ont pas les mêmes règles. Checkov est très fourni sur Azure, et beaucoup de ses règles reprennent les CIS benchmarks. Trivy couvre aussi les images, les dépendances et les secrets. Un seul outil laisse toujours des angles morts.

!!! danger "Le scanner lui-même est une cible"
    `scan.sh` refuse Trivy **v0.69.4**, la version piégée de mars 2026, ainsi que les étiquettes Docker Hub piégées **0.69.5** et **0.69.6**. Dans un pipeline, on **épingle chaque action par SHA** : voir `atelier3/ci/github-actions-exemple.yml`.

!!! question "Questions 2 et 3"
    2. Retrouvez-vous vos cinq erreurs dans les rapports ? Quelles erreurs les scanners trouvent-ils **en plus** ? Lesquelles **ratent**-ils ?
    3. Checkov signale aussi des contrôles que vous ne jugez pas prioritaires, par exemple la réplication géographique ou une clé client. Comment les traiter **sans** désactiver l'outil ?

## 3. Déployer le code vulnérable (10 min, idéalement la veille)

```bash
bash atelier3/scripts/deployer.sh vulnerable
```

**Ce qu'on fait.** On copie le code dans `atelier3/.travail/`, puis on lance `terraform plan`, on confirme avec `oui`, et on lance `terraform apply`. L'état Terraform reste dans ce dossier, ce qui permettra de corriger **en place** à l'étape 6.

**Ce qu'on doit voir.**

```text
Plan: 10 to add, 0 to change, 0 to destroy.
...
Apply complete! Resources: 10 added, 0 changed, 0 destroyed.

Outputs:
key_vault = "kv-inf250-xxxxx"
storage_account = "stinf250xxxxx"
url_publique_exemple = "https://stinf250xxxxx.blob.core.windows.net/exports/tarifs-2026.csv"
```

!!! warning "Si Azure refuse `TLS1_0`"
    Microsoft retire TLS 1.0 et 1.1 du stockage Azure. Si l'API refuse la valeur, relancez avec TLS 1.2 :

    ```bash
    cd atelier3/.travail
    terraform apply -var "min_tls=TLS1_2"
    ```

    Ce refus est en soi un bon exemple : **le fournisseur relève le niveau minimal** pour tous ses clients. C'est sa part de la responsabilité partagée.

Démontrez ensuite l'exposition :

```bash
bash atelier3/scripts/verifier.sh
```

**Ce qu'on doit voir.**

```text
== Lecture anonyme, sans aucune authentification ==
curl https://stinf250xxxxx.blob.core.windows.net/exports/tarifs-2026.csv
Code HTTP : 200
⚠ Le fichier est lisible par N'IMPORTE QUI sur Internet :
reference;designation;prix_achat;marge
TRK-110;Tracteur 110 ch;61500;18%
...
Code HTTP sur http:// : 200 (200 = trafic en clair accepté)
```

!!! question "Question 4"
    Faites le lien avec l'incident de l'atelier 1 (le lien OneDrive « Tout le monde »). Quelle est la différence ? Lequel est le plus facile à découvrir pour un attaquant qui ne vous cible pas ?

## 4. Ce que voit Azure : Defender for Cloud et Azure Policy (20 min)

### Defender for Cloud

```bash
bash atelier3/scripts/defender.sh
```

Ou dans le portail : **Microsoft Defender for Cloud › Recommandations**, filtre sur le groupe `rg-inf250-a3`.

**Ce qu'on doit voir** : des recommandations non satisfaites. Les libellés exacts évoluent, mais on doit retrouver par exemple :

| Recommandation (libellé indicatif) | Ressource |
|---|---|
| Storage account public access should be disallowed | stinf250xxxxx |
| Storage accounts should restrict network access | stinf250xxxxx |
| Secure transfer to storage accounts should be enabled | stinf250xxxxx |
| Key vaults should have deletion protection enabled | kv-inf250-xxxxx |
| Azure Key Vault should have firewall enabled | kv-inf250-xxxxx |
| Diagnostic logs in Key Vault should be enabled | kv-inf250-xxxxx |

!!! info "Niveau gratuit"
    Ces recommandations viennent de la **gestion de posture de base** (CSPM fondamental), gratuite et active par défaut. Elle évalue les ressources selon le **Microsoft Cloud Security Benchmark**. Aucun plan Defender payant n'est nécessaire pour cet atelier.

!!! warning "Délai d'évaluation"
    Defender peut mettre **jusqu'à 24 heures** à évaluer de nouvelles ressources. C'est pour cela qu'on déploie la veille. Si la liste est vide en séance, montrez la page **Conformité réglementaire** et le **score de sécurité** de l'abonnement.

!!! question "Question 5"
    Comparez cette liste avec le rapport de Checkov. Quelles erreurs sont vues **avant** le déploiement, quelles erreurs **après**, et lesquelles les deux fois ? Pourquoi garder les deux niveaux de contrôle ?

### Azure Policy en mode Deny

```bash
bash atelier3/scripts/politiques.sh Deny
```

**Ce qu'on fait.** On attribue deux définitions **intégrées** sur le groupe :

- *Storage account public access should be disallowed* ;
- *Key vaults should have deletion protection enabled*.

Le script retrouve chaque définition par son nom, affiche les effets autorisés, puis l'attribue avec l'effet **Deny**.

**Ce qu'on doit voir.**

```text
Définition : Storage account public access should be disallowed (4fa4b6c0-…)
Effets autorisés : audit Audit deny Deny disabled Disabled
✔ Attribuée en Deny : inf250-stockage-public
...
⚠ Une nouvelle attribution peut mettre jusqu'à 30 minutes à s'appliquer.
```

!!! info "Les ressources déjà déployées"
    Une politique en Deny **n'efface pas** les ressources déjà non conformes. Elle les marque **non conformes** et **refuse** toute nouvelle création ou modification non conforme. Pour corriger l'existant, il faut le code corrigé, ou une tâche de correction (*remediation*) pour les effets DeployIfNotExists et Modify.

## 5. Corriger, rescanner, redéployer (20 min)

### Rescanner la version corrigée

```bash
bash atelier3/scripts/scan.sh corrige
```

**Ce qu'on doit voir** : beaucoup moins d'échecs. Il en **reste** quelques-uns, et c'est normal. Ce sont des choix documentés :

- pas de clé client (CMK) ;
- pas de réplication géographique ;
- accès réseau public filtré par IP plutôt que Private Endpoint.

On en discute au lieu de les masquer.

!!! question "Question 6"
    Pour chaque échec restant, faut-il **corriger**, **accepter** en le justifiant (annotation `#checkov:skip=…` avec une raison) ou **transférer** (contrat, assurance) ? Justifiez.

### Redéployer en place

```bash
bash atelier3/scripts/deployer.sh corrige
```

**Ce qu'on fait.** Le script :

1. attribue à l'administrateur trois **rôles sur le plan de données** : Storage Blob Data Owner, Storage Queue Data Contributor et Key Vault Administrator, puis attend 90 secondes ;
2. lance `terraform plan`, puis `apply`, avec l'IP du poste comme seule IP autorisée.

!!! info "Pourquoi Owner ne suffit plus"
    **Owner** donne tous les droits sur le **plan de contrôle** : créer, configurer, supprimer. Il ne donne **pas** le droit de lire un blob ou un secret, qui relève du **plan de données**. Tant que la clé partagée et les stratégies d'accès existaient, on contournait cette séparation. Une fois la clé désactivée et le Key Vault passé en RBAC, il faut des rôles de données explicites. C'est exactement l'effet recherché.

**Ce qu'on doit voir** dans le plan :

```text
  # azurerm_storage_account.data will be updated in-place
      ~ allow_nested_items_to_be_public = true -> false
      ~ https_traffic_only_enabled      = false -> true
      ~ min_tls_version                 = "TLS1_0" -> "TLS1_2"
      ~ shared_access_key_enabled       = true -> false
      + network_rules { default_action = "Deny" ... }
  # azurerm_storage_container.exports will be updated in-place
      ~ container_access_type = "blob" -> "private"
  # azurerm_network_security_group.app will be updated in-place
      - security_rule { name = "Allow-SSH-Internet" ... }
  # azurerm_key_vault.kv will be updated in-place
      ~ enable_rbac_authorization = false -> true
      ~ purge_protection_enabled  = false -> true
  # azurerm_key_vault_secret.sql will be updated in-place
  + azurerm_log_analytics_workspace.law
  + azurerm_monitor_diagnostic_setting.kv
  + azurerm_monitor_diagnostic_setting.blob
Plan: 4 to add, 7 to change, 0 to destroy.
```

Les 7 modifications incluent le groupe et le réseau virtuel : seule leur étiquette `version` change.

!!! danger "Protection contre la purge : irréversible"
    Une fois activée, la protection contre la purge **ne peut plus être désactivée**. Après suppression, le coffre reste récupérable pendant 7 jours, sans possibilité de le purger. C'est ce qui aurait empêché Storm-0501 de détruire définitivement les clés.

### Vérifier

```bash
bash atelier3/scripts/verifier.sh
bash atelier3/scripts/tester-politiques.sh
```

**Ce qu'on doit voir.**

```text
⚠ Dépôt par clé refusé : la clé partagée est désactivée (version corrigée)
Code HTTP : 409
✔ Accès anonyme refusé
<?xml ...><Error><Code>PublicAccessNotPermitted</Code>...
Code HTTP sur http:// : 400 (200 = trafic en clair accepté)
...
RequestDisallowedByPolicy ...
✔ Refusé par Azure Policy
RequestDisallowedByPolicy ...
✔ Refusé par Azure Policy
```

Selon le réseau d'où l'on teste, le code d'accès anonyme peut être **403** au lieu de 409 : c'est alors le pare-feu du compte qui refuse.

!!! question "Question 7"
    Le secret n'est plus écrit dans le code. Est-il pour autant absent de **tout** fichier ? Ouvrez `atelier3/.travail/terraform.tfstate` et cherchez `sql-admin-password`. Qu'en concluez-vous sur le stockage de l'état Terraform ?

## Nettoyage

```bash
bash atelier3/scripts/nettoyage.sh
```

Le script supprime le groupe de ressources, l'état Terraform local et les rapports. Le Key Vault reste **7 jours** en suppression réversible, sans coût. Il ne peut pas être purgé : c'est la protection contre la purge.

## Ce qu'il faut retenir

- Une erreur de configuration coûte **moins cher** à corriger dans le code qu'en production. Mais il faut **aussi** un contrôle en production : Azure Policy et Defender for Cloud.
- Les scanners trouvent beaucoup de choses. Il faut **trier** : corriger, accepter en le justifiant, ou transférer.
- **Plan de contrôle ≠ plan de données** : un administrateur n'a pas besoin de lire les données qu'il administre.
- Les **outils de sécurité** font partie de la chaîne d'approvisionnement : on les épingle et on les vérifie.
- Le fichier d'**état Terraform** contient des secrets : il se stocke dans un backend chiffré, à accès restreint, jamais dans Git.

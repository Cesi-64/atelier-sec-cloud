# Dépannage

## Général

| Symptôme | Cause probable | Solution |
|---|---|---|
| `ARM_SUBSCRIPTION_ID vide` | `scripts/env.sh` n'a pas été **sourcé** | `source scripts/env.sh` (et non `bash scripts/env.sh`) |
| `AADSTS…` ou demande de MFA en boucle avec `az` ou `terraform` | MFA obligatoire pour la gestion Azure (phase 2) | `az logout && az login`, avec un compte protégé par MFA |
| `AuthorizationFailed` sur `az role assignment create` ou `az policy assignment create` | Pas assez de droits | Il faut Owner, ou User Access Administrator, sur l'abonnement de démonstration |
| `The subscription is not registered to use namespace 'Microsoft.SecurityInsights'` | Fournisseur de ressources non enregistré | `az provider register -n Microsoft.SecurityInsights` (idem pour `Microsoft.OperationsManagement` et `Microsoft.Logic`), puis attendre quelques minutes |
| Région refusée (`RequestDisallowedByAzure`) | Abonnement Azure for Students : liste de régions limitée | `export LOC=<région autorisée>` puis `source scripts/env.sh` |

## Atelier 3

| Symptôme | Cause probable | Solution |
|---|---|---|
| Erreur sur `min_tls_version = "TLS1_0"` | Retrait de TLS 1.0 et 1.1 par Azure Storage | `terraform -chdir=atelier3/.travail apply -var "min_tls=TLS1_2"`. À commenter en cours : c'est la part du fournisseur |
| `403 … This request is not authorized to perform this operation` pendant le plan de la version corrigée | Rôles de données pas encore propagés, ou IP du poste changée | Attendre 2 minutes et relancer. Si l'IP a changé (salle de cours ≠ domicile), utiliser `export IP_AUTORISEES="ip1,ip2"` avant `deployer.sh corrige` |
| `ForbiddenByFirewall` sur le Key Vault | L'IP du poste n'est pas dans `ip_rules` | Même solution : `IP_AUTORISEES` |
| `VaultAlreadyExists` / `ConflictError` sur le Key Vault | Un coffre du même nom est en suppression réversible | Le suffixe aléatoire l'évite normalement. Si l'état a été effacé à la main, relancez : un nouveau suffixe est tiré |
| `RequestDisallowedByPolicy` en appliquant la version **vulnérable** | Les politiques Deny sont déjà attribuées | Comportement attendu. Pour recommencer la démonstration depuis le début, nettoyez d'abord |
| Les politiques ne refusent rien | Propagation de l'attribution (jusqu'à 30 minutes) | Attendre puis relancer `tester-politiques.sh` |
| `defender.sh` ne renvoie rien | Évaluation Defender pas encore faite (jusqu'à 24 h) | Déployer la veille. Sinon, montrer le score de sécurité et la conformité réglementaire |
| `scan.sh` : `ensurepip is not available` ou `.venv/bin/pip: No such file` | Paquet `python3-venv` absent (Ubuntu, WSL) | `sudo apt-get install python3-venv`, puis supprimer le dossier incomplet avec `find atelier3/.venv -delete` et relancer |
| `scan.sh` s'arrête sur la version de Trivy | Trivy 0.69.4, 0.69.5 ou 0.69.6 installé (versions compromises) | Désinstaller, installer la **v0.69.3** épinglée (voir Avant les démonstrations), puis changer les identifiants présents sur le poste (jetons GitHub, Azure, clés SSH) |

## Atelier 4

| Symptôme | Cause probable | Solution |
|---|---|---|
| `03-regle.sh` : « Pas encore de données dans StorageBlobLogs » | Les premiers journaux n'ont pas encore été ingérés | Attendre 5 à 15 minutes après `02-journaux.sh` |
| `AuthorizationPermissionMismatch` sur `az storage blob …` | Rôle Storage Blob Data Contributor pas encore propagé | Attendre 1 à 2 minutes |
| Aucun incident 20 minutes après l'attaque | Règle désactivée, journaux en retard, ou seuil non atteint | Lancer la requête de la règle à la main dans **Journaux**, sur les 2 dernières heures. Vérifier l'état de la règle dans **Analytique** |
| Le playbook ne se lance pas | Rôles manquants, ou règle d'automatisation absente | Relancer `04-droits-playbook.sh`. Vérifier la règle d'automatisation et l'historique des exécutions de la Logic App |
| `06-restaurer.sh instant` : erreur sur l'instant de restauration | T0 antérieur à l'activation de la politique de restauration, ou trop récent | Préparer la veille. Si l'attaque vient d'avoir lieu, réessayer après quelques minutes |
| L'espace n'apparaît pas dans le portail Defender | Espace pas encore connecté au portail Defender | **Paramètres › Microsoft Sentinel › Espaces de travail** (intitulés susceptibles d'évoluer). Avant le 31 mars 2027, utiliser le portail Azure |

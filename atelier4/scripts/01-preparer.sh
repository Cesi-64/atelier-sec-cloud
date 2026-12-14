#!/usr/bin/env bash
# Atelier 4 · étape 1 · groupe, espace Log Analytics, Sentinel, compte de stockage protégé.
source "$(dirname "$0")/_commun.sh"
exiger_az

etape "Groupe de ressources $RG4"
az group create -n "$RG4" -l "$LOC" --tags atelier=inf250-a4 -o none && ok "$RG4"

etape "Espace de travail Log Analytics $LAW"
az monitor log-analytics workspace create -g "$RG4" -n "$LAW" -l "$LOC" \
  --retention-time 30 --tags atelier=inf250-a4 -o none && ok "$LAW"
LAW_ID="$(az monitor log-analytics workspace show -g "$RG4" -n "$LAW" --query id -o tsv)"
memo law_id "$LAW_ID"

etape "Activation de Microsoft Sentinel sur l'espace"
az rest --method put \
  --url "https://management.azure.com${LAW_ID}/providers/Microsoft.SecurityInsights/onboardingStates/default?api-version=2024-03-01" \
  --body '{"properties":{}}' -o none && ok "Sentinel activé"

etape "Compte de stockage avec protections anti-destruction"
SA="stinf250a4$(od -An -N3 -tx1 /dev/urandom | tr -d ' \n')"
az storage account create -n "$SA" -g "$RG4" -l "$LOC" --sku Standard_LRS --kind StorageV2 \
  --min-tls-version TLS1_2 --https-only true \
  --allow-blob-public-access false \
  --allow-shared-key-access false \
  --tags atelier=inf250-a4 -o none && ok "$SA"
memo sa "$SA"

az storage account blob-service-properties update -n "$SA" -g "$RG4" \
  --enable-versioning true \
  --enable-change-feed true \
  --enable-delete-retention true --delete-retention-days 7 \
  --enable-container-delete-retention true --container-delete-retention-days 7 \
  --enable-restore-policy true --restore-days 6 -o none
ok "Versionnage, flux de modifications, suppression réversible (7 j), restauration à un instant donné (6 j)"
memo politique_restauration "$(maintenant)"

etape "Droit sur le plan de données (Owner ne suffit pas pour lire ou écrire les blobs)"
SA_ID="$(az storage account show -n "$SA" -g "$RG4" --query id -o tsv)"
az role assignment create --assignee-object-id "$ME_ID" --assignee-principal-type User \
  --role "Storage Blob Data Contributor" --scope "$SA_ID" -o none && ok "Storage Blob Data Contributor"
alerte "Propagation du rôle : attendez 1 à 2 minutes avant l'étape 2."

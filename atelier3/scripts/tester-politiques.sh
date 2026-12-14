#!/usr/bin/env bash
# Atelier 3 · étape 5 · vérifier que les politiques REFUSENT une ressource non conforme.
source "$(dirname "$0")/_commun.sh"
exiger_az
ERR="$(mktemp)"
N="stinf250deny$RANDOM"
etape "Tentative : compte de stockage avec accès public aux blobs autorisé"
if az storage account create -n "$N" -g "$RG3" -l "$LOC" --sku Standard_LRS \
     --allow-blob-public-access true -o none 2>"$ERR"; then
  alerte "Créé : la politique ne s'applique pas encore (attendre puis relancer). Suppression du compte de test."
  az storage account delete -n "$N" -g "$RG3" --yes
else
  grep -o 'RequestDisallowedByPolicy.\{0,160\}' "$ERR" | head -1 || cat "$ERR"
  ok "Refusé par Azure Policy"
fi

K="kv-inf250-deny$RANDOM"
etape "Tentative : Key Vault sans protection contre la purge"
if az keyvault create -n "$K" -g "$RG3" -l "$LOC" -o none 2>"$ERR"; then
  alerte "Créé : la politique ne s'applique pas encore. Suppression et purge du coffre de test."
  az keyvault delete -n "$K" -g "$RG3" -o none
  az keyvault purge -n "$K" -o none 2>/dev/null || true
else
  grep -o 'RequestDisallowedByPolicy.\{0,160\}' "$ERR" | head -1 || cat "$ERR"
  ok "Refusé par Azure Policy"
fi

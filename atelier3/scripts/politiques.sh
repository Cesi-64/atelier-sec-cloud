#!/usr/bin/env bash
# Atelier 3 · étape 4 · attribuer deux Azure Policy intégrées sur le groupe de l'atelier.
# Usage : bash atelier3/scripts/politiques.sh [Deny|Audit]
source "$(dirname "$0")/_commun.sh"
exiger_az
EFFET="${1:-Deny}"
SCOPE="$(az group show -n "$RG3" --query id -o tsv)" || stop "Groupe $RG3 introuvable"

attribuer() {  # $1 = nom affiché de la définition intégrée, $2 = nom court de l'attribution
  local NOM_DEF
  NOM_DEF="$(az policy definition list --query "[?displayName=='$1' && policyType=='BuiltIn'].name | [0]" -o tsv)"
  [ -n "$NOM_DEF" ] || { alerte "Définition introuvable : $1 (nom changé ? voir az policy definition list)"; return 0; }
  echo "Définition : $1 ($NOM_DEF)"
  echo "Effets autorisés : $(az policy definition show -n "$NOM_DEF" --query 'parameters.effect.allowedValues' -o tsv | tr '\n' ' ')"
  az policy assignment create --name "$2" --display-name "INF250 · $1" \
    --policy "$NOM_DEF" --scope "$SCOPE" \
    --params "{\"effect\":{\"value\":\"$EFFET\"}}" -o none && ok "Attribuée en $EFFET : $2"
}

etape "Attribution des politiques (effet $EFFET) sur $RG3"
attribuer "Storage account public access should be disallowed" "inf250-stockage-public"
attribuer "Key vaults should have deletion protection enabled" "inf250-kv-purge"
alerte "Une nouvelle attribution peut mettre jusqu'à 30 minutes à s'appliquer."

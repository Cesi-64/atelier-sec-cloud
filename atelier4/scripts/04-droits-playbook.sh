#!/usr/bin/env bash
# Atelier 4 · étape 4 · droits du playbook, APRÈS sa création dans le portail (voir le déroulé).
# Usage : bash atelier4/scripts/04-droits-playbook.sh <nom-de-la-logic-app>
source "$(dirname "$0")/_commun.sh"
exiger_az
LA="${1:-la-inf250-notifier}"
SCOPE="$(az group show -n "$RG4" --query id -o tsv)"

etape "Identité managée de la Logic App $LA → Microsoft Sentinel Responder"
MI="$(az resource show -g "$RG4" -n "$LA" --resource-type Microsoft.Logic/workflows --query identity.principalId -o tsv 2>/dev/null || true)"
if [ -n "$MI" ]; then
  az role assignment create --assignee-object-id "$MI" --assignee-principal-type ServicePrincipal \
    --role "Microsoft Sentinel Responder" --scope "$SCOPE" -o none && ok "Responder attribué"
else
  alerte "Pas d'identité managée sur $LA : activez-la (Logic App › Identité › Affectée par le système › Activé), puis relancez."
fi

etape "Sentinel peut exécuter les playbooks du groupe → Microsoft Sentinel Automation Contributor"
# Application « Azure Security Insights » (le service Sentinel)
SP="$(az ad sp show --id 98785600-1bb7-4fb9-b9fa-19afe2c8a360 --query id -o tsv 2>/dev/null || true)"
if [ -n "$SP" ]; then
  az role assignment create --assignee-object-id "$SP" --assignee-principal-type ServicePrincipal \
    --role "Microsoft Sentinel Automation Contributor" --scope "$SCOPE" -o none && ok "Automation Contributor attribué"
else
  alerte "Principal « Azure Security Insights » introuvable : accordez l'autorisation depuis l'interface (Gérer les autorisations des playbooks)."
fi

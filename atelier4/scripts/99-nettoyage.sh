#!/usr/bin/env bash
# Atelier 4 · supprimer tout ce que l'atelier a créé, y compris le paramètre de diagnostic de l'ABONNEMENT.
source "$(dirname "$0")/_commun.sh"
exiger_az

etape "Paramètre de diagnostic de l'abonnement"
if az monitor diagnostic-settings subscription show --name diag-inf250-activite >/dev/null 2>&1; then
  az monitor diagnostic-settings subscription delete --name diag-inf250-activite --yes
  ok "diag-inf250-activite supprimé"
else
  ok "Déjà absent"
fi

etape "Groupe $RG4 (abonnement : $(az account show --query name -o tsv))"
if az group show -n "$RG4" >/dev/null 2>&1; then
  az resource list -g "$RG4" --query "[].{nom:name, type:type}" -o table
  read -r -p "Supprimer le groupe $RG4 et tout son contenu (Sentinel, Logic App, stockage) ? (oui/non) " R
  [ "$R" = "oui" ] || stop "Abandon"
  az group delete -n "$RG4" --yes
  ok "Groupe supprimé"
else
  ok "Groupe $RG4 déjà absent"
fi

etape "Connexions d'API orphelines ?"
echo "Les connexions créées par le concepteur Logic Apps sont dans le groupe : supprimées avec lui."

etape "Fichiers d'état locaux"
find "${ETAT:?}" -mindepth 1 -maxdepth 1 -type f -delete
rmdir "${ETAT:?}" 2>/dev/null || true
ok "atelier4/.etat vidé"
echo "L'espace Log Analytics reste 14 jours en suppression réversible (sans coût), puis disparaît."

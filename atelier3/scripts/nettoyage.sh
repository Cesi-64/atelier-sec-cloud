#!/usr/bin/env bash
# Atelier 3 · supprimer TOUT ce que l'atelier a créé.
source "$(dirname "$0")/_commun.sh"
exiger_az
etape "Suppression du groupe $RG3 (abonnement : $(az account show --query name -o tsv))"
if az group show -n "$RG3" >/dev/null 2>&1; then
  az resource list -g "$RG3" --query "[].{nom:name, type:type}" -o table
  read -r -p "Supprimer le groupe $RG3 et tout son contenu ? (oui/non) " R
  [ "$R" = "oui" ] || stop "Abandon"
  az group delete -n "$RG3" --yes
  ok "Groupe supprimé (les attributions de rôle et de politique du groupe disparaissent avec lui)"
else
  ok "Groupe $RG3 déjà absent"
fi
# État Terraform local (contient des secrets) et rapports de scan
for D in "${ICI:?}/.travail" "${ICI:?}/rapports"; do
  [ -d "$D" ] && find "$D" -mindepth 1 -delete && rmdir "$D"
done
ok "État Terraform local et rapports supprimés"
echo "Key Vault en suppression réversible (7 jours, non purgeable si la protection contre la purge était active) :"
az keyvault list-deleted --query "[?contains(name,'kv-inf250')].{nom:name, purge_prevue:properties.scheduledPurgeDate}" -o table

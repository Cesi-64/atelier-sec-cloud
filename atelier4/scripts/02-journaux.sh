#!/usr/bin/env bash
# Atelier 4 · étape 2 · journaliser le stockage et le journal d'activité, déposer les fichiers de référence.
source "$(dirname "$0")/_commun.sh"
exiger_az
SA="$(lire sa)"; LAW_ID="$(lire law_id)"
SA_ID="$(az storage account show -n "$SA" -g "$RG4" --query id -o tsv)"

etape "Paramètre de diagnostic du service blob → Log Analytics (table StorageBlobLogs)"
az monitor diagnostic-settings create --name diag-blob \
  --resource "$SA_ID/blobServices/default" --workspace "$LAW_ID" \
  --logs '[{"category":"StorageRead","enabled":true},{"category":"StorageWrite","enabled":true},{"category":"StorageDelete","enabled":true}]' \
  -o none && ok "diag-blob"

etape "Journal d'activité de l'ABONNEMENT → Log Analytics (table AzureActivity)"
az monitor diagnostic-settings subscription create --name diag-inf250-activite \
  --location "$LOC" --workspace "$LAW_ID" \
  --logs '[{"category":"Administrative","enabled":true},{"category":"Security","enabled":true},{"category":"Policy","enabled":true},{"category":"Alert","enabled":true}]' \
  -o none && ok "diag-inf250-activite (à supprimer au nettoyage)"

etape "Dépôt de 20 factures de référence"
DOSSIER="$(mktemp -d)"
for i in $(seq -w 1 20); do
  printf 'Facture F2026-%s\nClient : Coopérative du Lauragais\nMontant HT : %s,00 EUR\n' "$i" "$((RANDOM % 9000 + 1000))" > "$DOSSIER/facture-$i.txt"
done
az storage container create --account-name "$SA" -n "$CONTENEUR" --auth-mode login -o none
az storage blob upload-batch --account-name "$SA" -d "$CONTENEUR" -s "$DOSSIER" --auth-mode login -o none
az storage blob list --account-name "$SA" -c "$CONTENEUR" --auth-mode login --query "length(@)" -o tsv | xargs -I{} echo "{} fichiers dans $CONTENEUR"
memo reference "$(maintenant)"
ok "Référence enregistrée. Les premiers journaux arrivent dans Log Analytics sous 5 à 15 minutes."

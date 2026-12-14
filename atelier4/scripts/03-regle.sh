#!/usr/bin/env bash
# Atelier 4 · étape 3 · créer la règle d'analyse planifiée Sentinel « suppression massive de blobs ».
source "$(dirname "$0")/_commun.sh"
exiger_az
LAW_ID="$(lire law_id)"

etape "La table StorageBlobLogs existe-t-elle déjà ?"
if ! kql "StorageBlobLogs | take 1" >/dev/null 2>&1; then
  stop "Pas encore de données dans StorageBlobLogs : Sentinel refuserait la règle. Attendez quelques minutes et relancez."
fi
kql "StorageBlobLogs | summarize operations = count() by OperationName | order by operations desc"

etape "Création de la règle (API Sentinel)"
REQ="$(cat "$ICI/kql/suppression-massive.kql")"
REGLE_ID="$(python3 -c 'import uuid;print(uuid.uuid4())')"
CORPS="$(jq -n --arg q "$REQ" '{
  kind: "Scheduled",
  properties: {
    displayName: "INF250 · Suppression massive de blobs",
    description: "Au moins 5 suppressions de blobs réussies en 5 minutes par le même appelant. Possible rançongiciel ou sabotage (ATT&CK T1485).",
    severity: "High", enabled: true, query: $q,
    queryFrequency: "PT5M", queryPeriod: "PT1H",
    triggerOperator: "GreaterThan", triggerThreshold: 0,
    suppressionDuration: "PT1H", suppressionEnabled: false,
    tactics: ["Impact"], techniques: ["T1485"],
    entityMappings: [
      { entityType: "IP", fieldMappings: [ { identifier: "Address", columnName: "IPClient" } ] },
      { entityType: "Account", fieldMappings: [ { identifier: "FullName", columnName: "Compte" } ] }
    ],
    eventGroupingSettings: { aggregationKind: "SingleAlert" },
    incidentConfiguration: { createIncident: true, groupingConfiguration: {
      enabled: false, reopenClosedIncident: false, lookbackDuration: "PT5H",
      matchingMethod: "AllEntities", groupByEntities: [], groupByAlertDetails: [], groupByCustomDetails: [] } }
  } }')"
az rest --method put \
  --url "https://management.azure.com${LAW_ID}/providers/Microsoft.SecurityInsights/alertRules/${REGLE_ID}?api-version=2024-03-01" \
  --body "$CORPS" -o none
memo regle_id "$REGLE_ID"
ok "Règle créée : visible dans le portail Defender › Microsoft Sentinel › Configuration › Analytique"

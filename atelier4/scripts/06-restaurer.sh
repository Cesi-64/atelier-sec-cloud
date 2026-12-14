#!/usr/bin/env bash
# Atelier 4 · étape 6 · restaurer et mesurer le RTO.
# Usage :
#   bash atelier4/scripts/06-restaurer.sh etat          # voir l'état du conteneur
#   bash atelier4/scripts/06-restaurer.sh versions F    # voir les versions d'un fichier F
#   bash atelier4/scripts/06-restaurer.sh manuel F      # restaurer UN fichier depuis sa version précédente
#   bash atelier4/scripts/06-restaurer.sh instant       # restaurer TOUT le compte à l'instant T0
#   bash atelier4/scripts/06-restaurer.sh mesure        # calculer détection et RTO
source "$(dirname "$0")/_commun.sh"
exiger_az
SA="$(lire sa)"; MODE="${1:-etat}"

# Horodatages en UTC : on garde AAAA-MM-JJTHH:MM:SS, sans fraction ni fuseau.
# python3 plutôt que « date -d » : portable Linux, macOS, WSL, Cloud Shell.
iso() { python3 -c 'import sys; print(sys.argv[1][:19] + "Z")' "$1"; }
duree() { python3 - "$1" "$2" <<'PY'
import sys
from datetime import datetime
a, b = (datetime.strptime(x[:19], "%Y-%m-%dT%H:%M:%S") for x in sys.argv[1:3])
d = int((b - a).total_seconds())
print(f"{d // 60} min {d % 60:02d} s")
PY
}

case "$MODE" in
  etat)
    az storage blob list --account-name "$SA" -c "$CONTENEUR" --auth-mode login \
      --query "[].{fichier:name, taille:properties.contentLength, modifie:properties.lastModified}" -o table ;;
  versions)
    F="${2:?nom du fichier, ex. facture-03.txt}"
    az storage blob list --account-name "$SA" -c "$CONTENEUR" --auth-mode login --include v --prefix "$F" \
      --query "[].{fichier:name, version:versionId, courante:isCurrentVersion, taille:properties.contentLength}" -o table ;;
  manuel)
    F="${2:?nom du fichier, ex. facture-03.txt}"
    T0="$(lire t0)"
    # Dernière version créée AVANT l'attaque
    V="$(az storage blob list --account-name "$SA" -c "$CONTENEUR" --auth-mode login --include v --prefix "$F" \
          --query "[?versionId < '$T0'] | sort_by(@, &versionId) | [-1].versionId" -o tsv)"
    [ -n "$V" ] || stop "Aucune version antérieure à $T0 pour $F"
    TMP="$(mktemp)"
    az storage blob download --account-name "$SA" -c "$CONTENEUR" -n "$F" --version-id "$V" -f "$TMP" --auth-mode login -o none
    echo "Contenu de la version $V :"; cat "$TMP"
    az storage blob upload --account-name "$SA" -c "$CONTENEUR" -n "$F" -f "$TMP" --overwrite --auth-mode login -o none
    ok "$F restauré depuis la version $V" ;;
  instant)
    T0="$(lire t0)"
    echo "Restauration de TOUT le compte $SA à l'état du $T0 (peut prendre plusieurs minutes)…"
    az storage blob restore --account-name "$SA" -g "$RG4" --time-to-restore "$T0" -o table
    memo t_restaure "$(maintenant)"
    ok "Restauration terminée à $(lire t_restaure)" ;;
  mesure)
    T0="$(lire t0)"; T1="$(lire t1)"
    TD="$(az monitor log-analytics query -w "$(id_espace)" -o tsv --query "[0].CreatedTime" \
          --analytics-query "SecurityIncident | where Title has 'INF250' | summarize CreatedTime = min(CreatedTime)" 2>/dev/null || true)"
    TR="$(cat "$ETAT/t_restaure" 2>/dev/null || true)"
    echo "Début de l'attaque          : $T0"
    echo "Fin de l'attaque            : $T1"
    if [ -n "$TD" ]; then
      TD="$(iso "$TD")"
      echo "Incident créé (détection)   : $TD  → délai de détection $(duree "$T0" "$TD")"
    else
      alerte "Incident introuvable dans SecurityIncident (pas encore créé ?)"
    fi
    if [ -n "$TR" ]; then
      echo "Restauration terminée       : $TR  → RTO mesuré $(duree "$T0" "$TR")"
    else
      alerte "Pas encore de restauration complète (mode instant)"
    fi ;;
  *) stop "Mode inconnu : $MODE" ;;
esac

#!/usr/bin/env bash
# Atelier 3 · montrer l'exposition : dépôt d'un fichier puis lecture ANONYME depuis Internet.
# Usage : bash atelier3/scripts/verifier.sh
source "$(dirname "$0")/_commun.sh"
exiger_az
SA="$(terraform -chdir="$TRAVAIL" output -raw storage_account)"
URL="https://$SA.blob.core.windows.net/exports/tarifs-2026.csv"
FICHIER="$(mktemp)"; LU="$(mktemp)"

etape "Dépôt d'un fichier « confidentiel » dans le conteneur exports"
printf 'reference;designation;prix_achat;marge\nTRK-110;Tracteur 110 ch;61500;18%%\nPUL-24;Pulvérisateur 24 m;23900;22%%\n' > "$FICHIER"
if az storage blob upload --account-name "$SA" -c exports -n tarifs-2026.csv \
     -f "$FICHIER" --overwrite --auth-mode key -o none 2>/dev/null; then
  ok "Fichier déposé avec la CLÉ PARTAGÉE du compte (possible tant qu'elle est active)"
else
  alerte "Dépôt par clé refusé : la clé partagée est désactivée (version corrigée)"
fi

etape "Lecture anonyme, sans aucune authentification"
echo "curl $URL"
CODE="$(curl -s -o "$LU" -w '%{http_code}' "$URL")"
echo "Code HTTP : $CODE"
if [ "$CODE" = "200" ]; then
  alerte "Le fichier est lisible par N'IMPORTE QUI sur Internet :"; cat "$LU"
else
  ok "Accès anonyme refusé"; head -c 300 "$LU"; echo
fi

etape "HTTP en clair accepté ?"
CODE80="$(curl -s -o /dev/null -w '%{http_code}' "http://$SA.blob.core.windows.net/exports/tarifs-2026.csv")"
echo "Code HTTP sur http:// : $CODE80 (200 = trafic en clair accepté)"

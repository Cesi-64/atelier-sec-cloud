#!/usr/bin/env bash
# Atelier 3 · étape 2 · scanner le code Terraform AVANT tout déploiement.
# Usage : bash atelier3/scripts/scan.sh [vulnerable|corrige]
source "$(dirname "$0")/_commun.sh"
VERSION="${1:-vulnerable}"
CIBLE="$ICI/terraform/$VERSION"
[ -d "$CIBLE" ] || stop "Version inconnue : $VERSION (vulnerable ou corrige)"
RAPPORTS="$ICI/rapports"; mkdir -p "$RAPPORTS"

etape "Checkov (environnement Python isolé)"
if [ ! -x "$ICI/.venv/bin/checkov" ]; then
  python3 -m venv "$ICI/.venv"
  if [ -f "$ICI/checkov.lock" ]; then
    "$ICI/.venv/bin/pip" install -q -r "$ICI/checkov.lock"
  else
    alerte "Pas de checkov.lock : installation d'après requirements-scan.txt (pensez à figer la version, voir ce fichier)"
    "$ICI/.venv/bin/pip" install -q -r "$ICI/requirements-scan.txt"
  fi
fi
echo "Version : $("$ICI/.venv/bin/checkov" --version)"
"$ICI/.venv/bin/checkov" -d "$CIBLE" --framework terraform --compact --quiet \
  | tee "$RAPPORTS/checkov-$VERSION.txt" || true
"$ICI/.venv/bin/checkov" -d "$CIBLE" --framework terraform --quiet -o json \
  > "$RAPPORTS/checkov-$VERSION.json" 2>/dev/null || true

etape "Trivy (configuration IaC et secrets)"
if command -v trivy >/dev/null; then
  TV="$(trivy --version 2>/dev/null | awk '/^Version:/{print $2; exit}')"
  echo "Version : ${TV:-inconnue}"
  if [ "$TV" = "0.69.4" ]; then
    stop "Trivy v0.69.4 est la version COMPROMISE (CVE-2026-33634). Désinstallez-la et installez une version vérifiée."
  fi
  trivy config --quiet "$CIBLE" | tee "$RAPPORTS/trivy-config-$VERSION.txt" || true
  trivy fs --quiet --scanners secret "$CIBLE" | tee "$RAPPORTS/trivy-secret-$VERSION.txt" || true
else
  alerte "Trivy absent : étape ignorée (voir docs/preparation.md)"
fi

etape "Synthèse"
if command -v jq >/dev/null && [ -s "$RAPPORTS/checkov-$VERSION.json" ]; then
  jq -r 'if type=="array" then .[] else . end
         | select(.check_type=="terraform")
         | "Checkov : \(.summary.passed) contrôles réussis, \(.summary.failed) en échec"' \
     "$RAPPORTS/checkov-$VERSION.json"
fi
ok "Rapports dans atelier3/rapports/"

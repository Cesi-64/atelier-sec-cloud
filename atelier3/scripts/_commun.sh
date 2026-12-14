# Fonctions communes aux scripts de l'atelier 3 (sourcé, pas exécuté).
set -euo pipefail
ICI="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"      # .../atelier3
RACINE="$(cd "$ICI/.." && pwd)"
TRAVAIL="$ICI/.travail"                                      # dossier de travail Terraform (état local)
RG3="${RG3:-rg-inf250-a3}"
LOC="${LOC:-francecentral}"
export RACINE TRAVAIL RG3 LOC

etape() { printf '\n\033[1;34m== %s ==\033[0m\n' "$*"; }
ok()    { printf '\033[1;32m✔ %s\033[0m\n' "$*"; }
alerte(){ printf '\033[1;33m⚠ %s\033[0m\n' "$*"; }
stop()  { printf '\033[1;31m✘ %s\033[0m\n' "$*" >&2; exit 1; }

exiger_az() {
  command -v az >/dev/null || stop "Azure CLI absente"
  az account show >/dev/null 2>&1 || stop "Pas de session Azure : az login"
  [ -n "${ARM_SUBSCRIPTION_ID:-}" ] || stop "ARM_SUBSCRIPTION_ID vide : source scripts/env.sh"
}

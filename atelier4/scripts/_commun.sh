# Fonctions communes aux scripts de l'atelier 4 (sourcé, pas exécuté).
set -euo pipefail
ICI="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"      # .../atelier4
ETAT="$ICI/.etat"; mkdir -p "$ETAT"                          # noms et horodatages de la démonstration
RG4="${RG4:-rg-inf250-a4}"
LOC="${LOC:-francecentral}"
LAW="${LAW:-law-inf250-a4}"
CONTENEUR="factures"
export ETAT RG4 LOC LAW CONTENEUR

etape() { printf '\n\033[1;34m== %s ==\033[0m\n' "$*"; }
ok()    { printf '\033[1;32m✔ %s\033[0m\n' "$*"; }
alerte(){ printf '\033[1;33m⚠ %s\033[0m\n' "$*"; }
stop()  { printf '\033[1;31m✘ %s\033[0m\n' "$*" >&2; exit 1; }
maintenant() { date -u +%Y-%m-%dT%H:%M:%SZ; }

exiger_az() {
  command -v az >/dev/null || stop "Azure CLI absente"
  az account show >/dev/null 2>&1 || stop "Pas de session Azure : az login"
  [ -n "${SUB_ID:-}" ] || stop "SUB_ID vide : source scripts/env.sh"
  az config set extension.use_dynamic_install=yes_without_prompt >/dev/null 2>&1 || true
}
memo() { echo "$2" > "$ETAT/$1"; }          # memo cle valeur
lire() { cat "$ETAT/$1" 2>/dev/null || stop "Valeur $1 absente : lancez d'abord les étapes précédentes"; }
id_espace() { az monitor log-analytics workspace show -g "$RG4" -n "$LAW" --query customerId -o tsv; }
kql() { az monitor log-analytics query -w "$(id_espace)" --analytics-query "$1" -o table; }

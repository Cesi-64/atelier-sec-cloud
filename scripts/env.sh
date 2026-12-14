# À SOURCER : source scripts/env.sh
# Définit les variables communes aux démonstrations des ateliers 3 et 4.
# Rien n'est créé ici : on vérifie seulement le contexte.

export LOC="${LOC:-francecentral}"
export RG3="${RG3:-rg-inf250-a3}"
export RG4="${RG4:-rg-inf250-a4}"

if ! az account show >/dev/null 2>&1; then
  echo "Pas de session Azure. Lancez d'abord : az login" >&2
  return 1 2>/dev/null || exit 1
fi

export SUB_ID="$(az account show --query id -o tsv)"
export ARM_SUBSCRIPTION_ID="$SUB_ID"          # exigé par azurerm 4.x
export ME_ID="$(az ad signed-in-user show --query id -o tsv 2>/dev/null)"
export ME_UPN="$(az ad signed-in-user show --query userPrincipalName -o tsv 2>/dev/null)"
export MYIP="${MYIP:-$(curl -s https://api.ipify.org)}"

echo "Abonnement : $(az account show --query name -o tsv) ($SUB_ID)"
echo "Compte     : ${ME_UPN:-inconnu}"
echo "Région     : $LOC"
echo "Groupes    : atelier 3 = $RG3 · atelier 4 = $RG4"
echo "IP publique: ${MYIP:-inconnue}"

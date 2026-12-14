#!/usr/bin/env bash
# Atelier 3 · déployer une version du code dans le MÊME état Terraform.
# Usage : bash atelier3/scripts/deployer.sh vulnerable|corrige
# La version corrigée modifie EN PLACE les ressources de la version vulnérable.
source "$(dirname "$0")/_commun.sh"
VERSION="${1:-}"
[ "$VERSION" = "vulnerable" ] || [ "$VERSION" = "corrige" ] || stop "Usage : deployer.sh vulnerable|corrige"
exiger_az
command -v terraform >/dev/null || stop "Terraform absent"

etape "Préparation du dossier de travail ($VERSION)"
mkdir -p "${TRAVAIL:?}"
find "${TRAVAIL:?}" -maxdepth 1 -name '*.tf' -type f -delete
cp "$ICI/terraform/$VERSION"/*.tf "$TRAVAIL/"
ok "Fichiers copiés dans atelier3/.travail (l'état terraform.tfstate y reste)"

ARGS=(-var "location=$LOC" -var "rg_name=$RG3")

if [ "$VERSION" = "corrige" ]; then
  IPS="${IP_AUTORISEES:-${MYIP:-}}"
  [ -n "$IPS" ] || stop "Aucune IP : définissez MYIP (source scripts/env.sh) ou IP_AUTORISEES=ip1,ip2"
  LISTE="[$(echo "$IPS" | tr -d ' ' | sed 's/[^,][^,]*/"&"/g')]"
  ARGS+=(-var "ip_admin=$LISTE")
  echo "IP autorisées sur le stockage et le Key Vault : $LISTE"

  etape "Droits sur le PLAN DE DONNÉES pour l'administrateur"
  # Owner gère les ressources (plan de contrôle) mais ne lit ni blobs ni secrets
  # (plan de données). Sans clé partagée et en modèle RBAC, il faut ces rôles.
  # Key Vault Administrator plutôt que Secrets Officer : le fournisseur azurerm lit aussi
  # les contacts de certificats du coffre. Pour une application, Secrets User suffirait.
  [ -n "${ME_ID:-}" ] || stop "ME_ID vide : source scripts/env.sh"
  if az group show -n "$RG3" >/dev/null 2>&1; then
    SCOPE="$(az group show -n "$RG3" --query id -o tsv)"
    for ROLE in "Storage Blob Data Owner" "Storage Queue Data Contributor" "Key Vault Administrator"; do
      if az role assignment create --assignee-object-id "$ME_ID" --assignee-principal-type User \
           --role "$ROLE" --scope "$SCOPE" -o none 2>/dev/null; then ok "$ROLE"; else alerte "$ROLE (déjà présent ?)"; fi
    done
    echo "Attente de 90 s : propagation des attributions de rôle…"; sleep 90
  fi
fi

etape "terraform init / plan / apply"
cd "$TRAVAIL"
terraform init -upgrade -input=false >/dev/null
terraform plan -input=false "${ARGS[@]}" -out=plan.tfplan
read -r -p "Appliquer ce plan sur l'abonnement $(az account show --query name -o tsv) ? (oui/non) " R
[ "$R" = "oui" ] || stop "Abandon"
terraform apply -input=false plan.tfplan
find . -maxdepth 1 -name 'plan.tfplan' -type f -delete
terraform output

# Atelier 3 · version VULNÉRABLE · fournisseurs
terraform {
  required_version = ">= 1.9"
  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "~> 4.0"
    }
    random = {
      source  = "hashicorp/random"
      version = "~> 3.6"
    }
  }
}

# L'abonnement est lu dans ARM_SUBSCRIPTION_ID (défini par scripts/env.sh).
provider "azurerm" {
  features {
    resource_group {
      prevent_deletion_if_contains_resources = false
    }
  }
}

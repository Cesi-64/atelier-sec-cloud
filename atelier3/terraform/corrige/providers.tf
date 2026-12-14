# Atelier 3 · version CORRIGÉE · fournisseurs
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

provider "azurerm" {
  # Plan de données du stockage : authentification Entra ID, plus de clé partagée.
  storage_use_azuread = true

  features {
    resource_group {
      prevent_deletion_if_contains_resources = false
    }
    key_vault {
      # La protection contre la purge rend la purge impossible : on ne la tente pas.
      purge_soft_delete_on_destroy = false
    }
  }
}

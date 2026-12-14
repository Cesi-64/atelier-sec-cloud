# =====================================================================
# INF250 · Atelier 3 · Infrastructure Verdalis · VERSION CORRIGÉE
# Mêmes adresses de ressources que la version vulnérable : Terraform
# corrige EN PLACE ce qui a été déployé.
# =====================================================================

data "azurerm_client_config" "current" {}

resource "random_string" "suffix" {
  length  = 5
  upper   = false
  special = false
}

locals {
  suffix = random_string.suffix.result
  tags = {
    atelier = "inf250-a3"
    version = "corrige"
  }
}

resource "azurerm_resource_group" "rg" {
  name     = var.rg_name
  location = var.location
  tags     = local.tags
}

# ---------------------------------------------------------------------
# CORRECTION 1 · Compte de stockage durci
# ---------------------------------------------------------------------
resource "azurerm_storage_account" "data" {
  name                     = "stinf250${local.suffix}"
  resource_group_name      = azurerm_resource_group.rg.name
  location                 = azurerm_resource_group.rg.location
  account_tier             = "Standard"
  account_replication_type = "LRS"

  min_tls_version                 = "TLS1_2"
  https_traffic_only_enabled      = true
  allow_nested_items_to_be_public = false # aucun conteneur public possible
  shared_access_key_enabled       = false # accès par Entra ID uniquement

  # Accès réseau : pare-feu du compte, seules les IP de l'admin passent.
  # En production : public_network_access_enabled = false + Private Endpoint.
  public_network_access_enabled = true
  network_rules {
    default_action = "Deny"
    ip_rules       = var.ip_admin
    bypass         = ["AzureServices"]
  }

  # Préparation du PRA (atelier 4) : versions et suppression réversible
  blob_properties {
    versioning_enabled = true
    delete_retention_policy {
      days = 7
    }
    container_delete_retention_policy {
      days = 7
    }
  }

  tags = local.tags
}

# ---------------------------------------------------------------------
# CORRECTION 2 · Conteneur privé
# ---------------------------------------------------------------------
resource "azurerm_storage_container" "exports" {
  name                  = "exports"
  storage_account_id    = azurerm_storage_account.data.id
  container_access_type = "private"
}

# ---------------------------------------------------------------------
# CORRECTION 3 · Plus de SSH depuis Internet
# L'administration passe par Azure Bastion (non déployé ici : coût horaire).
# ---------------------------------------------------------------------
resource "azurerm_virtual_network" "vnet" {
  name                = "vnet-verdalis"
  resource_group_name = azurerm_resource_group.rg.name
  location            = azurerm_resource_group.rg.location
  address_space       = ["10.50.0.0/16"]
  tags                = local.tags
}

resource "azurerm_subnet" "app" {
  name                 = "snet-app"
  resource_group_name  = azurerm_resource_group.rg.name
  virtual_network_name = azurerm_virtual_network.vnet.name
  address_prefixes     = ["10.50.1.0/24"]
}

resource "azurerm_network_security_group" "app" {
  name                = "nsg-app"
  resource_group_name = azurerm_resource_group.rg.name
  location            = azurerm_resource_group.rg.location
  tags                = local.tags
  # Aucune règle entrante ajoutée : seules les règles par défaut s'appliquent
  # (trafic interne au VNet autorisé, tout le reste refusé).
}

resource "azurerm_subnet_network_security_group_association" "app" {
  subnet_id                 = azurerm_subnet.app.id
  network_security_group_id = azurerm_network_security_group.app.id
}

# ---------------------------------------------------------------------
# CORRECTION 4 · Key Vault protégé, secret généré et jamais écrit dans le code
# ---------------------------------------------------------------------
resource "azurerm_key_vault" "kv" {
  name                = "kv-inf250-${local.suffix}"
  resource_group_name = azurerm_resource_group.rg.name
  location            = azurerm_resource_group.rg.location
  tenant_id           = data.azurerm_client_config.current.tenant_id
  sku_name            = "standard"

  soft_delete_retention_days    = 7
  purge_protection_enabled      = true # IRRÉVERSIBLE : le coffre ne pourra plus être purgé
  public_network_access_enabled = true
  enable_rbac_authorization     = true # modèle Azure RBAC (défaut des nouveaux coffres depuis l'API 2026-02-01)

  network_acls {
    default_action = "Deny"
    bypass         = "AzureServices"
    ip_rules       = var.ip_admin
  }

  tags = local.tags
}

resource "random_password" "sql" {
  length  = 24
  special = true
}

resource "azurerm_key_vault_secret" "sql" {
  name            = "sql-admin-password"
  value           = random_password.sql.result # n'apparaît pas dans le code (mais bien dans le fichier d'état)
  key_vault_id    = azurerm_key_vault.kv.id
  content_type    = "password"
  expiration_date = var.secret_expiration
}

# ---------------------------------------------------------------------
# CORRECTION 5 · Journalisation vers Log Analytics
# ---------------------------------------------------------------------
resource "azurerm_log_analytics_workspace" "law" {
  name                = "law-inf250-a3"
  resource_group_name = azurerm_resource_group.rg.name
  location            = azurerm_resource_group.rg.location
  sku                 = "PerGB2018"
  retention_in_days   = 30
  tags                = local.tags
}

resource "azurerm_monitor_diagnostic_setting" "kv" {
  name                       = "diag-kv"
  target_resource_id         = azurerm_key_vault.kv.id
  log_analytics_workspace_id = azurerm_log_analytics_workspace.law.id

  enabled_log {
    category_group = "audit"
  }
}

resource "azurerm_monitor_diagnostic_setting" "blob" {
  name                       = "diag-blob"
  target_resource_id         = "${azurerm_storage_account.data.id}/blobServices/default"
  log_analytics_workspace_id = azurerm_log_analytics_workspace.law.id

  enabled_log {
    category = "StorageRead"
  }
  enabled_log {
    category = "StorageWrite"
  }
  enabled_log {
    category = "StorageDelete"
  }
}

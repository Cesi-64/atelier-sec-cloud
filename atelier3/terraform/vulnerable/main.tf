# =====================================================================
# INF250 · Atelier 3 · Infrastructure Verdalis · VERSION VULNÉRABLE
# Ce code contient VOLONTAIREMENT des erreurs de sécurité.
# Ne jamais le réutiliser en dehors de la démonstration.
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
    version = "vulnerable"
  }
}

resource "azurerm_resource_group" "rg" {
  name     = var.rg_name
  location = var.location
  tags     = local.tags
}

# ---------------------------------------------------------------------
# ERREUR 1 · Compte de stockage permissif
# ---------------------------------------------------------------------
resource "azurerm_storage_account" "data" {
  name                     = "stinf250${local.suffix}"
  resource_group_name      = azurerm_resource_group.rg.name
  location                 = azurerm_resource_group.rg.location
  account_tier             = "Standard"
  account_replication_type = "LRS"

  min_tls_version                 = var.min_tls # TLS obsolète
  https_traffic_only_enabled      = false       # HTTP en clair accepté
  allow_nested_items_to_be_public = true        # conteneurs publics possibles
  shared_access_key_enabled       = true        # clés partagées actives
  public_network_access_enabled   = true        # joignable depuis tout Internet

  tags = local.tags
}

# ---------------------------------------------------------------------
# ERREUR 2 · Conteneur en lecture anonyme
# ---------------------------------------------------------------------
resource "azurerm_storage_container" "exports" {
  name                  = "exports"
  storage_account_id    = azurerm_storage_account.data.id
  container_access_type = "blob" # tout le monde peut lire les fichiers
}

# ---------------------------------------------------------------------
# ERREUR 3 · Réseau : SSH ouvert à tout Internet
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

  security_rule {
    name                       = "Allow-SSH-Internet"
    priority                   = 100
    direction                  = "Inbound"
    access                     = "Allow"
    protocol                   = "Tcp"
    source_port_range          = "*"
    destination_port_range     = "22"
    source_address_prefix      = "*" # tout Internet
    destination_address_prefix = "*"
  }
}

resource "azurerm_subnet_network_security_group_association" "app" {
  subnet_id                 = azurerm_subnet.app.id
  network_security_group_id = azurerm_network_security_group.app.id
}

# ---------------------------------------------------------------------
# ERREUR 4 · Key Vault fragile, secret écrit en clair dans le code
# ---------------------------------------------------------------------
resource "azurerm_key_vault" "kv" {
  name                = "kv-inf250-${local.suffix}"
  resource_group_name = azurerm_resource_group.rg.name
  location            = azurerm_resource_group.rg.location
  tenant_id           = data.azurerm_client_config.current.tenant_id
  sku_name            = "standard"

  soft_delete_retention_days    = 7
  purge_protection_enabled      = false # un admin compromis peut tout purger
  public_network_access_enabled = true  # joignable depuis tout Internet
  enable_rbac_authorization     = false # ancien modèle : stratégies d'accès

  access_policy {
    tenant_id          = data.azurerm_client_config.current.tenant_id
    object_id          = data.azurerm_client_config.current.object_id
    secret_permissions = ["Get", "List", "Set", "Delete", "Purge", "Recover"]
  }

  tags = local.tags
}

resource "azurerm_key_vault_secret" "sql" {
  name         = "sql-admin-password"
  value        = "Verdalis-Sql-2026!" # secret en clair dans le dépôt Git
  key_vault_id = azurerm_key_vault.kv.id
  # pas de date d'expiration, pas de type de contenu
}

# ---------------------------------------------------------------------
# ERREUR 5 · Aucune journalisation
# Ni espace Log Analytics, ni paramètre de diagnostic : en cas
# d'incident, impossible de savoir qui a lu ou supprimé quoi.
# ---------------------------------------------------------------------

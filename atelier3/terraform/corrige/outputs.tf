output "storage_account" {
  value = azurerm_storage_account.data.name
}

output "key_vault" {
  value = azurerm_key_vault.kv.name
}

output "url_publique_exemple" {
  description = "Même URL : elle doit maintenant être refusée"
  value       = "https://${azurerm_storage_account.data.name}.blob.core.windows.net/exports/tarifs-2026.csv"
}

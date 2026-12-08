output "key_vault_id" { value = azurerm_key_vault.this.id }
output "key_vault_uri" { value = azurerm_key_vault.this.vault_uri }
output "key_vault_name" { value = azurerm_key_vault.this.name }
output "sql_connection_secret_id" { value = azurerm_key_vault_secret.sql_connection_string.id }

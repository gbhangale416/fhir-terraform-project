output "virtual_network_id" { value = azurerm_virtual_network.this.id }
output "app_integration_subnet_id" { value = azurerm_subnet.app_integration.id }
output "private_endpoint_subnet_id" { value = azurerm_subnet.private_endpoints.id }
output "sql_private_dns_zone_id" { value = azurerm_private_dns_zone.sql.id }
output "key_vault_private_dns_zone_id" { value = azurerm_private_dns_zone.key_vault.id }
output "app_private_dns_zone_id" { value = azurerm_private_dns_zone.app_service.id }

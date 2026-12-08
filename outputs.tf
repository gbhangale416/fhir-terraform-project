output "resource_group_name" {
  value = azurerm_resource_group.this.name
}

output "fhir_app_name" {
  value = module.app_service.app_name
}

output "fhir_app_default_hostname" {
  value = module.app_service.default_hostname
}
}

output "fhir_metadata_url_private" {
  description = "Use from a client connected to the VNet or peered network with the private DNS zone linked."
  value       = "https://${module.app_service.default_hostname}/metadata"
}

output "sql_server_fqdn" {
  value = module.sql_database.sql_server_fqdn
}

output "sql_database_name" {
  value = module.sql_database.sql_database_name
}

output "key_vault_uri" {
  value = module.key_vault.key_vault_uri
}

output "virtual_network_id" {
  value = module.networking.virtual_network_id
}

output "application_insights_name" {
  value = module.monitoring.application_insights_name
}

output "sql_user_assigned_identity_client_id" {
  value     = module.sql_database.sql_identity_client_id
  sensitive = true
}

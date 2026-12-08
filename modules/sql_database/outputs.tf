output "sql_server_id" { value = azurerm_mssql_server.this.id }
output "sql_server_fqdn" { value = azurerm_mssql_server.this.fully_qualified_domain_name }
output "sql_database_name" { value = azurerm_mssql_database.this.name }
output "sql_identity_id" { value = azurerm_user_assigned_identity.fhir_sql.id }
output "sql_identity_client_id" { value = azurerm_user_assigned_identity.fhir_sql.client_id }
output "sql_identity_principal_id" { value = azurerm_user_assigned_identity.fhir_sql.principal_id }

output "application_insights_connection_string" {
  value     = azurerm_application_insights.this.connection_string
  sensitive = true
}
output "application_insights_name" { value = azurerm_application_insights.this.name }
output "log_analytics_workspace_id" { value = azurerm_log_analytics_workspace.this.id }

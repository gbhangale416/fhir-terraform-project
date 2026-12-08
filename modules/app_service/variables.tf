variable "resource_group_name" { type = string }
variable "location" { type = string }
variable "app_service_plan_name" { type = string }
variable "app_service_sku_name" { type = string }
variable "app_service_instance_count" { type = number }
variable "fhir_service_name" { type = string }
variable "fhir_version" { type = string }
variable "fhir_image_tag" { type = string }
variable "fhir_authentication_authority" { type = string }
variable "fhir_authentication_audience" { type = string }
variable "additional_fhir_app_settings" { type = map(string) }
variable "sql_server_resource_id" { type = string }
variable "sql_identity_id" { type = string }
variable "sql_identity_client_id" { type = string }
variable "key_vault_uri" { type = string }
variable "app_integration_subnet_id" { type = string }
variable "private_endpoint_enabled" { type = bool }
variable "private_endpoint_subnet_id" { type = string }
variable "app_private_dns_zone_id" { type = string }
variable "application_insights_connection_string" {
  type      = string
  sensitive = true
}
variable "tags" { type = map(string) }

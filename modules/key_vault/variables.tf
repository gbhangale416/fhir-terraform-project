variable "resource_group_name" { type = string }
variable "location" { type = string }
variable "key_vault_name" { type = string }
variable "tenant_id" { type = string }
variable "terraform_runner_object_id" { type = string }
variable "terraform_runner_ip" {
  type     = string
  default  = null
  nullable = true
}
variable "public_network_access_enabled" { type = bool }
variable "app_sql_identity_principal_id" { type = string }
variable "sql_server_fqdn" { type = string }
variable "sql_database_name" { type = string }
variable "sql_identity_client_id" { type = string }
variable "private_endpoint_enabled" { type = bool }
variable "private_endpoint_subnet_id" { type = string }
variable "key_vault_private_dns_zone_id" { type = string }
variable "tags" { type = map(string) }

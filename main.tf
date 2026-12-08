locals {
  effective_tenant_id = coalesce(var.tenant_id, data.azurerm_client_config.current.tenant_id)
  common_tags = merge({
    Environment = var.environment
    Application = "Microsoft-Open-Source-FHIR-Server"
    ManagedBy   = "Terraform"
  }, var.tags)
}

resource "azurerm_resource_group" "this" {
  name     = var.resource_group_name
  location = var.location
  tags     = local.common_tags
}

module "networking" {
  source = "./modules/networking"

  resource_group_name               = azurerm_resource_group.this.name
  location                          = azurerm_resource_group.this.location
  virtual_network_name              = var.virtual_network_name
  virtual_network_address_space     = var.virtual_network_address_space
  app_integration_subnet_name       = var.app_integration_subnet_name
  app_integration_subnet_prefixes   = var.app_integration_subnet_prefixes
  private_endpoint_subnet_name     = var.private_endpoint_subnet_name
  private_endpoint_subnet_prefixes = var.private_endpoint_subnet_prefixes
  tags                              = local.common_tags
}

module "sql_database" {
  source = "./modules/sql_database"

  resource_group_name             = azurerm_resource_group.this.name
  location                        = azurerm_resource_group.this.location
  sql_server_name                 = var.sql_server_name
  sql_database_name               = var.sql_database_name
  sql_database_sku_name           = var.sql_database_sku_name
  sql_database_min_capacity       = var.sql_database_min_capacity
  sql_database_auto_pause_delay   = var.sql_database_auto_pause_delay_minutes
  sql_database_max_size_gb        = var.sql_database_max_size_gb
  tenant_id                       = local.effective_tenant_id
  private_endpoint_enabled        = var.enable_private_endpoints
  private_endpoint_subnet_id      = module.networking.private_endpoint_subnet_id
  sql_private_dns_zone_id         = module.networking.sql_private_dns_zone_id
  tags                            = local.common_tags
}

module "monitoring" {
  source = "./modules/monitoring"

  resource_group_name          = azurerm_resource_group.this.name
  location                     = azurerm_resource_group.this.location
  log_analytics_workspace_name = var.log_analytics_workspace_name
  application_insights_name    = var.application_insights_name
  log_retention_days           = var.log_retention_days
  tags                         = local.common_tags
}

module "key_vault" {
  source = "./modules/key_vault"

  resource_group_name          = azurerm_resource_group.this.name
  location                     = azurerm_resource_group.this.location
  key_vault_name               = var.key_vault_name
  tenant_id                    = local.effective_tenant_id
  terraform_runner_object_id   = data.azurerm_client_config.current.object_id
  terraform_runner_ip          = var.terraform_runner_ip
  public_network_access_enabled = var.key_vault_public_network_access_enabled
  app_sql_identity_principal_id = module.sql_database.sql_identity_principal_id
  sql_server_fqdn              = module.sql_database.sql_server_fqdn
  sql_database_name            = module.sql_database.sql_database_name
  sql_identity_client_id       = module.sql_database.sql_identity_client_id
  private_endpoint_enabled     = var.enable_private_endpoints
  private_endpoint_subnet_id   = module.networking.private_endpoint_subnet_id
  key_vault_private_dns_zone_id = module.networking.key_vault_private_dns_zone_id
  tags                         = local.common_tags
}

module "app_service" {
  source = "./modules/app_service"

  resource_group_name            = azurerm_resource_group.this.name
  location                       = azurerm_resource_group.this.location
  app_service_plan_name           = var.app_service_plan_name
  app_service_sku_name            = var.app_service_sku_name
  app_service_instance_count      = var.app_service_instance_count
  fhir_service_name               = var.fhir_service_name
  fhir_version                    = var.fhir_version
  fhir_image_tag                  = var.fhir_image_tag
  fhir_authentication_authority   = var.fhir_authentication_authority
  fhir_authentication_audience    = var.fhir_authentication_audience
  additional_fhir_app_settings    = var.additional_fhir_app_settings
  sql_server_resource_id          = module.sql_database.sql_server_id
  sql_identity_id                 = module.sql_database.sql_identity_id
  sql_identity_client_id          = module.sql_database.sql_identity_client_id
  key_vault_uri                   = module.key_vault.key_vault_uri
  app_integration_subnet_id       = module.networking.app_integration_subnet_id
  private_endpoint_enabled        = var.enable_private_endpoints
  private_endpoint_subnet_id      = module.networking.private_endpoint_subnet_id
  app_private_dns_zone_id         = module.networking.app_private_dns_zone_id
  application_insights_connection_string = module.monitoring.application_insights_connection_string
  tags                            = local.common_tags

  depends_on = [module.key_vault]
}

locals {
  authentication_enabled = var.fhir_authentication_authority != "" && var.fhir_authentication_audience != ""
  image_repository       = "${lower(var.fhir_version)}-fhir-server"

  base_app_settings = {
    AZURE_CLIENT_ID                                      = var.sql_identity_client_id
    KeyVault__Endpoint                                   = var.key_vault_uri
    DataStore                                             = "SqlServer"
    SqlServer__Initialize                                 = "true"
    SqlServer__SchemaOptions__AutomaticUpdatesEnabled    = "true"
    FhirServer__ResourceManager__DataStoreResourceId     = var.sql_server_resource_id
    FhirServer__Security__Enabled                        = tostring(local.authentication_enabled)
    FhirServer__Security__Authentication__Authority      = var.fhir_authentication_authority
    FhirServer__Security__Authentication__Audience       = var.fhir_authentication_audience
    TaskHosting__Enabled                                  = "true"
    TaskHosting__MaxRunningTaskCount                     = "1"
    Telemetry__Provider                                  = "ApplicationInsights"
    Telemetry__ConnectionString                          = var.application_insights_connection_string
    APPLICATIONINSIGHTS_CONNECTION_STRING               = var.application_insights_connection_string
    WEBSITE_WARMUP_PATH                                  = "/health/check"
    WEBSITE_WARMUP_STATUSES                              = "200"
    WEBSITES_CONTAINER_START_TIME_LIMIT                  = "600"
    WEBSITES_PORT                                        = "8080"
    WEBSITES_ENABLE_APP_SERVICE_STORAGE                  = "true"
  }
}

resource "azurerm_service_plan" "this" {
  name                = var.app_service_plan_name
  resource_group_name = var.resource_group_name
  location            = var.location
  os_type             = "Linux"
  sku_name            = var.app_service_sku_name
  worker_count        = var.app_service_instance_count
  tags                = var.tags
}

resource "azurerm_linux_web_app" "this" {
  name                = var.fhir_service_name
  resource_group_name = var.resource_group_name
  location            = var.location
  service_plan_id     = azurerm_service_plan.this.id
  https_only          = true

  public_network_access_enabled = !var.private_endpoint_enabled
  virtual_network_subnet_id     = var.app_integration_subnet_id

  identity {
    type         = "SystemAssigned, UserAssigned"
    identity_ids = [var.sql_identity_id]
  }

  site_config {
    always_on           = true
    ftps_state          = "Disabled"
    minimum_tls_version = "1.2"
    health_check_path   = "/health/check"
    app_command_line    = "azure-fhir-api"

    application_stack {
      docker_image_name   = "${local.image_repository}:${var.fhir_image_tag}"
      docker_registry_url = "https://mcr.microsoft.com"
    }
  }

  app_settings = merge(local.base_app_settings, var.additional_fhir_app_settings)
  tags         = var.tags

  depends_on = [azurerm_service_plan.this]
}

resource "azurerm_private_endpoint" "app_service" {
  count               = var.private_endpoint_enabled ? 1 : 0
  name                = "pe-${var.fhir_service_name}"
  location            = var.location
  resource_group_name = var.resource_group_name
  subnet_id           = var.private_endpoint_subnet_id

  private_service_connection {
    name                           = "psc-${var.fhir_service_name}"
    private_connection_resource_id = azurerm_linux_web_app.this.id
    subresource_names              = ["sites"]
    is_manual_connection           = false
  }


  private_dns_zone_group {
    name                 = "default"
    private_dns_zone_ids = [var.app_private_dns_zone_id]
  }

  tags = var.tags
}


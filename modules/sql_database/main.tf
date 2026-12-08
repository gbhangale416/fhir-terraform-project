resource "azurerm_user_assigned_identity" "fhir_sql" {
  name                = "${var.sql_server_name}-uami"
  location            = var.location
  resource_group_name = var.resource_group_name
  tags                = var.tags
}

resource "azurerm_mssql_server" "this" {
  name                          = var.sql_server_name
  resource_group_name           = var.resource_group_name
  location                      = var.location
  version                       = "12.0"
  minimum_tls_version           = "1.2"
  public_network_access_enabled = !var.private_endpoint_enabled

  identity {
    type         = "UserAssigned"
    identity_ids = [azurerm_user_assigned_identity.fhir_sql.id]
  }

  primary_user_assigned_identity_id = azurerm_user_assigned_identity.fhir_sql.id

  azuread_administrator {
    login_username              = azurerm_user_assigned_identity.fhir_sql.name
    object_id                   = azurerm_user_assigned_identity.fhir_sql.principal_id
    tenant_id                   = var.tenant_id
    azuread_authentication_only = true
  }

  tags = var.tags
}

resource "azurerm_mssql_database" "this" {
  name                        = var.sql_database_name
  server_id                   = azurerm_mssql_server.this.id
  sku_name                    = var.sql_database_sku_name
  max_size_gb                 = var.sql_database_max_size_gb
  min_capacity                = var.sql_database_min_capacity
  auto_pause_delay_in_minutes = var.sql_database_auto_pause_delay
  zone_redundant              = false
  read_scale                  = false
  collation                   = "SQL_Latin1_General_CP1_CI_AS"
  tags                        = var.tags
}

resource "azurerm_private_endpoint" "sql" {
  count               = var.private_endpoint_enabled ? 1 : 0
  name                = "pe-${var.sql_server_name}"
  location            = var.location
  resource_group_name = var.resource_group_name
  subnet_id           = var.private_endpoint_subnet_id

  private_service_connection {
    name                           = "psc-${var.sql_server_name}"
    private_connection_resource_id = azurerm_mssql_server.this.id
    subresource_names              = ["sqlServer"]
    is_manual_connection           = false
  }


  private_dns_zone_group {
    name                 = "default"
    private_dns_zone_ids = [var.sql_private_dns_zone_id]
  }

  tags = var.tags
}


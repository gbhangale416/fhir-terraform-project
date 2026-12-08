resource "azurerm_key_vault" "this" {
  name                          = var.key_vault_name
  location                      = var.location
  resource_group_name           = var.resource_group_name
  tenant_id                     = var.tenant_id
  sku_name                      = "standard"
  soft_delete_retention_days    = 7
  purge_protection_enabled      = false
  enable_rbac_authorization     = true
  public_network_access_enabled = var.public_network_access_enabled

  network_acls {
    bypass         = "AzureServices"
    default_action = "Deny"
    ip_rules       = var.terraform_runner_ip == null || var.terraform_runner_ip == "" ? [] : [var.terraform_runner_ip]
  }

  tags = var.tags
}

# The same UAMI is attached to App Service and is used explicitly for SQL and Key Vault access.
resource "azurerm_role_assignment" "fhir_identity_secrets_user" {
  scope                = azurerm_key_vault.this.id
  role_definition_name = "Key Vault Secrets User"
  principal_id         = var.app_sql_identity_principal_id
  principal_type       = "ServicePrincipal"
}

# The Terraform execution identity needs this role to create/update the SQL connection secret.
resource "azurerm_role_assignment" "terraform_runner_secrets_officer" {
  scope                = azurerm_key_vault.this.id
  role_definition_name = "Key Vault Secrets Officer"
  principal_id         = var.terraform_runner_object_id
}

locals {
  sql_connection_string = "Server=tcp:${var.sql_server_fqdn},1433;Initial Catalog=${var.sql_database_name};Persist Security Info=False;Authentication=ActiveDirectoryMSI;MultipleActiveResultSets=False;Encrypt=True;TrustServerCertificate=False;Connection Timeout=30;User Id=${var.sql_identity_client_id};"
}

resource "azurerm_key_vault_secret" "sql_connection_string" {
  name         = "SqlServer--ConnectionString"
  value        = local.sql_connection_string
  key_vault_id = azurerm_key_vault.this.id
  content_type = "FHIR Server SQL connection string using a user-assigned managed identity"

  depends_on = [
    azurerm_role_assignment.terraform_runner_secrets_officer,
    azurerm_role_assignment.fhir_identity_secrets_user
  ]
}

resource "azurerm_private_endpoint" "key_vault" {
  count               = var.private_endpoint_enabled ? 1 : 0
  name                = "pe-${var.key_vault_name}"
  location            = var.location
  resource_group_name = var.resource_group_name
  subnet_id           = var.private_endpoint_subnet_id

  private_service_connection {
    name                           = "psc-${var.key_vault_name}"
    private_connection_resource_id = azurerm_key_vault.this.id
    subresource_names              = ["vault"]
    is_manual_connection           = false
  }


  private_dns_zone_group {
    name                 = "default"
    private_dns_zone_ids = [var.key_vault_private_dns_zone_id]
  }

  tags = var.tags
}


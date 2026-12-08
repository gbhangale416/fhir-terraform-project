variable "subscription_id" {
  description = "Azure subscription ID. If null, AzureRM uses the active Azure CLI / environment context."
  type        = string
  default     = null
  nullable    = true
}

variable "tenant_id" {
  description = "Microsoft Entra tenant ID. Defaults to the tenant used by the current AzureRM provider session."
  type        = string
  default     = null
  nullable    = true
}

variable "resource_group_name" {
  description = "Resource group for the self-hosted FHIR deployment."
  type        = string
  default     = "rg-fhir-poc-westus2"
}

variable "location" {
  description = "Azure region for the deployment."
  type        = string
  default     = "West US 2"
}

variable "environment" {
  description = "Environment tag."
  type        = string
  default     = "poc"
}

variable "fhir_service_name" {
  description = "Globally unique Linux App Service name; lowercase letters, numbers and hyphens."
  type        = string
  default     = "fhir-poc-westus2-001"
}

variable "app_service_plan_name" {
  description = "Linux App Service Plan name."
  type        = string
  default     = "asp-fhir-poc-westus2"
}

variable "app_service_sku_name" {
  description = "Linux App Service Plan SKU. B3 is used as a POC baseline; verify regional quota."
  type        = string
  default     = "B3"
}

variable "app_service_instance_count" {
  description = "Number of App Service workers."
  type        = number
  default     = 1
}

variable "fhir_version" {
  description = "FHIR image version directory. The Microsoft image repository is named <version-lower>-fhir-server."
  type        = string
  default     = "R4"
  validation {
    condition     = contains(["R4", "R4B", "R5", "Stu3"], var.fhir_version)
    error_message = "fhir_version must be R4, R4B, R5 or Stu3."
  }
}

variable "fhir_image_tag" {
  description = "Container image tag. Use a tested, immutable release tag for repeatable deployments; latest is convenient for initial POC only."
  type        = string
  default     = "latest"
}

variable "sql_server_name" {
  description = "Globally unique Azure SQL logical server name."
  type        = string
  default     = "sql-fhir-poc-001"
}

variable "sql_database_name" {
  description = "FHIR SQL database name."
  type        = string
  default     = "FHIRR4"
}

variable "sql_database_sku_name" {
  description = "Azure SQL Database SKU. GP_S_Gen5_1 is General Purpose Serverless, 1 vCore maximum."
  type        = string
  default     = "GP_S_Gen5_1"
}

variable "sql_database_min_capacity" {
  description = "Minimum serverless vCore capacity."
  type        = number
  default     = 0.5
}

variable "sql_database_auto_pause_delay_minutes" {
  description = "Minutes of inactivity before auto-pause. Set -1 to disable auto-pause."
  type        = number
  default     = 60
}

variable "sql_database_max_size_gb" {
  description = "Maximum database size in GB. 128 GB allows headroom above the 100 GB planning target."
  type        = number
  default     = 128
}

variable "key_vault_name" {
  description = "Globally unique Key Vault name; 3-24 characters, alphanumeric and hyphens."
  type        = string
  default     = "kv-fhir-poc-001"
}

variable "terraform_runner_ip" {
  description = "Public IPv4 CIDR allowed to access Key Vault during Terraform deployment, e.g. 203.0.113.10/32. Use null when Terraform runs from the connected VNet."
  type        = string
  default     = null
  nullable    = true
}

variable "key_vault_public_network_access_enabled" {
  description = "Keep true for bootstrap from a public Terraform runner; network ACLs still deny all except configured IPs. Set false when Terraform runs through the private endpoint."
  type        = bool
  default     = true
}

variable "virtual_network_name" {
  description = "Virtual network name."
  type        = string
  default     = "vnet-fhir-poc"
}

variable "virtual_network_address_space" {
  description = "VNet address space."
  type        = list(string)
  default     = ["10.10.0.0/16"]
}

variable "app_integration_subnet_name" {
  description = "Dedicated subnet for App Service regional VNet integration."
  type        = string
  default     = "snet-appservice-integration"
}

variable "app_integration_subnet_prefixes" {
  type    = list(string)
  default = ["10.10.1.0/24"]
}

variable "private_endpoint_subnet_name" {
  description = "Subnet for private endpoints."
  type        = string
  default     = "snet-private-endpoints"
}

variable "private_endpoint_subnet_prefixes" {
  type    = list(string)
  default = ["10.10.2.0/24"]
}

variable "enable_private_endpoints" {
  description = "Create private endpoints for SQL, Key Vault and App Service and disable public ingress to those services (Key Vault public access is controlled separately for bootstrap)."
  type        = bool
  default     = true
}

variable "fhir_authentication_authority" {
  description = "Entra authority URL, e.g. https://login.microsoftonline.com/<tenant-id>. Leave empty only for an isolated private POC."
  type        = string
  default     = ""
}

variable "fhir_authentication_audience" {
  description = "Expected JWT audience configured for the FHIR API. Must match the token's aud claim. Leave empty only for an isolated private POC."
  type        = string
  default     = ""
}

variable "additional_fhir_app_settings" {
  description = "Additional FHIR Server app settings. Keys and values must be strings."
  type        = map(string)
  default     = {}
}

variable "log_analytics_workspace_name" {
  description = "Log Analytics workspace name."
  type        = string
  default     = "law-fhir-poc-westus2"
}

variable "application_insights_name" {
  description = "Application Insights component name."
  type        = string
  default     = "appi-fhir-poc-westus2"
}

variable "log_retention_days" {
  description = "Log Analytics retention in days."
  type        = number
  default     = 30
}

variable "tags" {
  description = "Additional Azure resource tags."
  type        = map(string)
  default     = {}
}

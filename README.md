# Microsoft Open Source FHIR Server on Azure - Terraform

This project deploys the Microsoft open-source FHIR Server Docker image to Linux Azure App Service, backed by Azure SQL Database Serverless. It also provisions a VNet, private endpoints and private DNS for App Service, SQL and Key Vault, a user-assigned managed identity, Key Vault, Log Analytics and Application Insights.

> **Important:** This is a Terraform-native implementation inspired by Microsoft's `samples/templates/default-azuredeploy-docker.json`; it is not a byte-for-byte translation of every optional ARM-template feature. Import/export, `$convert-data`, `$reindex`, Cosmos DB and Network Security Perimeter resources are not included. Add these as separate modules when needed.
>
> **FHIR SQL compatibility:** Microsoft notes that recent FHIR SQL schema versions use SQL Server's native `vector` type and require Azure SQL Database or SQL Server 2025+. Do not substitute an older SQL Server engine. See https://github.com/microsoft/fhir-server/blob/main/samples/docker/README.md.

## 1. Prerequisites

- Terraform CLI 1.6 or later.
- Azure CLI.
- Azure subscription with quota for the selected App Service Plan and SQL Serverless SKU in West US 2.
- Permissions to create resource groups, App Service, SQL, Key Vault, VNet/private endpoints, Log Analytics, Application Insights and role assignments.
- The deploying identity must be able to create role assignments (Owner, or an appropriate combination including Role Based Access Control Administrator/User Access Administrator).
- A globally unique App Service name, SQL logical server name and Key Vault name.

The code uses AzureRM provider 4.x and Azure CLI authentication. It does not require a client secret in Terraform.

## 2. Configure names and values

Copy the example variables file:

```bash
cp terraform.tfvars.example terraform.tfvars
```

Edit `terraform.tfvars`:

- Set `subscription_id` to your subscription ID, or remove it after running `az account set`.
- Change `fhir_service_name`, `sql_server_name` and `key_vault_name` if those names are already taken.
- Set `terraform_runner_ip` to the public IP/CIDR of the machine running Terraform (for example `x.x.x.x/32`). Key Vault public access is restricted by network ACL to this IP while Terraform creates the SQL connection secret. If Terraform runs on a VM/agent connected to the VNet, set `terraform_runner_ip = null` and use the private DNS/network path.
- For secured API access, set both `fhir_authentication_authority` and `fhir_authentication_audience` to values matching your Entra application registration and the access token's `aud` claim. If both are empty, the FHIR server authentication setting is false. Keep the service private in that mode; do not expose an unauthenticated FHIR API to the internet.

The example uses a 1-vCore General Purpose Serverless database (`GP_S_Gen5_1`), 0.5 vCore minimum and a 60-minute auto-pause. The database maximum size is 128 GB to allow overhead around a 100 GB planning target. A 1-vCore POC setting is not a performance sizing guarantee for 100 million records.

## 3. Login and select subscription

```bash
az login
az account set --subscription "<SUBSCRIPTION_ID>"
az account show --output table
```

For an Azure DevOps service principal or workload identity, configure the standard `ARM_*` environment variables supported by AzureRM 4.x, or use an authenticated self-hosted agent. Do not put credentials in `.tf` or `.tfvars` files.

## 4. Initialize and validate

Run from the project root:

```bash
terraform init
terraform fmt -recursive
terraform validate
```

## 5. Plan and deploy

```bash
terraform plan -out fhir-poc.tfplan
terraform apply fhir-poc.tfplan
```

The deployment creates:

- Resource group.
- Linux App Service Plan and FHIR App Service using `mcr.microsoft.com/healthcareapis/r4-fhir-server:<tag>` (repository name changes with the selected FHIR version).
- User-assigned managed identity attached to the SQL server and App Service.
- Azure SQL logical server with Entra-only authentication and Azure SQL Serverless database.
- Key Vault with the `SqlServer--ConnectionString` secret; the connection string uses `Authentication=ActiveDirectoryMSI` and the user-assigned identity client ID.
- VNet, delegated App Service integration subnet, private endpoint subnet, private DNS zones and VNet links.
- SQL, Key Vault and App Service private endpoints.
- Log Analytics and Application Insights.

## 6. Key Vault bootstrap access

The Key Vault has `default_action = Deny`. The `terraform_runner_ip` value is added as an allowed IP so the Terraform process can write the SQL connection secret. If the role assignment or secret operation returns 403:

1. Confirm the current Terraform identity has permission to create role assignments.
2. Confirm it has Key Vault Secrets Officer at the vault scope (the configuration creates this assignment).
3. Allow a few minutes for RBAC propagation and retry `terraform apply`.
4. Confirm the runner's outbound public IP matches `terraform_runner_ip`.

For a fully private operations model, run Terraform from a VNet-connected self-hosted agent, set `terraform_runner_ip = null`, and set `key_vault_public_network_access_enabled = false` after confirming private DNS resolution from that agent.

## 7. Verify deployment

The App Service is configured with a health check at `/health/check` and container port 8080. Because the App Service private endpoint is enabled and public network access is disabled, run the tests from a VM or client connected to the VNet (or a peered VNet with the private DNS zones linked):

```bash
nslookup <fhir_service_name>.azurewebsites.net
curl -i https://<fhir_service_name>.azurewebsites.net/health/check
curl -i -H "Accept: application/fhir+json" https://<fhir_service_name>.azurewebsites.net/metadata
```

If FHIR authentication is enabled, obtain a token for the configured audience and add `Authorization: Bearer <token>` to the API request. Then test a patient create/read/search operation using Postman or curl.

Check container startup and application logs under App Service -> Monitoring -> Log stream. Check Application Insights for requests, dependencies and exceptions.

## 8. Private DNS and connectivity

The project creates and links these private DNS zones to the VNet:

- `privatelink.database.windows.net`
- `privatelink.vaultcore.azure.net`
- `privatelink.azurewebsites.net`

Ensure your client network uses DNS that can resolve the linked Azure Private DNS zones (for on-premises access, configure Azure DNS Private Resolver or conditional forwarding). App Service regional VNet integration is outbound connectivity; the App Service private endpoint is inbound connectivity. They solve different networking directions.

## 9. Important SQL/FHIR notes

- The database is configured as General Purpose Serverless with `GP_S_Gen5_1`, 0.5 minimum vCore and 60-minute auto-pause. Check current regional SKU availability and subscription quota before deployment.
- Serverless auto-pause can make the first database request after idle period slower.
- 100 million records is not a database sizing metric by itself. Actual storage depends on resource sizes, history, indexes, search parameters, blobs and workload. Measure with representative CCDA/FHIR data and adjust max size and compute.
- The `SqlServer__Initialize` and automatic schema-update settings are enabled for initial POC deployment. Review schema migration practices before production.
- The example does not configure export/import storage, `$convert-data` registry, SMART proxy, Network Security Perimeter, customer-managed keys, diagnostic settings for every resource or disaster recovery.
- For production, pin a tested image release tag instead of `latest`, enable and validate Entra authentication, enable Key Vault purge protection, set an appropriate SQL backup/retention strategy, configure alerts, and test restore/recovery.

## 10. Destroy POC resources

```bash
terraform destroy
```

Key Vault soft-delete/purge behaviour may retain a deleted vault name for the configured retention period. Do not destroy a shared or production resource group.

## References

- Microsoft FHIR Server repository: https://github.com/microsoft/fhir-server
- Docker ARM template: https://raw.githubusercontent.com/microsoft/fhir-server/main/samples/templates/default-azuredeploy-docker.json
- Docker sample notes and SQL engine requirements: https://github.com/microsoft/fhir-server/blob/main/samples/docker/README.md
- AzureRM SQL Server: https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/mssql_server.html
- AzureRM SQL Database: https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/mssql_database.html
- AzureRM Linux Web App: https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/linux_web_app.html

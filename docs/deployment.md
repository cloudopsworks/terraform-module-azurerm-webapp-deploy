# Azure Web App Deployment

## Blueprint deployment

Copy `inputs-AZURE-WEBAPP-ENV.yaml` into the environment's application configuration. The existing provider-specific Blueprint job selects this module and supplies `release_name`, `settings`, and the prepared `artifact`.

Pin the repository root, for example `git::https://github.com/cloudopsworks/terraform-module-azurerm-webapp-deploy.git?ref=<approved-release>`. Use the existing target directory, backend key, release identity, and provider configuration when switching from the earlier application-deploy repository. This source move does not add a Terraform module nesting level or rename existing resources.

The caller must stage absolute application artifact paths, configure the backend and providers, and give the deployment identity only the needed permissions. Do not commit credentials or sensitive settings.

## Prerequisites and ownership

Use `service_plan_name` and `identity_name` for existing resources in the app resource group. Set `service_plan_resource_group` or `identity_resource_group` if a resource is in a different group in the same subscription. Supply the corresponding `_id` instead of a name to skip a lookup. For private ACR, set `registry_use_managed_identity: true` with a named identity, or supply `registry_identity_client_id`. Name lookups require read access to the selected plan and identity.

For ZIP deployments, provision a private package storage container. Enable `storage_use_azuread = true` on the AzureRM provider, grant the deployment principal **Storage Blob Data Contributor** at the package scope, and grant the workload's user-assigned identity **Storage Blob Data Reader**. The application uses an identity-authenticated Blob URL, never a long-lived SAS. Ensure network access for the runner and the app. Updates replace the package Blob by content hash; redeploy an earlier build from the artifact store to roll back.

Web App uses a Linux App Service plan and exactly one built-in stack version (`node_version`, `python_version`, `dotnet_version`, or `php_version`) for ZIP mode. Build the ZIP before deployment; Azure does not build it. For Java and other stacks use a compatible container image. In image mode, omit built-in runtime settings. For a private ACR image, grant the attached user-assigned identity the applicable ACR pull role.

## Standalone Terragrunt

Blueprint consumers should not scaffold a second deployment. To generate a separate Terragrunt unit in an existing platform hierarchy, run:

```sh
terragrunt scaffold 'github.com/cloudopsworks/terraform-module-azurerm-webapp-deploy?ref=<approved-release>'
```

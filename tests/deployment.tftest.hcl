##
# (c) 2021-2026
#     Cloud Ops Works LLC - https://cloudops.works/
#     Find us on:
#       GitHub: https://github.com/cloudopsworks
#     Distributed Under Apache v2.0 License

mock_provider "azurerm" {}

run "web_app_package" {
  command = plan

  variables {
    release_name = "example-release"
    settings = {
      resource_group                 = "deploy-rg"
      location                       = "eastus"
      service_plan_id                = "/subscriptions/00000000-0000-0000-0000-000000000001/resourceGroups/deploy-rg/providers/Microsoft.Web/serverFarms/example-plan"
      identity_id                    = "/subscriptions/00000000-0000-0000-0000-000000000001/resourceGroups/deploy-rg/providers/Microsoft.ManagedIdentity/userAssignedIdentities/example"
      package_storage_account_name   = "exampleartifact"
      package_storage_container_name = "release-packages"
      runtime                        = { node_version = "22-lts" }
    }
    artifact = { package_path = abspath("tests/fixtures/package.zip") }
  }

  assert {
    condition     = azurerm_storage_blob.package[0].name == "example-release/${filesha256("tests/fixtures/package.zip")}.zip"
    error_message = "Web App ZIP must be content-addressed."
  }

  assert {
    condition     = azurerm_linux_web_app.this.https_only && !azurerm_linux_web_app.this.webdeploy_publish_basic_authentication_enabled
    error_message = "Web App must require HTTPS and must not enable basic deployment auth."
  }
}

run "web_app_image" {
  command = plan

  variables {
    release_name = "example-release"
    settings = {
      resource_group  = "deploy-rg"
      location        = "eastus"
      service_plan_id = "/subscriptions/00000000-0000-0000-0000-000000000001/resourceGroups/deploy-rg/providers/Microsoft.Web/serverFarms/example-plan"
      identity_id     = "/subscriptions/00000000-0000-0000-0000-000000000001/resourceGroups/deploy-rg/providers/Microsoft.ManagedIdentity/userAssignedIdentities/example"
    }
    artifact = { image = "sample.azurecr.io/apps/example@sha256:aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa" }
  }

  assert {
    condition     = length(azurerm_storage_blob.package) == 0 && azurerm_linux_web_app.this.site_config[0].application_stack[0].docker_image_name == "apps/example@sha256:aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa"
    error_message = "Web App image must retain its digest without staging a ZIP."
  }
}

run "web_app_without_artifact" {
  command = plan

  variables {
    release_name = "example-release"
    settings = {
      resource_group                 = "deploy-rg"
      location                       = "eastus"
      service_plan_id                = "/subscriptions/00000000-0000-0000-0000-000000000001/resourceGroups/deploy-rg/providers/Microsoft.Web/serverFarms/example-plan"
      identity_id                    = "/subscriptions/00000000-0000-0000-0000-000000000001/resourceGroups/deploy-rg/providers/Microsoft.ManagedIdentity/userAssignedIdentities/example"
      package_storage_account_name   = "exampleartifact"
      package_storage_container_name = "release-packages"
      runtime                        = { node_version = "22-lts" }
    }
  }

  expect_failures = [azurerm_linux_web_app.this]
}

run "web_app_named_plan_and_registry_identity" {
  command = plan

  variables {
    release_name = "example-release"
    settings = {
      resource_group                = "deploy-rg"
      location                      = "eastus"
      service_plan_name             = "example-plan"
      identity_name                 = "example"
      identity_resource_group       = "identity-rg"
      registry_use_managed_identity = true
    }
    artifact = { image = "sample.azurecr.io/apps/example@sha256:aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa" }
  }

  override_data {
    target = data.azurerm_service_plan.service_plan
    values = { id = "/subscriptions/00000000-0000-0000-0000-000000000001/resourceGroups/deploy-rg/providers/Microsoft.Web/serverFarms/example-plan" }
  }

  override_data {
    target = data.azurerm_user_assigned_identity.identity
    values = { id = "/subscriptions/00000000-0000-0000-0000-000000000001/resourceGroups/identity-rg/providers/Microsoft.ManagedIdentity/userAssignedIdentities/example", client_id = "00000000-0000-0000-0000-000000000002" }
  }

  assert {
    condition     = data.azurerm_service_plan.service_plan[0].resource_group_name == "deploy-rg" && azurerm_linux_web_app.this.service_plan_id == "/subscriptions/00000000-0000-0000-0000-000000000001/resourceGroups/deploy-rg/providers/Microsoft.Web/serverFarms/example-plan"
    error_message = "Resolve the named service plan in the app resource group."
  }

  assert {
    condition     = data.azurerm_user_assigned_identity.identity[0].resource_group_name == "identity-rg" && azurerm_linux_web_app.this.key_vault_reference_identity_id == "/subscriptions/00000000-0000-0000-0000-000000000001/resourceGroups/identity-rg/providers/Microsoft.ManagedIdentity/userAssignedIdentities/example" && one(azurerm_linux_web_app.this.identity[0].identity_ids) == "/subscriptions/00000000-0000-0000-0000-000000000001/resourceGroups/identity-rg/providers/Microsoft.ManagedIdentity/userAssignedIdentities/example"
    error_message = "Resolve and attach the named identity from its own resource group."
  }

  assert {
    condition     = azurerm_linux_web_app.this.site_config[0].container_registry_use_managed_identity && azurerm_linux_web_app.this.site_config[0].container_registry_managed_identity_client_id == "00000000-0000-0000-0000-000000000002"
    error_message = "Use the named identity client ID for explicitly enabled managed-identity registry pulls."
  }
}

run "web_app_named_identity_keeps_public_registry" {
  command = plan

  variables {
    release_name = "example-release"
    settings = {
      resource_group                = "deploy-rg"
      location                      = "eastus"
      service_plan_name             = "example-plan"
      identity_name                 = "example"
      identity_resource_group       = "identity-rg"
      registry_use_managed_identity = false
    }
    artifact = { image = "sample.azurecr.io/apps/example@sha256:aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa" }
  }

  override_data {
    target = data.azurerm_service_plan.service_plan
    values = { id = "/subscriptions/00000000-0000-0000-0000-000000000001/resourceGroups/deploy-rg/providers/Microsoft.Web/serverFarms/example-plan" }
  }

  override_data {
    target = data.azurerm_user_assigned_identity.identity
    values = { id = "/subscriptions/00000000-0000-0000-0000-000000000001/resourceGroups/identity-rg/providers/Microsoft.ManagedIdentity/userAssignedIdentities/example", client_id = "00000000-0000-0000-0000-000000000002" }
  }

  assert {
    condition     = !azurerm_linux_web_app.this.site_config[0].container_registry_use_managed_identity
    error_message = "Do not enable managed identity registry access just because the app uses a named identity."
  }
}

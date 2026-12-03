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

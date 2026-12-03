##
# (c) 2021-2026
#     Cloud Ops Works LLC - https://cloudops.works/
#     Find us on:
#       GitHub: https://github.com/cloudopsworks
#     Distributed Under Apache v2.0 License

data "azurerm_service_plan" "service_plan" {
  count = var.settings.service_plan_name == null ? 0 : 1

  name                = var.settings.service_plan_name
  resource_group_name = coalesce(var.settings.service_plan_resource_group, var.settings.resource_group)
}

data "azurerm_user_assigned_identity" "identity" {
  count = var.settings.identity_name == null ? 0 : 1

  name                = var.settings.identity_name
  resource_group_name = coalesce(var.settings.identity_resource_group, var.settings.resource_group)
}

locals {
  service_plan_id             = var.settings.service_plan_name == null ? var.settings.service_plan_id : data.azurerm_service_plan.service_plan[0].id
  identity_id                 = var.settings.identity_name == null ? var.settings.identity_id : data.azurerm_user_assigned_identity.identity[0].id
  registry_identity_client_id = var.settings.registry_identity_client_id != null ? var.settings.registry_identity_client_id : try(data.azurerm_user_assigned_identity.identity[0].client_id, null)
}

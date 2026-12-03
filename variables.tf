##
# (c) 2021-2026
#     Cloud Ops Works LLC - https://cloudops.works/
#     Find us on:
#       GitHub: https://github.com/cloudopsworks
#     Distributed Under Apache v2.0 License

variable "release_name" {
  description = "Stable release name scoped to this Terraform state."
  type        = string
  validation {
    condition     = length(trimspace(var.release_name)) > 0
    error_message = "release_name must not be empty."
  }
}

variable "artifact" {
  description = "Prepared deployment inputs. Paths are absolute, and image references use a sha256 digest. Set destroy only for a destroy plan."
  type = object({
    image        = optional(string)
    package_path = optional(string)
    static_dir   = optional(string)
    openapi_path = optional(string)
    version      = optional(string)
    destroy      = optional(bool, false)
  })
  default = {}
}

variable "settings" {
  description = "Linux App Service on a pre-provisioned plan with a pre-provisioned user-assigned identity."
  type = object({
    resource_group                 = string
    location                       = string
    service_plan_name              = optional(string)
    service_plan_resource_group    = optional(string)
    service_plan_id                = optional(string)
    identity_name                  = optional(string)
    identity_resource_group        = optional(string)
    identity_id                    = optional(string)
    registry_use_managed_identity  = optional(bool, false)
    registry_identity_client_id    = optional(string)
    package_storage_account_name   = optional(string)
    package_storage_container_name = optional(string)
    runtime = optional(object({
      node_version   = optional(string)
      python_version = optional(string)
      dotnet_version = optional(string)
      php_version    = optional(string)
    }), {})
    startup_command = optional(string)
    app_settings    = optional(map(string), {})
    tags            = optional(map(string), {})
  })

  validation {
    condition     = (var.settings.service_plan_name == null) != (var.settings.service_plan_id == null)
    error_message = "Set exactly one of settings.service_plan_name and settings.service_plan_id."
  }

  validation {
    condition     = (var.settings.identity_name == null) != (var.settings.identity_id == null)
    error_message = "Set exactly one of settings.identity_name and settings.identity_id."
  }

  validation {
    condition     = !var.settings.registry_use_managed_identity || var.settings.identity_name != null || try(trimspace(var.settings.registry_identity_client_id) != "", false)
    error_message = "Set settings.identity_name or settings.registry_identity_client_id to enable managed-identity registry access."
  }
}

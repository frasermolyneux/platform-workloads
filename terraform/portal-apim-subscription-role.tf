locals {
  portal_apim_subscription_role_resource_groups = {
    for resource_group in local.workload_environment_resource_groups :
    lower(resource_group.key) => resource_group
    if resource_group.workload_name == "portal-environments" && contains(["Development", "Production"], resource_group.environment_name)
  }
}

resource "random_uuid" "portal_apim_subscription_manager" {
  for_each = local.portal_apim_subscription_role_resource_groups
}

resource "azurerm_role_definition" "portal_apim_subscription_manager" {
  for_each = local.portal_apim_subscription_role_resource_groups

  name               = "CoD4x Plugin Subscription Manager ${each.value.environment_tag}"
  role_definition_id = random_uuid.portal_apim_subscription_manager[each.key].result
  scope              = azapi_resource.workload_resource_group[each.value.key].id
  description        = "Manages API Management subscriptions and their keys."

  permissions {
    actions = [
      "Microsoft.ApiManagement/service/subscriptions/read",
      "Microsoft.ApiManagement/service/subscriptions/write",
      "Microsoft.ApiManagement/service/subscriptions/listSecrets/action",
    ]
  }

  assignable_scopes = [azapi_resource.workload_resource_group[each.value.key].id]
}

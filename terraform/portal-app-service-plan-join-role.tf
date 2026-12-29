// Join-only access for Portal deployment identities to plans in the Portal core resource groups.
// Declared here rather than in catalogue assigned_roles, which also mirrors grants to deploy-script identities.
locals {
  portal_app_service_plan_join_scopes = {
    Development = local.workload_resource_group_scope_map["portal-core/development/rg-portal-core-dev-swedencentral/swedencentral"]
    Production  = local.workload_resource_group_scope_map["portal-core/production/rg-portal-core-prd-uksouth/uksouth"]
  }

  portal_app_service_plan_join_consumers = [
    "portal-repository",
    "portal-repository-func",
    "portal-server-events",
    "portal-servers-integration",
    "portal-sync",
    "portal-web",
  ]

  portal_app_service_plan_join_assignments = {
    for pair in setproduct(local.portal_app_service_plan_join_consumers, ["Development", "Production"]) :
    "${pair[0]}-${pair[1]}" => {
      environment = pair[1]
    }
  }
}

resource "random_uuid" "portal_app_service_plan_join" {
  for_each = local.portal_app_service_plan_join_scopes
}

resource "azurerm_role_definition" "portal_app_service_plan_join" {
  for_each = local.portal_app_service_plan_join_scopes

  name               = "Portal App Service Plan Join ${lower(each.key)}"
  role_definition_id = random_uuid.portal_app_service_plan_join[each.key].result
  scope              = each.value
  description        = "Allows apps to join App Service plans. Grants no other access."

  permissions {
    actions = ["Microsoft.Web/serverFarms/join/action"]
  }

  assignable_scopes = [each.value]
}

resource "azurerm_role_assignment" "portal_app_service_plan_join" {
  for_each = local.portal_app_service_plan_join_assignments

  scope              = local.portal_app_service_plan_join_scopes[each.value.environment]
  role_definition_id = azurerm_role_definition.portal_app_service_plan_join[each.value.environment].role_definition_resource_id
  principal_id       = azuread_service_principal.workload[each.key].object_id
}

mock_provider "azurerm" {
  mock_data "azurerm_subscription" {
    defaults = {
      id = "/subscriptions/32444f38-32f4-409f-889c-8e8aa2b5b4d1"
    }
  }
  mock_resource "azurerm_user_assigned_identity" {
    defaults = {
      principal_id = "00000000-0000-0000-0000-000000000009"
    }
  }
}
mock_provider "azapi" {
  mock_resource "azapi_resource" {
    defaults = {
      id = "/subscriptions/32444f38-32f4-409f-889c-8e8aa2b5b4d1/resourceGroups/test"
    }
  }
}
mock_provider "random" {
  mock_resource "random_uuid" {
    defaults = {
      result = "00000000-0000-0000-0000-000000000001"
    }
  }
}

mock_provider "azuread" {
  mock_data "azuread_client_config" {
    defaults = {
      object_id = "00000000-0000-0000-0000-000000000004"
    }
  }
  mock_resource "azuread_application" {
    defaults = {
      client_id = "00000000-0000-0000-0000-000000000005"
    }
  }
  mock_resource "azuread_service_principal" {
    defaults = {
      object_id = "00000000-0000-0000-0000-000000000006"
    }
  }
}

override_resource {
  target = azapi_resource.workload_resource_group["portal-core-Development-swedencentral-rg-portal-core-dev-swedencentral"]
  values = {
    id = "/subscriptions/6cad03c1-9e98-4160-8ebe-64dd30f1bbc7/resourceGroups/rg-portal-core-dev-swedencentral"
  }
}

override_resource {
  target = azapi_resource.workload_resource_group["portal-core-Production-uksouth-rg-portal-core-prd-uksouth"]
  values = {
    id = "/subscriptions/32444f38-32f4-409f-889c-8e8aa2b5b4d1/resourceGroups/rg-portal-core-prd-uksouth"
  }
}

override_resource {
  target = azuread_service_principal.workload["portal-servers-integration-Development"]
  values = {
    object_id = "00000000-0000-0000-0000-000000000007"
  }
}

override_resource {
  target = azuread_service_principal.workload["portal-servers-integration-Production"]
  values = {
    object_id = "00000000-0000-0000-0000-000000000008"
  }
}

run "portal_app_service_plan_join" {
  command = apply

  plan_options {
    target = [
      azurerm_role_assignment.portal_app_service_plan_join,
      azurerm_role_assignment.workload_deploy_script,
    ]
  }

  assert {
    condition = alltrue([
      for environment, scope in {
        Development = "/subscriptions/6cad03c1-9e98-4160-8ebe-64dd30f1bbc7/resourceGroups/rg-portal-core-dev-swedencentral"
        Production  = "/subscriptions/32444f38-32f4-409f-889c-8e8aa2b5b4d1/resourceGroups/rg-portal-core-prd-uksouth"
      } :
      azurerm_role_definition.portal_app_service_plan_join[environment].scope == scope &&
      toset(azurerm_role_definition.portal_app_service_plan_join[environment].assignable_scopes) == toset([scope]) &&
      toset(one(azurerm_role_definition.portal_app_service_plan_join[environment].permissions).actions) == toset(["Microsoft.Web/serverFarms/join/action"]) &&
      length([for assignment in values(azurerm_role_assignment.portal_app_service_plan_join) : assignment if assignment.scope == scope]) == 6
    ])
    error_message = "Each Portal core resource group must have one join-only role with six assignments."
  }

  assert {
    condition = toset(keys(azurerm_role_assignment.portal_app_service_plan_join)) == toset(flatten([
      for workload in [
        "portal-repository",
        "portal-repository-func",
        "portal-server-events",
        "portal-servers-integration",
        "portal-sync",
        "portal-web",
      ] : ["${workload}-Development", "${workload}-Production"]
    ]))
    error_message = "Only the approved consumer deployment identities may receive plan join access."
  }

  assert {
    condition = (
      alltrue([
        for key, assignment in azurerm_role_assignment.portal_app_service_plan_join :
        assignment.principal_id == azuread_service_principal.workload[key].object_id
      ]) &&
      azurerm_role_assignment.portal_app_service_plan_join["portal-servers-integration-Development"].principal_id == "00000000-0000-0000-0000-000000000007" &&
      azurerm_role_assignment.portal_app_service_plan_join["portal-servers-integration-Production"].principal_id == "00000000-0000-0000-0000-000000000008"
    )
    error_message = "Assign the workload service principals, never their deploy script identities."
  }

  assert {
    condition = length([
      for assignment in values(azurerm_role_assignment.workload_deploy_script) : assignment
      if startswith(coalesce(assignment.role_definition_name, "-"), "Portal App Service Plan Join")
    ]) == 0
    error_message = "Catalogue assigned_roles would mirror the plan join role to deploy script identities."
  }
}

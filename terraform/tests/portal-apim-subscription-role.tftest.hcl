mock_provider "azurerm" {
  mock_data "azurerm_subscription" {
    defaults = {
      id = "/subscriptions/32444f38-32f4-409f-889c-8e8aa2b5b4d1"
    }
  }
  mock_data "azurerm_role_definition" {
    defaults = {
      role_definition_id = "/providers/Microsoft.Authorization/roleDefinitions/00000000-0000-0000-0000-000000000003"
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
      result = "00000000-0000-0000-0000-000000000002"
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

run "portal_subscription_manager_roles" {
  command = apply

  plan_options {
    target = [azurerm_role_definition.portal_apim_subscription_manager]
  }

  assert {
    condition = (
      toset(keys(azurerm_role_definition.portal_apim_subscription_manager)) == toset([
        "portal-environments-development-swedencentral-rg-portal-environments-dev-swedencentral",
        "portal-environments-production-uksouth-rg-portal-environments-prd-uksouth",
      ]) &&
      toset([for role in values(azurerm_role_definition.portal_apim_subscription_manager) : role.name]) == toset([
        "CoD4x Plugin Subscription Manager dev",
        "CoD4x Plugin Subscription Manager prd",
      ]) &&
      alltrue([
        for key, role in azurerm_role_definition.portal_apim_subscription_manager :
        role.scope == azapi_resource.workload_resource_group[local.portal_apim_subscription_role_resource_groups[key].key].id &&
        toset(role.assignable_scopes) == toset([role.scope]) &&
        toset(one(role.permissions).actions) == toset([
          "Microsoft.ApiManagement/service/subscriptions/read",
          "Microsoft.ApiManagement/service/subscriptions/write",
          "Microsoft.ApiManagement/service/subscriptions/listSecrets/action",
        ])
      ])
    )
    error_message = "Create only the dev and prd portal-scoped subscription manager roles with the approved actions."
  }

  assert {
    condition = alltrue([
      for key, resource_group in local.portal_apim_subscription_role_resource_groups :
      toset(one(resource_group.role_assignments.rbac_admin_roles).allowed_roles) == toset([
        "App Configuration Data Reader",
        "Cognitive Services User",
        "CoD4x Plugin Subscription Manager",
        "Key Vault Secrets Officer",
        "Key Vault Secrets User",
      ])
    ])
    error_message = "Both portal deployment delegations must retain existing allowed roles and include the scoped subscription manager."
  }
}

run "portal_delegation_includes_custom_role" {
  command = apply

  plan_options {
    target = [
      azurerm_role_assignment.workload_rbac_administrator["portal-environments-Development-swedencentral-rg-portal-environments-dev-swedencentral-rbac-0"],
      azurerm_role_assignment.workload_rbac_administrator["portal-environments-Production-uksouth-rg-portal-environments-prd-uksouth-rbac-0"],
    ]
  }

  assert {
    condition = alltrue([
      for key in [
        "portal-environments-Development-swedencentral-rg-portal-environments-dev-swedencentral-rbac-0",
        "portal-environments-Production-uksouth-rg-portal-environments-prd-uksouth-rbac-0",
      ] :
      azurerm_role_assignment.workload_rbac_administrator[key].role_definition_name == "Role Based Access Control Administrator" &&
      strcontains(azurerm_role_assignment.workload_rbac_administrator[key].condition, "00000000-0000-0000-0000-000000000002") &&
      strcontains(azurerm_role_assignment.workload_rbac_administrator[key].condition, "00000000-0000-0000-0000-000000000003")
    ])
    error_message = "The existing conditional delegation must include the custom role GUID and the other allowed role GUIDs."
  }
}

locals {
  // Keep keys independent from apply-time scope IDs so new resource groups can
  // participate in the same plan.
  workload_rbac_allowed_role_requests_env = flatten([
    for environment in local.workload_environments : [
      for entry in try(environment.role_assignments.rbac_admin_roles, []) : [
        for role_name in distinct(compact(flatten([
          try(entry.allowed_roles, [])
          ]))) : {
          key = format(
            "%s|%s",
            lower(coalesce(try(entry.scope, null), environment.subscription)),
            role_name
          )
          scope = (
            startswith(lower(coalesce(try(entry.scope, null), environment.subscription)), "/")
            ? coalesce(try(entry.scope, null), environment.subscription)
            : (
              startswith(lower(coalesce(try(entry.scope, null), environment.subscription)), "sub:")
              ? data.azurerm_subscription.subscriptions[replace(lower(coalesce(try(entry.scope, null), environment.subscription)), "sub:", "")].id
              : (
                startswith(lower(coalesce(try(entry.scope, null), environment.subscription)), "workload:")
                ? local.workload_environment_subscription_id_by_name[replace(lower(coalesce(try(entry.scope, null), environment.subscription)), "workload:", "")]
                : (
                  startswith(lower(coalesce(try(entry.scope, null), environment.subscription)), "workload-rg:")
                  ? local.workload_resource_group_scope_map[replace(lower(coalesce(try(entry.scope, null), environment.subscription)), "workload-rg:", "")]
                  : data.azurerm_subscription.subscriptions[coalesce(try(entry.scope, null), environment.subscription)].id
                )
              )
            )
          )
          role_name = role_name
        }
      ]
    ]
  ])
  workload_rbac_allowed_role_groups_env = {
    for request in local.workload_rbac_allowed_role_requests_env :
    request.key => {
      role_name = request.role_name
      scope     = request.scope
    }...
  }
  workload_rbac_allowed_role_map_env = {
    for key, requests in local.workload_rbac_allowed_role_groups_env :
    key => requests[0]
  }

  workload_rbac_allowed_role_requests_rg = flatten([
    for resource_group in local.workload_environment_resource_groups : [
      for entry in try(resource_group.role_assignments.rbac_admin_roles, []) : [
        for role_name in distinct(compact(flatten([try(entry.allowed_roles, [])]))) : {
          key = format(
            "%s|%s",
            lower(coalesce(entry.scope, format("workload-rg:%s", resource_group.key))),
            role_name
          )
          scope = (
            startswith(lower(coalesce(entry.scope, azapi_resource.workload_resource_group[resource_group.key].id)), "/")
            ? coalesce(entry.scope, azapi_resource.workload_resource_group[resource_group.key].id)
            : (
              startswith(lower(coalesce(entry.scope, azapi_resource.workload_resource_group[resource_group.key].id)), "sub:")
              ? data.azurerm_subscription.subscriptions[replace(lower(coalesce(entry.scope, azapi_resource.workload_resource_group[resource_group.key].id)), "sub:", "")].id
              : (
                startswith(lower(coalesce(entry.scope, azapi_resource.workload_resource_group[resource_group.key].id)), "workload:")
                ? local.workload_environment_subscription_id_by_name[replace(lower(coalesce(entry.scope, azapi_resource.workload_resource_group[resource_group.key].id)), "workload:", "")]
                : (
                  startswith(lower(coalesce(entry.scope, azapi_resource.workload_resource_group[resource_group.key].id)), "workload-rg:")
                  ? local.workload_resource_group_scope_map[replace(lower(coalesce(entry.scope, azapi_resource.workload_resource_group[resource_group.key].id)), "workload-rg:", "")]
                  : data.azurerm_subscription.subscriptions[coalesce(entry.scope, azapi_resource.workload_resource_group[resource_group.key].id)].id
                )
              )
            )
          )
          role_name = role_name
        }
      ]
    ]
  ])
  workload_rbac_allowed_role_groups_rg = {
    for request in local.workload_rbac_allowed_role_requests_rg :
    request.key => {
      role_name = request.role_name
      scope     = request.scope
    }...
  }
  workload_rbac_allowed_role_map_rg = {
    for key, requests in local.workload_rbac_allowed_role_groups_rg :
    key => requests[0]
  }

  workload_rbac_allowed_role_map = merge(
    local.workload_rbac_allowed_role_map_env,
    local.workload_rbac_allowed_role_map_rg
  )

  workload_rbac_administrator_assignments = flatten(concat(
    [
      for environment in local.workload_environments : [
        for entry_index, entry in try(environment.role_assignments.rbac_admin_roles, []) : {
          assignment_key = format(
            "%s-%s-%d",
            environment.key,
            replace(coalesce(try(entry.scope, null), environment.subscription), "/", "-"),
            entry_index
          )
          workload_environment_key = environment.key
          scope_id = (
            coalesce(try(entry.scope, null), environment.subscription) == null
            ? data.azurerm_subscription.subscriptions[environment.subscription].id
            : (
              startswith(lower(coalesce(try(entry.scope, null), environment.subscription)), "/")
              ? coalesce(try(entry.scope, null), environment.subscription)
              : (
                startswith(lower(coalesce(try(entry.scope, null), environment.subscription)), "sub:")
                ? data.azurerm_subscription.subscriptions[replace(lower(coalesce(try(entry.scope, null), environment.subscription)), "sub:", "")].id
                : (
                  startswith(lower(coalesce(try(entry.scope, null), environment.subscription)), "workload:")
                  ? local.workload_environment_subscription_id_by_name[replace(lower(coalesce(try(entry.scope, null), environment.subscription)), "workload:", "")]
                  : (
                    startswith(lower(coalesce(try(entry.scope, null), environment.subscription)), "workload-rg:")
                    ? local.workload_resource_group_scope_map[replace(lower(coalesce(try(entry.scope, null), environment.subscription)), "workload-rg:", "")]
                    : data.azurerm_subscription.subscriptions[coalesce(try(entry.scope, null), environment.subscription)].id
                  )
                )
              )
            )
          )
          principal_object_id = azuread_service_principal.workload[environment.key].object_id
          allowed_role_keys = [
            for role_name in distinct(compact(flatten([
              try(entry.allowed_roles, [])
            ]))) :
            format(
              "%s|%s",
              lower(coalesce(try(entry.scope, null), environment.subscription)),
              role_name
            )
          ]
        }
        if length(distinct(compact(flatten([
          try(entry.allowed_roles, [])
        ])))) > 0
      ]
    ],
    [
      for resource_group in local.workload_environment_resource_groups : [
        for entry_index, entry in try(resource_group.role_assignments.rbac_admin_roles, []) : {
          assignment_key           = format("%s-rbac-%d", resource_group.key, entry_index)
          workload_environment_key = resource_group.workload_environment_key
          scope_id = (
            coalesce(entry.scope, azapi_resource.workload_resource_group[resource_group.key].id) == null
            ? azapi_resource.workload_resource_group[resource_group.key].id
            : (
              startswith(lower(coalesce(entry.scope, azapi_resource.workload_resource_group[resource_group.key].id)), "/")
              ? coalesce(entry.scope, azapi_resource.workload_resource_group[resource_group.key].id)
              : (
                startswith(lower(coalesce(entry.scope, azapi_resource.workload_resource_group[resource_group.key].id)), "sub:")
                ? data.azurerm_subscription.subscriptions[replace(lower(coalesce(entry.scope, azapi_resource.workload_resource_group[resource_group.key].id)), "sub:", "")].id
                : (
                  startswith(lower(coalesce(entry.scope, azapi_resource.workload_resource_group[resource_group.key].id)), "workload:")
                  ? local.workload_environment_subscription_id_by_name[replace(lower(coalesce(entry.scope, azapi_resource.workload_resource_group[resource_group.key].id)), "workload:", "")]
                  : (
                    startswith(lower(coalesce(entry.scope, azapi_resource.workload_resource_group[resource_group.key].id)), "workload-rg:")
                    ? local.workload_resource_group_scope_map[replace(lower(coalesce(entry.scope, azapi_resource.workload_resource_group[resource_group.key].id)), "workload-rg:", "")]
                    : data.azurerm_subscription.subscriptions[coalesce(entry.scope, azapi_resource.workload_resource_group[resource_group.key].id)].id
                  )
                )
              )
            )
          )
          principal_object_id = azuread_service_principal.workload[resource_group.workload_environment_key].object_id
          allowed_role_keys = [
            for role_name in distinct(compact(flatten([try(entry.allowed_roles, [])]))) :
            format(
              "%s|%s",
              lower(coalesce(entry.scope, format("workload-rg:%s", resource_group.key))),
              role_name
            )
          ]
        }
        if length(distinct(compact(flatten([try(entry.allowed_roles, [])])))) > 0
      ]
    ]
  ))
}

data "azurerm_role_definition" "workload_rbac_allowed" {
  for_each = {
    for key, role in local.workload_rbac_allowed_role_map : key => role
    if !contains(["Workload Key Vault Secret Synchronizer", "CoD4x Plugin Subscription Manager"], role.role_name)
  }

  name  = each.value.role_name
  scope = each.value.scope
}

locals {
  workload_secret_synchronizer_role_guids = {
    for subscription_name, role in azurerm_role_definition.workload_secret_synchronizer :
    lower(data.azurerm_subscription.subscriptions[subscription_name].subscription_id) => role.role_definition_id
  }
  portal_apim_subscription_manager_role_guids = {
    for resource_group_key, role in azurerm_role_definition.portal_apim_subscription_manager :
    resource_group_key => role.role_definition_id
  }
  workload_rbac_allowed_role_guids = merge({
    for key, definition in data.azurerm_role_definition.workload_rbac_allowed :
    key => element(split("/", definition.role_definition_id), length(split("/", definition.role_definition_id)) - 1)
    }, {
    for key, role in local.workload_rbac_allowed_role_map :
    key => local.workload_secret_synchronizer_role_guids[lower(split("/", role.scope)[2])]
    if role.role_name == "Workload Key Vault Secret Synchronizer"
    }, {
    for key, role in local.workload_rbac_allowed_role_map :
    key => local.portal_apim_subscription_manager_role_guids[trimprefix(split("|", key)[0], "workload-rg:")]
    if role.role_name == "CoD4x Plugin Subscription Manager"
  })
}

resource "azurerm_role_assignment" "workload_rbac_administrator" {
  for_each = { for assignment in local.workload_rbac_administrator_assignments : assignment.assignment_key => assignment }

  scope                = each.value.scope_id
  role_definition_name = "Role Based Access Control Administrator"
  principal_id         = azuread_service_principal.workload[each.value.workload_environment_key].object_id

  condition_version = "2.0"
  condition = trimspace(<<EOT
(
  (
    !(ActionMatches{'Microsoft.Authorization/roleAssignments/write'})
  )
  OR
  (
    @Request[Microsoft.Authorization/roleAssignments:RoleDefinitionId] ForAnyOfAnyValues:GuidEquals {${join(", ", [for role_key in each.value.allowed_role_keys : local.workload_rbac_allowed_role_guids[role_key]])}}
  )
)
AND
(
  (
    !(ActionMatches{'Microsoft.Authorization/roleAssignments/delete'})
  )
  OR
  (
    @Resource[Microsoft.Authorization/roleAssignments:RoleDefinitionId] ForAnyOfAnyValues:GuidEquals {${join(", ", [for role_key in each.value.allowed_role_keys : local.workload_rbac_allowed_role_guids[role_key]])}}
  )
)
EOT
  )
}



resource "azurerm_user_assigned_identity" "workload_deploy_script" {
  for_each = { for each in local.workload_environments : each.key => each if each.add_deploy_script_identity }

  location            = azurerm_resource_group.rg.location
  resource_group_name = azurerm_resource_group.rg.name

  name = format("spn-%s-%s-scripts", lower(each.value.workload_name), lower(each.value.environment_name))

  tags = var.tags
}

resource "azurerm_role_assignment" "workload_managed_identity_operator" {
  for_each = { for each in local.workload_environments : each.key => each if each.add_deploy_script_identity }

  scope                = azurerm_resource_group.rg.id
  role_definition_name = "Managed Identity Operator"
  principal_id         = azuread_service_principal.workload[each.key].object_id
}

resource "github_actions_environment_secret" "workload_deploy_script_identity" {
  for_each = local.script_identity_credentials

  repository      = github_repository.workload[each.value.workload_name].name
  environment     = github_repository_environment.workload[each.key].environment
  secret_name     = each.value.secret_name
  plaintext_value = azurerm_user_assigned_identity.workload_deploy_script[each.key].id
}

resource "github_dependabot_secret" "workload_deploy_script_identity" {
  for_each = local.pr_credentials.workload_deploy_script_identity

  repository      = github_actions_environment_secret.workload_deploy_script_identity[each.key].repository
  secret_name     = each.value.secret_name
  plaintext_value = azurerm_user_assigned_identity.workload_deploy_script[each.key].id
}

locals {
  # Dedicated App installed only on xi-forums-test and xi-forums with contents and pull_requests write.
  xi_forums_release_app_id = "6359138"

  forum_release_workloads = {
    for workload in local.all_workloads : workload.name => workload.github.forum_release
    if try(workload.github.forum_release, null) != null
  }
  forum_release_manage_repository = {
    for workload in local.all_workloads : workload.name => try(workload.github.manage_repository, true)
    if try(workload.github.forum_release, null) != null
  }

  forum_release_valid = {
    for name, release in local.forum_release_workloads : name => try(
      length(setsubtract(keys(release), ["production_allowed_actors"])) == 0 &&
      can(tolist(release.production_allowed_actors)) &&
      length(release.production_allowed_actors) > 0 &&
      length(distinct([for actor in release.production_allowed_actors : lower(actor)])) == length(release.production_allowed_actors) &&
      alltrue([
        for actor in release.production_allowed_actors :
        tostring(actor) == actor && length(actor) <= 39 && can(regex("^[A-Za-z0-9](?:[A-Za-z0-9]|-[A-Za-z0-9])*$", actor))
      ]),
    false)
  }
}

resource "terraform_data" "forum_release_contract" {
  input = local.forum_release_workloads

  lifecycle {
    precondition {
      condition     = alltrue(values(local.forum_release_valid))
      error_message = "github.forum_release must list one or more distinct GitHub logins in production_allowed_actors."
    }
  }
}

resource "github_actions_variable" "forum_release_production_allowed_actors" {
  for_each = local.forum_release_workloads

  repository    = local.forum_release_manage_repository[each.key] ? github_repository.workload[each.key].name : each.key
  variable_name = "INVISION_PRODUCTION_ALLOWED_ACTORS"
  value         = jsonencode(each.value.production_allowed_actors)

  depends_on = [terraform_data.forum_release_contract]
}

resource "github_repository_environment" "forum_release" {
  for_each = local.forum_release_workloads

  repository  = local.forum_release_manage_repository[each.key] ? github_repository.workload[each.key].name : each.key
  environment = "forum-release"

  deployment_branch_policy {
    protected_branches     = false
    custom_branch_policies = true
  }

  depends_on = [terraform_data.forum_release_contract]
}

resource "github_repository_environment_deployment_policy" "forum_release_main" {
  for_each = github_repository_environment.forum_release

  repository     = each.value.repository
  environment    = each.value.environment
  branch_pattern = "main"
}

resource "github_actions_environment_variable" "forum_release_app_id" {
  for_each = github_repository_environment.forum_release

  repository    = each.value.repository
  environment   = each.value.environment
  variable_name = "FORUM_RELEASE_APP_ID"
  value         = local.xi_forums_release_app_id
}

resource "github_actions_environment_secret" "forum_release_app_pem" {
  for_each = github_repository_environment.forum_release

  repository      = each.value.repository
  environment     = each.value.environment
  secret_name     = "FORUM_RELEASE_APP_PEM"
  plaintext_value = data.azurerm_key_vault_secret.xi_forums_release_app_pem.value

  lifecycle {
    precondition {
      condition     = data.azurerm_key_vault_secret.xi_forums_release_app_pem.value != "placeholder"
      error_message = "Upload the xi-forums-release App private key to Key Vault before distributing FORUM_RELEASE_APP_PEM."
    }
  }
}

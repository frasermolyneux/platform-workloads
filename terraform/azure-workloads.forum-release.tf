locals {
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

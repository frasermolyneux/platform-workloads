run "invite_production_vault_delegation" {
  command = plan

  plan_options {
    target = [terraform_data.repository_analysis_contract]
  }

  assert {
    condition = [
      for assignment in one([
        for env in jsondecode(file("${path.module}/workloads/platform/platform-baremetal.json")).environments : env
        if env.name == "Production"
      ]).role_assignments.assigned_roles : assignment.roles
      if assignment.scope == "workload-rg:invite/production/rg-invite-prd-swedencentral/swedencentral"
    ] == [["Key Vault Contributor"]]
    error_message = "Baremetal may manage Invite production vaults only through the scoped Key Vault Contributor assignment."
  }

  assert {
    condition = [
      for assignment in one([
        for env in jsondecode(file("${path.module}/workloads/platform/platform-baremetal.json")).environments : env
        if env.name == "Production"
      ]).role_assignments.rbac_admin_roles : toset(assignment.allowed_roles)
      if assignment.scope == "workload-rg:invite/production/rg-invite-prd-swedencentral/swedencentral"
    ] == [toset(["Key Vault Secrets User", "Workload Key Vault Secret Synchronizer"])]
    error_message = "Invite production delegation must allow only its vault reader and secret synchronizer roles."
  }
}

locals {
  script_identity_credentials = {
    for env in local.workload_environments : env.key => {
      workload_name    = env.workload_name
      environment_name = env.environment_name
      secret_name      = "AZURE_DEPLOY_SCRIPT_IDENTITY"
    } if env.connect_to_github && env.add_deploy_script_identity
  }

  # Dependabot has a single namespace per repository, not one per environment.
  # Keep source keys for the existing resources and values out of the catalogue.
  pr_credentials = {
    sonar_token = {
      for workload in local.all_workloads : workload.name => {
        workload_name     = workload.name
        manage_repository = try(workload.github.manage_repository, true)
        secret_name       = "SONAR_TOKEN"
      } if try(workload.github.add_sonarcloud_secrets, false)
    }
    workload_deploy_script_identity = {
      for key, credential in local.script_identity_credentials : key => credential
      if credential.environment_name == "Development"
    }
    cloudflare_token = merge(
      { for key, token in local.cloudflare_actions_tokens : key => token if token.pr_validation },
      { for token in local.cloudflare_tokens : token.key => token if token.dependabot_only },
    )
  }

  pr_secret_destinations = {
    for credential in flatten([for credentials in local.pr_credentials : values(credentials)]) :
    lower("${credential.workload_name}/${credential.secret_name}") => credential...
  }
}

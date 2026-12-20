run "validate_complete_scoped_catalog" {
  command = plan

  plan_options {
    target = [terraform_data.repository_analysis_contract]
  }

  assert {
    condition     = length(local.repository_analysis_policies) == 52 && alltrue(values(local.repository_analysis_valid))
    error_message = "All 52 scoped catalog rows must carry valid source profiles or explicit exemptions."
  }

  assert {
    condition = (
      local.analysis_scoped_workloads["invision-xtremeidiots"].github.visibility == "private" &&
      local.analysis_scoped_workloads["invision-xtremeidiots"].github.auto_init == true &&
      !can(local.analysis_scoped_workloads["invision-xtremeidiots"].environments) &&
      local.repository_analysis_policies["invision-xtremeidiots"].profile.exemption.kind == "empty"
    )
    error_message = "Invision XtremeIdiots must be an initialized private repository-only workload with an empty-source exemption."
  }

  assert {
    condition = (
      local.analysis_scoped_workloads["beeops"].github.visibility == "private" &&
      local.analysis_scoped_workloads["beeops"].github.auto_init == true &&
      !can(local.analysis_scoped_workloads["beeops"].environments) &&
      local.repository_analysis_policies["beeops"].profile.exemption.kind == "documentation-only"
    )
    error_message = "BeeOps must be an initialized private repository-only workload with a documentation exemption."
  }

  assert {
    condition     = length(local.repository_analysis_variables) == 140
    error_message = "Expected profile/cadence projection to 46 applicable repositories and build/Sonar recipes to 24 public source repositories."
  }

  assert {
    condition = alltrue([
      for name in [
        "api-client-abstractions", "dotnet-caching", "observability-appinsights", "observability-opentelemetry",
        "geo-location", "craftpledge", "talkwithtiles", "invision-api-client", "platform-notifications",
        "platform-sitewatch-func", "platform-status-web", "portal-repository-func", "portal-repository",
        "portal-server-agent", "portal-server-events", "portal-servers-integration", "portal-sync", "portal-web",
        "trip-side-kick", "cod-demo-reader"
      ] :
      contains(local.repository_analysis_policies[name].sonar.build.sdk, "11.0.x") &&
      length([for sdk in local.repository_analysis_policies[name].sonar.build.sdk : sdk if startswith(sdk, "10.0.")]) > 0
    ])
    error_message = "The modern .NET analysis rollout must retain SDK 10 and install SDK 11."
  }

  assert {
    condition = alltrue([
      for name in [
        "api-client-abstractions", "dotnet-caching", "observability-appinsights", "observability-opentelemetry",
        "geo-location", "invision-api-client", "platform-notifications", "portal-repository",
        "portal-servers-integration", "cod-demo-reader"
      ] : contains(local.repository_analysis_policies[name].sonar.build.sdk, "9.0.x")
    ])
    error_message = "SDK 9 must remain available until its remaining consumers have migrated."
  }

  assert {
    condition = (
      local.analysis_scoped_workloads["platform-tailscale"].github.visibility == "private" &&
      local.repository_analysis_policies["platform-tailscale"].profile.sonar == false &&
      local.repository_analysis_policies["platform-tailscale"].sonar == null &&
      length([
        for variable in local.repository_analysis_variables : variable.name
        if variable.repository == "platform-tailscale"
      ]) == 2 &&
      one([
        for ruleset in local.analysis_scoped_workloads["platform-tailscale"].github.rulesets : ruleset
        if ruleset.name == "main-protection"
      ]).rules.required_status_checks[*].context == ["terraform-plan-prd"]
    )
    error_message = "Tailscale must receive private analysis without public Sonar execution and require its production Terraform plan check."
  }

  assert {
    condition = alltrue([
      for variable in local.repository_analysis_variables :
      !startswith(variable.repository, "xi-") &&
      !can(local.repository_analysis_policies[variable.repository].profile.exemption)
    ])
    error_message = "Excluded and exempt repositories must never receive new analysis variables."
  }

  assert {
    condition = alltrue([
      for name, workload in local.analysis_scoped_workloads :
      workload.github.visibility != "private" || local.repository_analysis_policies[name].sonar == null
    ])
    error_message = "Private repositories must not select public Sonar execution."
  }
}

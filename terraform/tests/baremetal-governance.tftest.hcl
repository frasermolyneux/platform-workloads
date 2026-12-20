mock_provider "github" {}

run "enforce_baremetal_rules_for_all_collaborators" {
  command = plan

  plan_options {
    target = [github_repository_ruleset.workload["platform-baremetal-main-protection"]]
  }

  assert {
    condition = (
      github_repository_ruleset.workload["platform-baremetal-main-protection"].enforcement == "active" &&
      length(github_repository_ruleset.workload["platform-baremetal-main-protection"].bypass_actors) == 0 &&
      github_repository_ruleset.workload["platform-baremetal-main-protection"].conditions[0].ref_name[0].include == tolist(["refs/heads/main"])
    )
    error_message = "Baremetal main protection must apply without administrator or automation bypasses."
  }

  assert {
    condition = (
      github_repository_ruleset.workload["platform-baremetal-main-protection"].rules[0].pull_request[0].required_approving_review_count == 0 &&
      github_repository_ruleset.workload["platform-baremetal-main-protection"].rules[0].pull_request[0].required_review_thread_resolution &&
      github_repository_ruleset.workload["platform-baremetal-main-protection"].rules[0].required_status_checks[0].strict_required_status_checks_policy &&
      toset([
        for check in github_repository_ruleset.workload["platform-baremetal-main-protection"].rules[0].required_status_checks[0].required_check :
        check.context if check.integration_id == 15368
        ]) == toset([
        "terraform-plan-dev",
        "ansible-validation",
        "dependabot-policy",
        "devops-secure-scanning / DevOps Secure Scanning",
      ])
    )
    error_message = "Keep all existing required checks and thread resolution without requiring a second human maintainer."
  }

  assert {
    condition = (
      length(github_repository_ruleset.workload["platform-baremetal-main-protection"].rules[0].copilot_code_review) == 1 &&
      !github_repository_ruleset.workload["platform-baremetal-main-protection"].rules[0].copilot_code_review[0].review_draft_pull_requests &&
      !github_repository_ruleset.workload["platform-baremetal-main-protection"].rules[0].copilot_code_review[0].review_on_push
    )
    error_message = "Keep the single automatic Copilot review baseline; it is not a human approval requirement."
  }
}

run "enforce_template_validation_and_copilot_review" {
  command = plan

  plan_options {
    target = [github_repository_ruleset.workload["baremetal-workload-template-main-protection"]]
  }

  assert {
    condition = (
      github_repository_ruleset.workload["baremetal-workload-template-main-protection"].enforcement == "active" &&
      length(github_repository_ruleset.workload["baremetal-workload-template-main-protection"].bypass_actors) == 0 &&
      github_repository_ruleset.workload["baremetal-workload-template-main-protection"].conditions[0].ref_name[0].include == tolist(["~DEFAULT_BRANCH"]) &&
      length(github_repository_ruleset.workload["baremetal-workload-template-main-protection"].conditions[0].ref_name[0].exclude) == 0 &&
      github_repository_ruleset.workload["baremetal-workload-template-main-protection"].rules[0].required_status_checks[0].strict_required_status_checks_policy &&
      !github_repository_ruleset.workload["baremetal-workload-template-main-protection"].rules[0].required_status_checks[0].do_not_enforce_on_create &&
      length(github_repository_ruleset.workload["baremetal-workload-template-main-protection"].rules[0].required_status_checks[0].required_check) == 1 &&
      one(github_repository_ruleset.workload["baremetal-workload-template-main-protection"].rules[0].required_status_checks[0].required_check).context == "validate" &&
      one(github_repository_ruleset.workload["baremetal-workload-template-main-protection"].rules[0].required_status_checks[0].required_check).integration_id == 15368
    )
    error_message = "The template default branch must require the GitHub Actions validate check with strict enforcement and no bypasses."
  }

  assert {
    condition = (
      length(github_repository_ruleset.workload["baremetal-workload-template-main-protection"].rules[0].copilot_code_review) == 1 &&
      !github_repository_ruleset.workload["baremetal-workload-template-main-protection"].rules[0].copilot_code_review[0].review_draft_pull_requests &&
      !github_repository_ruleset.workload["baremetal-workload-template-main-protection"].rules[0].copilot_code_review[0].review_on_push
    )
    error_message = "Preserve the single automatic Copilot review baseline on the template."
  }
}

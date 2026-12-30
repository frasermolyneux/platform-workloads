variable "subscriptions" {
  type = any
}

run "catalog_budget_contract" {
  command = plan

  plan_options {
    target = [terraform_data.cost_budget_contract]
  }

  assert {
    condition = alltrue([
      for alias, policy in local.subscription_cost_budget_policies :
      policy.monthly_budget == var.subscriptions[alias].monthly_budget
    ])
    error_message = "Subscription amounts must project configured allowances without adjustment for workload totals."
  }

  assert {
    condition = (
      output.cost_budget_policies.version == 1 &&
      length(local.subscription_cost_budget_policies) == length([for subscription in var.subscriptions : subscription if subscription.monthly_budget != null]) &&
      length(local.workload_cost_budget_policies) + length(local.cost_budget_exemptions) == length(local.workload_environments) &&
      module.cost_budget_declarations.valid &&
      alltrue([
        for policy in concat(values(local.subscription_cost_budget_policies), values(local.workload_cost_budget_policies)) :
        policy.start_date != null
      ]) &&
      length([for policy in values(local.workload_cost_budget_policies) : policy if policy.start_date == "2026-11-01T00:00:00Z"]) == 55 &&
      length([for policy in values(local.workload_cost_budget_policies) : policy if policy.start_date == "2026-10-01T00:00:00Z"]) == 2 &&
      length([for policy in values(local.workload_cost_budget_policies) : policy if policy.start_date == "2027-01-01T00:00:00Z"]) == 1 &&
      length([for policy in values(local.subscription_cost_budget_policies) : policy if policy.start_date == "2026-04-01T00:00:00Z"]) == 15
    )
    error_message = "Version 1 must account for each environment, require explicit dates and preserve every currently resolved workload and subscription budget date."
  }

  assert {
    condition = (
      output.cost_budget_policies.workload_environments["portal-core-Production"].rationale == null &&
      output.cost_budget_policies.workload_environments["portal-core-Development"].rationale == null &&
      output.cost_budget_policies.workload_environments["platform-baremetal-Production"].rationale == "Excludes external baremetal charges."
    )
    error_message = "Rationale must remain optional and publish null when omitted, while preserving useful explicit context."
  }

  assert {
    condition = length(distinct(flatten([
      for policy in values(local.workload_cost_budget_policies) : [
        for name in policy.resource_group_names : lower("${policy.subscription_id}/${name}")
      ]
      ]))) == length(flatten([
      for policy in values(local.workload_cost_budget_policies) : policy.resource_group_names
    ]))
    error_message = "Workload RG filters must not overlap within a subscription, so allowance totals do not double-count a shared group."
  }

  assert {
    condition = (
      length(local.workload_cost_budget_policies["platform-sitewatch-func-Production"].resource_group_names) == 3 &&
      length(local.workload_environments) == length(local.workload_cost_budget_policies) + length(local.cost_budget_exemptions) &&
      contains(keys(local.cost_budget_exemptions), "platform-landing-zones-Production")
    )
    error_message = "All environments must be accounted for and a multi-region workload must retain every declared RG in its single budget filter."
  }

  assert {
    condition = alltrue([
      for policy in concat(values(local.subscription_cost_budget_policies), values(local.workload_cost_budget_policies)) :
      tolist(policy.contact_emails) == tolist(["frasermolyneux@mx-mail.io"]) &&
      tolist(policy.actual_thresholds) == tolist([95]) &&
      tolist(policy.forecast_thresholds) == tolist([110])
    ])
    error_message = "Every policy must inherit the explicit recipient and actual/forecast defaults."
  }

  assert {
    condition = (
      can([for workload in local.all_workloads : workload if workload.name == "platform-notifications"][0].cost_budget.actual_thresholds) &&
      can([for workload in local.all_workloads : workload if workload.name == "platform-notifications"][0].cost_budget.contact_emails) &&
      can([for environment in local.workload_environments : environment if environment.key == "portal-core-Production"][0].cost_budget.forecast_thresholds) &&
      can([for environment in local.workload_environments : environment if environment.key == "portal-core-Production"][0].cost_budget.contact_emails) &&
      tolist(local.workload_cost_budget_policies["platform-notifications-Development"].actual_thresholds) == tolist([95]) &&
      tolist(local.workload_cost_budget_policies["platform-notifications-Production"].contact_emails) == tolist(["frasermolyneux@mx-mail.io"]) &&
      tolist(local.workload_cost_budget_policies["portal-core-Production"].forecast_thresholds) == tolist([110]) &&
      tolist(local.workload_cost_budget_policies["portal-core-Production"].contact_emails) == tolist(["frasermolyneux@mx-mail.io"])
    )
    error_message = "Mixed scalar/list policy objects must support both workload-level and environment-level explicit notification overrides."
  }

  assert {
    condition = (
      local.workload_cost_budget_policies["portal-core-Production"].monthly_budget == 85 &&
      local.workload_cost_budget_policies["portal-core-Development"].monthly_budget == 35 &&
      local.workload_cost_budget_policies["portal-environments-Production"].monthly_budget == 35 &&
      local.workload_cost_budget_policies["portal-environments-Development"].monthly_budget == 5 &&
      local.workload_cost_budget_policies["platform-notifications-Production"].monthly_budget == 5 &&
      local.workload_cost_budget_policies["platform-notifications-Development"].monthly_budget == 5
    )
    error_message = "Environment amounts must override workload defaults without using the notifications incident as a recurring baseline."
  }

  assert {
    condition = (
      local.workload_cost_budget_policies["platform-radar-Production"].budget_name == "radar-monthly" &&
      local.workload_cost_budget_policies["platform-radar-Production"].scope == "/subscriptions/7760848c-794d-4a19-8cb2-52f71a21ac2b/resourceGroups/rg-platform-radar-prd-uksouth" &&
      local.workload_cost_budget_policies["platform-radar-Production"].start_date == "2026-10-01T00:00:00Z" &&
      local.workload_cost_budget_policies["platform-developer-portal-Production"].budget_name == "idp-monthly-notification" &&
      local.workload_cost_budget_policies["platform-developer-portal-Production"].scope == "/subscriptions/7760848c-794d-4a19-8cb2-52f71a21ac2b/resourceGroups/rg-platform-developer-portal-prd-uksouth" &&
      local.workload_cost_budget_policies["platform-developer-portal-Production"].start_date == "2026-10-01T00:00:00Z"
    )
    error_message = "Radar and IDP budget names, resource-group scopes and start dates must remain unchanged to avoid replacement."
  }

  assert {
    condition = (
      local.workload_cost_budget_policies["portal-core-Production"].resource_group_names == tolist(["rg-portal-core-prd-uksouth"]) &&
      local.workload_cost_budget_policies["portal-core-Production"].scope == "/subscriptions/32444f38-32f4-409f-889c-8e8aa2b5b4d1" &&
      local.subscription_cost_budget_policies["sub-platform-management"].budget_name == "budget-sub-platform-management" &&
      local.subscription_cost_budget_policies["sub-platform-management"].start_date == "2026-04-01T00:00:00Z"
    )
    error_message = "Workloads must have an explicit RG filter, while existing subscription identities remain unchanged."
  }

  assert {
    condition = (
      output.cost_budget_policies.workload_environments["invite-Production"].start_date == "2027-01-01T00:00:00Z" &&
      output.cost_budget_policies.workload_environments["invite-Production"].budget_name == "invite-prd-monthly" &&
      output.cost_budget_policies.workload_environments["invite-Production"].monthly_budget == 5 &&
      output.cost_budget_policies.workload_environments["invite-Production"].resource_group_names == tolist(["rg-invite-prd-swedencentral"])
    )
    error_message = "Invite's new budget must use its January start while retaining its amount, name and resource group filter."
  }
}

run "subscription_override" {
  command = plan

  variables {
    subscriptions = merge(var.subscriptions, {
      sub-platform-shared = merge(var.subscriptions["sub-platform-shared"], {
        monthly_budget = 1
        cost_budget = {
          actual_thresholds   = [75, 100]
          forecast_thresholds = []
          contact_emails      = ["costs@example.com"]
          budget_name         = "example-custom"
          start_date          = "2026-11-01T00:00:00Z"
        }
      })
    })
  }

  plan_options {
    target = [terraform_data.cost_budget_contract]
  }

  assert {
    condition = (
      local.subscription_cost_budget_policies["sub-platform-shared"].monthly_budget == 1 &&
      tolist(local.subscription_cost_budget_policies["sub-platform-shared"].actual_thresholds) == tolist([75, 100]) &&
      length(local.subscription_cost_budget_policies["sub-platform-shared"].forecast_thresholds) == 0 &&
      local.subscription_cost_budget_policies["sub-platform-shared"].contact_emails == tolist(["costs@example.com"]) &&
      local.subscription_cost_budget_policies["sub-platform-shared"].budget_name == "example-custom" &&
      local.subscription_cost_budget_policies["sub-platform-shared"].rationale == null
    )
    error_message = "Subscription policy overrides must replace defaults, allow amounts below workload totals and support an empty forecast alert list."
  }
}

run "reject_invalid_subscription_start_date" {
  command = plan

  variables {
    subscriptions = merge(var.subscriptions, {
      sub-platform-shared = merge(var.subscriptions["sub-platform-shared"], {
        cost_budget = merge(var.subscriptions["sub-platform-shared"].cost_budget, {
          start_date = "2026-11-02T00:00:00Z"
        })
      })
    })
  }

  plan_options {
    target = [terraform_data.cost_budget_contract]
  }

  expect_failures = [terraform_data.cost_budget_contract]
}

run "shared_default_does_not_override_explicit_budget_dates" {
  command = plan

  variables {
    cost_budget_defaults = {
      actual_thresholds   = [95]
      forecast_thresholds = [110]
      contact_emails      = ["frasermolyneux@mx-mail.io"]
      start_date          = "2027-02-01T00:00:00Z"
    }
  }

  plan_options {
    target = [terraform_data.cost_budget_contract]
  }

  assert {
    condition = (
      local.workload_cost_budget_policies["portal-core-Production"].start_date == "2026-11-01T00:00:00Z" &&
      local.workload_cost_budget_policies["platform-radar-Production"].start_date == "2026-10-01T00:00:00Z" &&
      local.workload_cost_budget_policies["invite-Production"].start_date == "2027-01-01T00:00:00Z" &&
      local.subscription_cost_budget_policies["sub-platform-management"].start_date == "2026-04-01T00:00:00Z"
    )
    error_message = "Changing shared date defaults must not change explicit workload or subscription policy dates."
  }
}

run "reject_duplicate_alerts" {
  command = plan

  variables {
    cost_budget_defaults = {
      actual_thresholds   = [50, 50, 100]
      forecast_thresholds = [100]
      contact_emails      = ["frasermolyneux@mx-mail.io"]
      start_date          = "2026-11-01T00:00:00Z"
    }
  }

  plan_options {
    target = [terraform_data.cost_budget_contract]
  }

  expect_failures = [terraform_data.cost_budget_contract]
}

run "reject_invalid_recipient" {
  command = plan

  variables {
    cost_budget_defaults = {
      actual_thresholds   = [95]
      forecast_thresholds = [110]
      contact_emails      = ["not-an-email"]
      start_date          = "2026-11-01T00:00:00Z"
    }
  }

  plan_options {
    target = [terraform_data.cost_budget_contract]
  }

  expect_failures = [terraform_data.cost_budget_contract]
}

run "reject_invalid_start_date" {
  command = plan

  variables {
    cost_budget_defaults = {
      actual_thresholds   = [95]
      forecast_thresholds = [110]
      contact_emails      = ["frasermolyneux@mx-mail.io"]
      start_date          = "2026-11-02T00:00:00Z"
    }
  }

  plan_options {
    target = [terraform_data.cost_budget_contract]
  }

  expect_failures = [terraform_data.cost_budget_contract]
}

run "reject_excessive_alert_count" {
  command = plan

  variables {
    cost_budget_defaults = {
      actual_thresholds   = [20, 40, 60, 80, 100]
      forecast_thresholds = [100]
      contact_emails      = ["frasermolyneux@mx-mail.io"]
      start_date          = "2026-11-01T00:00:00Z"
    }
  }

  plan_options {
    target = [terraform_data.cost_budget_contract]
  }

  expect_failures = [terraform_data.cost_budget_contract]
}

run "reject_out_of_range_threshold" {
  command = plan

  variables {
    cost_budget_defaults = {
      actual_thresholds   = [0, 1001]
      forecast_thresholds = []
      contact_emails      = ["frasermolyneux@mx-mail.io"]
      start_date          = "2026-11-01T00:00:00Z"
    }
  }

  plan_options {
    target = [terraform_data.cost_budget_contract]
  }

  expect_failures = [terraform_data.cost_budget_contract]
}

run "reject_nonpositive_subscription_budget" {
  command = plan

  variables {
    subscriptions = {
      invalid = {
        name            = "invalid"
        subscription_id = "00000000-0000-0000-0000-000000000001"
        environment     = "prd"
        monthly_budget  = 0
      }
    }
  }

  plan_options {
    target = [terraform_data.cost_budget_contract]
  }

  expect_failures = [var.subscriptions]
}

run "reject_subscription_budget_without_start_date" {
  command = plan

  variables {
    subscriptions = {
      invalid = {
        name            = "invalid"
        subscription_id = "00000000-0000-0000-0000-000000000001"
        environment     = "prd"
        monthly_budget  = 5
      }
    }
  }

  plan_options {
    target = [terraform_data.cost_budget_contract]
  }

  expect_failures = [var.subscriptions]
}

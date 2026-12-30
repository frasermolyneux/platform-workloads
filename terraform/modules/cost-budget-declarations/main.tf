locals {
  cost_budget_fields = ["monthly_budget", "actual_thresholds", "forecast_thresholds", "contact_emails", "rationale", "scope", "budget_name", "start_date"]

  valid = alltrue(flatten([
    for workload in var.workloads : concat(
      [!contains(keys(workload), "cost_budget") || try(
        length(setsubtract(keys(workload.cost_budget), local.cost_budget_fields)) == 0 &&
        can(regex("^[0-9]{4}-(0[1-9]|1[0-2])-01T00:00:00Z$", workload.cost_budget.start_date)) &&
        can(formatdate("YYYY-MM-DD", workload.cost_budget.start_date)),
        false
      )],
      [for environment in try(workload.environments, []) :
        !contains(keys(environment), "cost_budget") || try(
          length(setsubtract(keys(environment.cost_budget), local.cost_budget_fields)) == 0 &&
          can(regex("^[0-9]{4}-(0[1-9]|1[0-2])-01T00:00:00Z$", environment.cost_budget.start_date)) &&
          can(formatdate("YYYY-MM-DD", environment.cost_budget.start_date)),
          false
        )
      ]
    )
  ]))
}

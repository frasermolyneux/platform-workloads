run "accept_explicit_workload_and_environment_dates" {
  command = plan

  variables {
    workloads = [
      {
        cost_budget = {
          start_date = "2026-11-01T00:00:00Z"
        }
        environments = [
          {
            cost_budget = {
              start_date = "2027-01-01T00:00:00Z"
            }
          }
        ]
      }
    ]
  }

  assert {
    condition     = output.valid
    error_message = "Valid first-of-month UTC dates must be accepted at both declaration levels."
  }
}

run "reject_missing_workload_date_when_environment_overrides_it" {
  command = plan

  variables {
    workloads = [
      {
        cost_budget = {
          monthly_budget = 5
        }
        environments = [
          {
            cost_budget = {
              start_date = "2026-11-01T00:00:00Z"
            }
          }
        ]
      }
    ]
  }

  assert {
    condition     = !output.valid
    error_message = "An environment date must not make a workload budget declaration without its own date valid."
  }
}

run "reject_null_workload_date_when_environment_overrides_it" {
  command = plan

  variables {
    workloads = [
      {
        cost_budget = {
          start_date = null
        }
        environments = [
          {
            cost_budget = {
              start_date = "2026-11-01T00:00:00Z"
            }
          }
        ]
      }
    ]
  }

  assert {
    condition     = !output.valid
    error_message = "An environment date must not make a workload budget declaration with a null date valid."
  }
}

run "reject_invalid_workload_date_when_environment_overrides_it" {
  command = plan

  variables {
    workloads = [
      {
        cost_budget = {
          start_date = "2026-11-02T00:00:00Z"
        }
        environments = [
          {
            cost_budget = {
              start_date = "2026-11-01T00:00:00Z"
            }
          }
        ]
      }
    ]
  }

  assert {
    condition     = !output.valid
    error_message = "An environment date must not make an invalid workload budget date valid."
  }
}

run "reject_missing_environment_date_inherited_from_workload" {
  command = plan

  variables {
    workloads = [
      {
        cost_budget = {
          start_date = "2026-11-01T00:00:00Z"
        }
        environments = [
          {
            cost_budget = {
              monthly_budget = 5
            }
          }
        ]
      }
    ]
  }

  assert {
    condition     = !output.valid
    error_message = "An environment budget declaration must not inherit the workload date."
  }
}

run "reject_null_environment_date" {
  command = plan

  variables {
    workloads = [
      {
        cost_budget = {
          start_date = "2026-11-01T00:00:00Z"
        }
        environments = [
          {
            cost_budget = {
              start_date = null
            }
          }
        ]
      }
    ]
  }

  assert {
    condition     = !output.valid
    error_message = "An environment budget declaration must not inherit the workload date when its date is null."
  }
}

run "reject_invalid_environment_date" {
  command = plan

  variables {
    workloads = [
      {
        cost_budget = {
          start_date = "2026-11-01T00:00:00Z"
        }
        environments = [
          {
            cost_budget = {
              start_date = "2026-11-02T00:00:00Z"
            }
          }
        ]
      }
    ]
  }

  assert {
    condition     = !output.valid
    error_message = "Environment budget dates must be valid first-of-month UTC values."
  }
}

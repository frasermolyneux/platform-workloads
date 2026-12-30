environment = "prd"
location    = "uksouth"
instance    = "01"

status_monitoring_resource_ids = [
  "/subscriptions/7760848c-794d-4a19-8cb2-52f71a21ac2b/resourceGroups/rg-platform-sitewatch-func-prd-uksouth/providers/Microsoft.Insights/components/ai-platform-sitewatch-func-prd-uksouth",
  "/subscriptions/7760848c-794d-4a19-8cb2-52f71a21ac2b/resourceGroups/rg-platform-sitewatch-func-prd-eastus/providers/Microsoft.Insights/components/ai-platform-sitewatch-func-prd-eastus",
  "/subscriptions/7760848c-794d-4a19-8cb2-52f71a21ac2b/resourceGroups/rg-platform-sitewatch-func-prd-westeurope/providers/Microsoft.Insights/components/ai-platform-sitewatch-func-prd-westeurope",
  "/subscriptions/32444f38-32f4-409f-889c-8e8aa2b5b4d1/resourceGroups/rg-portal-core-prd-uksouth/providers/Microsoft.Insights/components/ai-portal-core-prd-uksouth",
  "/subscriptions/903b6685-c12a-4703-ac54-7ec1ff15ca43/resourceGroups/rg-geo-location-prd-swedencentral/providers/Microsoft.Insights/components/ai-geo-location-prd-swedencentral",
]

status_operator_user_principal_name = "fraser@molyneux.io"

subscription_id = "7760848c-794d-4a19-8cb2-52f71a21ac2b"

platform_workloads_backend_resource_group_name  = "rg-tf-platform-workloads-prd-uksouth-01"
platform_workloads_backend_storage_account_name = "sadz9ita659lj9xb3"

tags = {
  Environment = "prd",
  Workload    = "platform",
  DeployedBy  = "GitHub-Terraform",
  Git         = "https://github.com/frasermolyneux/platform-workloads"
}

cost_budget_defaults = {
  actual_thresholds   = [95]
  forecast_thresholds = [110]
  contact_emails      = ["frasermolyneux@mx-mail.io"]
  start_date          = "2026-11-01T00:00:00Z"
}

subscriptions = {
  sub-enterprise-devtest-legacy = {
    name            = "sub-enterprise-devtest-legacy"
    subscription_id = "1b5b28ed-1365-4a48-b285-80f80a6aaa1b"
    environment     = "dev"
    monthly_budget  = 5
    cost_budget = {
      start_date = "2026-04-01T00:00:00Z"
    }
  },
  sub-fm-geolocation-prd = {
    name            = "sub-fm-geolocation-prd"
    subscription_id = "d3b204ab-7c2b-47f7-8d5a-de19e85591e7"
    environment     = "prd"
    monthly_budget  = 5
    cost_budget = {
      start_date = "2026-04-01T00:00:00Z"
    }
  },
  sub-mx-consulting-prd = {
    name            = "sub-mx-consulting-prd"
    subscription_id = "655da25d-da46-40c0-8e81-5debe2dcd024"
    environment     = "prd"
    monthly_budget  = 5
    cost_budget = {
      start_date = "2026-04-01T00:00:00Z"
    }
  },
  sub-platform-connectivity = {
    name            = "sub-platform-connectivity"
    subscription_id = "db34f572-8b71-40d6-8f99-f29a27612144"
    environment     = "prd"
    monthly_budget  = 15
    cost_budget = {
      start_date = "2026-04-01T00:00:00Z"
      rationale  = "Operator-selected subscription alert allowance, independent of workload allowance totals."
    }
  },
  sub-platform-identity = {
    name            = "sub-platform-identity"
    subscription_id = "c391a150-f992-41a6-bc81-ebc22bc64376"
    environment     = "prd"
    monthly_budget  = 5
    cost_budget = {
      start_date = "2026-04-01T00:00:00Z"
    }
  },
  sub-platform-management = {
    name            = "sub-platform-management"
    subscription_id = "7760848c-794d-4a19-8cb2-52f71a21ac2b"
    environment     = "prd"
    monthly_budget  = 50
    cost_budget = {
      start_date = "2026-04-01T00:00:00Z"
      rationale  = "Operator-selected subscription alert allowance, independent of workload allowance totals."
    }
  },
  sub-platform-shared = {
    name            = "sub-platform-shared"
    subscription_id = "903b6685-c12a-4703-ac54-7ec1ff15ca43"
    environment     = "prd"
    monthly_budget  = 40
    cost_budget = {
      start_date = "2026-04-01T00:00:00Z"
      rationale  = "Operator-selected subscription alert allowance; notification incident costs are not a recurring baseline."
    }
  },
  sub-talkwithtiles-prd = {
    name            = "sub-talkwithtiles-prd"
    subscription_id = "e1e5de62-3573-4b44-a52b-0f1431675929"
    environment     = "prd"
    monthly_budget  = 5
    cost_budget = {
      start_date = "2026-04-01T00:00:00Z"
    }
  },
  sub-visualstudio-enterprise = {
    name            = "sub-visualstudio-enterprise"
    subscription_id = "6cad03c1-9e98-4160-8ebe-64dd30f1bbc7"
    environment     = "dev"
    monthly_budget  = 100
    cost_budget = {
      start_date = "2026-04-01T00:00:00Z"
      rationale  = "Operator-selected subscription alert allowance, independent of workload allowance totals."
    }
  },
  sub-visualstudio-enterprise-legacy = {
    name            = "sub-visualstudio-enterprise-legacy"
    subscription_id = "d68448b0-9947-46d7-8771-baa331a3063a"
    environment     = "dev"
    monthly_budget  = 5
    cost_budget = {
      start_date = "2026-04-01T00:00:00Z"
    }
  },
  sub-xi-demomanager-prd = {
    name            = "sub-xi-demomanager-prd"
    subscription_id = "845766d6-b73f-49aa-a9f6-eaf27e20b7a8"
    environment     = "prd"
    monthly_budget  = 5
    cost_budget = {
      start_date = "2026-04-01T00:00:00Z"
    }
  },
  sub-xi-portal-prd = {
    name            = "sub-xi-portal-prd"
    subscription_id = "32444f38-32f4-409f-889c-8e8aa2b5b4d1"
    environment     = "prd"
    monthly_budget  = 100
    cost_budget = {
      start_date = "2026-04-01T00:00:00Z"
      rationale  = "Operator-selected subscription alert allowance, independent of workload allowance totals."
    }
  },
  sub-finances-prd = {
    name            = "sub-finances-prd"
    subscription_id = "957a7d34-8562-4098-bb4c-072e08386d07"
    environment     = "prd"
    monthly_budget  = 5
    cost_budget = {
      start_date = "2026-04-01T00:00:00Z"
    }
  },
  sub-molyneux-me-dev = {
    name            = "sub-molyneux-me-dev"
    subscription_id = "ef3cc6c2-159e-4890-9193-13673dded835"
    environment     = "dev"
    monthly_budget  = 5
    cost_budget = {
      start_date = "2026-04-01T00:00:00Z"
    }
  },
  sub-molyneux-me-prd = {
    name            = "sub-molyneux-me-prd"
    subscription_id = "3cc59319-eb1e-4b52-b19e-09a49f9db2e7"
    environment     = "prd"
    monthly_budget  = 5
    cost_budget = {
      start_date = "2026-04-01T00:00:00Z"
    }
  }
}

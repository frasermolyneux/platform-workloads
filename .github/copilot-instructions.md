# Copilot Instructions

## Repository purpose

`platform-workloads` is the production-only Terraform source of workload identity, repository integration, RBAC, optional workload state infrastructure, and repository review governance. Other platform repositories consume its outputs through remote state.

## Terraform layout and ownership

- `terraform/workloads/**/*.json` is the workload and repository-governance catalog; `examples/` is excluded from discovery.
- `terraform/workloads.load.tf` loads and normalizes JSON into workload/environment keys.
- `terraform/azure-workloads.tf` and `terraform/azure-workloads.if-*.tf` create Azure AD, GitHub, and optional state resources.
- `terraform/azure-workloads.rbac.tf` manages delegated RBAC.
- `terraform/azure-workloads.rulesets.tf` owns the repository Copilot review baseline and merges it into enrolled `main-protection` rulesets.
- `terraform/outputs.tf` is a platform consumption contract.
- `terraform/backends/prd.backend.hcl` and `terraform/tfvars/prd.tfvars` are the only environment pair.

Select the exact Terraform CLI version in `terraform/.terraform-version`. Preserve the reviewed constraints in `terraform/providers.tf`, including the bounded Cloudflare range and the AzureRM, AzAPI, AzureAD, GitHub, Random, and Time provider boundaries.

Repository-governance entries can manage rulesets without managing repository lifecycle. Preserve the existing automatic Copilot review contract: exactly one `copilot_code_review` rule for enrolled repositories, with draft review and review-on-push disabled. Exceptions require the documented reason. Do not edit owned rulesets directly in GitHub.

## Validation and planning

Documentation and Copilot configuration changes require `git diff --check` and link review; they do not require a production plan.

For Terraform changes:

```pwsh
terraform -chdir=terraform fmt -check -recursive
terraform -chdir=terraform init -backend=false -lockfile=readonly
terraform -chdir=terraform validate
```

Run a state-backed production plan only for infrastructure-affecting changes:

```pwsh
terraform -chdir=terraform init -lockfile=readonly -reconfigure -backend-config=backends/prd.backend.hcl
terraform -chdir=terraform plan -var-file=tfvars/prd.tfvars
```

## Safety

- Do not change workload JSON, governance membership, provider constraints, backends, variables, resources, outputs, or state as collateral work.
- Preserve OIDC federation and never introduce client secrets.
- Treat JSON removal as destructive. Follow [decommissioning.md](../docs/decommissioning.md), including state detachment before deleting workload definitions.
- Preserve subscription aliases, raw ARM ID handling, `workload:` and `workload-rg:` helpers, and downstream output shapes.
- Do not apply, import, move, or remove state unless explicitly requested.
- Commit each root's `.terraform-version` and `.terraform.lock.hcl`. Select the exact root CLI pin before invoking Terraform; normal initialization uses `-lockfile=readonly`. Regenerate provider selections only in a reviewed dependency-update PR; never commit state, plans, or `.terraform/`.

See [architecture.md](../docs/architecture.md), [workload-configuration.md](../docs/workload-configuration.md), [developer-guide.md](../docs/developer-guide.md) (including [cross-repository changes](../docs/developer-guide.md#cross-repository-changes) for estate-wide work), and [consuming-platform-workloads-outputs.md](../docs/consuming-platform-workloads-outputs.md).

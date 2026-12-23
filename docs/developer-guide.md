# Developer Guide

Audience: senior engineers running and evolving platform-workloads Terraform.

## Environment Setup
- Select the exact Terraform CLI version in [`terraform/.terraform-version`](../terraform/.terraform-version); the compatibility constraint is in [`providers.tf`](../terraform/providers.tf).
- Azure CLI logged in (az login) and subscription set to match the tfvars backend/alias you plan to use.
- Environment variable: GITHUB_TOKEN with rights for the GitHub provider.
- The platform service principal must be Owner at / scope.

## Provider Dependency Policy

Commit each root's `.terraform-version` and `.terraform.lock.hcl`. Select the exact root CLI pin before invoking Terraform; normal initialization uses `-lockfile=readonly`. Regenerate provider selections only in a reviewed dependency-update PR; never commit state, plans, or `.terraform/`.

## Running Terraform Locally
1. From repository root: `cd terraform`
2. Initialize against the production backend:

```bash
terraform init -lockfile=readonly -backend-config="backends/prd.backend.hcl"
```

3. Plan:

```bash
terraform plan -var-file="tfvars/prd.tfvars"
```

4. Apply after review:

```bash
terraform apply -var-file="tfvars/prd.tfvars"
```

5. Keep formatting clean before committing: `terraform fmt -recursive`.

### Analysis catalog validation

After backend-disabled initialization, validate the scoped analysis contract without
Azure/GitHub provider reads:

```powershell
terraform -chdir=terraform test '-var-file=tfvars\prd.tfvars' '-filter=tests\repository-analysis.tftest.hcl'
```

This metadata-only test targets the built-in contract resource and checks catalog
dispositions, declared variables, private publication boundaries and exclusions.
It does not replace the full production state-backed plan or justify
targeted production applies. Analysis variables are configuration, not proof of
scanner execution or estate caller adoption.

### Repository standards validation

Validate the managed Checkov, analyzer, Sonar and ESLint declaration contract without provider reads:

```powershell
terraform -chdir=terraform test '-var-file=tfvars\prd.tfvars' '-filter=tests\repository-standards.tftest.hcl'
```

The test checks applicable public and private counts, deterministic profile
selection, the Trip Side Kick generated OpenAPI exception, Portal Server Agent fixture
exception, Geo Location vendor exclusions, exclusion of analysis
exemptions and `xi-*` repositories, and exact aggregate-catalog key/document parity.
It also verifies the `platform-devex` target and conservative encoded-size bound.
The aggregate is consumed from platform-devex's own `vars` context; per-target
variables remain projected for repository-local tooling and future use. The test
validates desired-state projection only; platform-devex reconciliation is a
separate rollout.

### Targeted Operations
- Validate a new workload file: `Get-Content terraform/workloads/platform/new-workload.json | ConvertFrom-Json`
- Plan a single resource to reduce noise: `terraform plan -var-file="tfvars/prd.tfvars" -target='github_repository.workload["portal-core"]'`
- Inspect generated resources: `terraform state show 'azuread_application.workload["geo-location-Development"]'`

## Working with Workloads
- Add JSON under terraform/workloads/{category}/; examples in terraform/workloads/platform/ and portal/ show production patterns.
- Choose the definition mode deliberately: environments create workload identity and integration resources; omitting environments creates a managed repository only; `github.manage_repository=false` manages policy on an existing repository only.
- Keep repository content, collaborator access, runtime configuration, and operator boundaries in the owning repository. `platform-workloads` manages only the resources modeled in the catalog.
- Files under terraform/workloads/examples/ are ignored by design.
- Reader is auto-added at the environment subscription; see [Role Assignments](role-assignments.md) for how existing entries are matched.
- Scope inputs accept aliases from var.subscriptions, raw ARM IDs, workload: and workload-rg: helpers (see docs/workload-configuration.md).

### Shared Invision skill

The canonical [Invision delivery and recovery skill](../.github/skills/invision-delivery-recovery/SKILL.md)
is a project skill in this repository. For discovery across local projects,
register the containing `.github/skills` directory from a stable, up-to-date
checkout using `copilot skill add <directory>`. This registers the directory
instead of copying the skill; update that checkout to receive changes.
The [CLI skill guide](https://docs.github.com/en/copilot/how-tos/copilot-cli/customize-copilot/add-skills)
documents reload and discovery. The [Copilot app guide](https://docs.github.com/en/copilot/how-tos/github-copilot-app/customize-github-copilot-app#adding-agent-skills)
states that CLI-configured skills are available in the app. A link alone does
not guarantee that a skill was loaded; verify discovery in the relevant session.

## Cross-repository changes

The shared [delivery workflow](https://github.com/frasermolyneux/.github/blob/main/docs/delivery-workflow.md) defines how estate-wide work is scoped, ordered, released and closed. This catalog supplies its repository list.

- The managed repositories are the manifests under `terraform/workloads/**/*.json` outside `examples/`, read from current `main`. Each manifest's top-level `name` is the GitHub repository name under `frasermolyneux`, including policy-only entries with `github.manage_repository: false`. From the root of a current `main` checkout:

  ```powershell
  Get-ChildItem terraform/workloads -Recurse -Filter *.json | Where-Object { $_.FullName -notmatch '[\\/]workloads[\\/]examples[\\/]' } | ForEach-Object { (Get-Content $_.FullName -Raw | ConvertFrom-Json).name } | Sort-Object
  ```

- Catalog fields describe what this stack manages, not what a repository builds, publishes or deploys: `repository_analysis` declares analysis inputs, `add_nuget_environment` creates a GitHub environment, and topics and descriptions are descriptive. Confirm outputs from the repository itself.
- Editing workload JSON is an infrastructure change. Follow the Terraform validation and production-plan steps in [Running Terraform Locally](#running-terraform-locally), and do not edit catalog entries as collateral work for another repository's change.
- Sequence the work using [Changes across repositories](https://github.com/frasermolyneux/.github/blob/main/docs/delivery-workflow.md#5-changes-across-repositories), keeping the whole estate moving:
  - Run scope, ownership and dependency discovery, and a baseline health check of each repository's `main` and open pull requests, in parallel with work on repositories that depend on nothing. Give each output one owner.
  - Before any affected publication, map each repository's actual outputs (package, shared action, image, application, template or documentation) and decide the release line and consumers it reaches.
  - As verified evidence arrives, start every owner whose dependencies are met instead of waiting for a phase to finish.
  - Keep one transient handoff per output in the coordinating session, not in a repository. Before an owner goes idle, record its next action and the event that resumes it.
  - After a change, recheck only the facts that changed, such as a head, a release tag or a check result, rather than repeating discovery.
  - Finish by reconciling the catalog list against those handoffs: each repository is verified, not applicable or blocked with the decision needed.
- When onboarding a new workload repository, carry this forward in that repository, not through the catalog: a one-line pointer to the delivery workflow in its `AGENTS.md` and, where Claude Code is used, a `CLAUDE.md` that imports it with `@AGENTS.md`. Existing repositories may not have the pointer. It adds no gate, and each repository's own instructions and documented exceptions still apply.

## CI Workflows
- `Build and Test` runs formatting, backend-disabled initialization, validation, selected Terraform contract tests and the GitHub App bootstrap tests for matching branch and path filters.
- `Feature Development` runs production-backed plans for matching feature branches.
- `PR Verify` plans non-draft pull requests. It runs on `opened`, `synchronize`, `reopened` and `ready_for_review`, so a draft is planned once it is marked ready. It has no label-driven behavior; add `labeled` or `unlabeled` only with a job that depends on labels.
- PR comments report status and change counts, not resource-level plan details. Review the Terraform Plan step's workflow logs for the complete plan.
- Plan and deploy jobs store saved plans in the production backend account's private `tfplan` container using OIDC. Storage failure fails the job and prevents deployment.
- Running Terraform PR plans are not cancelled by a new push; production jobs retain their shared concurrency group so state locks can be released normally.
- `Deploy Prd` applies qualifying changes pushed to `main`, and also runs on its schedule or by dispatch. Dependabot-triggered deployments fail explicitly; use a [new human dispatch on main](prerequisites.md#dependabot-pr-plans-for-platform-workloads), not a re-run.
- `Decommission State Rm` is the explicit repository-detachment operation used before deleting a managed repository definition.
Inspect `.github/workflows` for current triggers and required Production environment credentials before depending on them.

## Troubleshooting Quick Checks
- An orphaned Terraform state lock requires explicit operator approval after confirming its exact ID and that the owning job and other state writers have stopped. Do not disable locking or force-unlock an active operation.
- Permission failures: confirm the platform service principal is Owner at / (`az role assignment list --assignee <spn-object-id> --scope /`).
- Scope resolution errors: ensure the alias exists in tfvars/prd.tfvars or supply a full ARM ID.
- OIDC federation: Terraform registers both the legacy
  `repo:frasermolyneux/{repo}:environment:{Environment}` and immutable
  `repo:frasermolyneux@{owner_id}/{repo}@{repo_id}:environment:{Environment}`
  subject formats because GitHub selects the format based on repository creation
  and OIDC configuration. See
  [`azure-workloads.if-github.tf`](../terraform/azure-workloads.if-github.tf).
- Terraform state storage access: workload principals need Storage Account Key Operator Service Role, Storage Blob Data Contributor, and Reader on the storage account created per workload when configure_for_terraform is true.
- Each Terraform-enabled workload environment has private `tfstate` and `tfplan` containers in its storage account. Account-scoped blob grants also apply to both containers.
- Workload storage accounts enable blob versioning and account-level blob soft delete, covering both containers and other blobs in the account. This stack does not manage the separately bootstrapped platform-workloads backend's blob settings.
- A lifecycle rule scoped to `tfplan/` deletes old block blobs, snapshots and previous versions. Azure evaluates lifecycle rules asynchronously; see [`azure-workloads.if-terraform.tf`](../terraform/azure-workloads.if-terraform.tf) for the current retention settings.
- No lifecycle deletion applies to `tfstate` or its previous versions. Versioning can therefore increase storage usage over time; review state-version growth separately.

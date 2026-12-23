# Workload Configuration Reference

## Schema Overview

JSON files in `terraform/workloads/{category}/` form a shared workload and
repository catalog. Resources depend on the definition shape:

| Definition mode | Required shape | Managed resources |
| --- | --- | --- |
| Environment-backed workload | One or more `environments` | Managed GitHub repository plus per-environment identity, integrations, RBAC, and optional state infrastructure |
| Managed repository only | `github.manage_repository` omitted or `true`; no `environments` | GitHub repository settings, labels, rulesets and applicable analysis variables; no Azure workload resources |
| Policy-only repository | `github.manage_repository: false` | Rulesets, applicable analysis variables and explicitly opted-in existing Sonar token projection; no repository lifecycle management |

Repository-only governance entries use the same catalog under
`terraform/workloads/repository-governance/`. Setting
`github.manage_repository` to `false` leaves repository lifecycle and settings
outside Terraform while allowing repository rulesets to be reconciled through
the shared policy model. An explicit `add_sonarcloud_secrets` opt-in can also project
the existing Key Vault-backed Sonar token to the named repository without importing
its lifecycle or general settings. This keeps one repository catalog without importing
non-workload repositories into `github_repository.workload`. Applicable analysis metadata
uses the same lifecycle-safe repository-name resolution.

Omitting `environments` is intentional for repository-only definitions and
creates no Azure application, service principal, RBAC, state backend, or
remote-state output. Repository content, collaborators, runtime access, host
bindings, and application deployment configuration remain owned by the target
repository or its operational control plane.

Repository-only entries may declare a singular top-level `environment` string
as runtime inventory metadata (for example `Production` or `Staging`). Radar uses
this to validate authenticated deployment observations. It is not the plural
`environments` provisioning array: it creates no GitHub environment, Azure identity,
RBAC, state backend or remote-state environment output. The native host policy
still independently enrolls the service and its environment; catalog metadata
alone does not establish a deployed runtime.

## JSON Structure

```json
{
  "name": "workload-name",
  "github": {
    "description": "Description of the workload",
    "topics": ["azure", "terraform", "devops"],
    "visibility": "public",
    "has_downloads": false,
    "has_issues": true,
    "has_projects": false,
    "has_wiki": false,
    "auto_init": false,
    "is_template": false,
    "add_sonarcloud_secrets": false,
    "add_nuget_environment": false,
    "github_app": {
      "enabled": false,
      "app_id": null,
      "installation_id": null
    },
    "manage_repository": true,
    "repository_analysis": {
      "profile": {
        "version": "repository-analysis-v1",
        "languages": ["actions", "terraform"],
        "sonar": false
      },
      "sonar": null,
      "cadence": {
        "dailyFreshness": true,
        "fullRescanMaximumHours": 168,
        "defaultBranchCancellation": false,
        "dispatch": {
          "expectedRevision": true,
          "force": true,
          "defaultBranchOnly": true
        }
      }
    },
    "repository_policy": {
      "copilot_code_review": {
        "enabled": true,
        "exception_reason": null
      }
    }
  },
  "environments": [...]
}
```

The analysis profile above illustrates an Actions/Terraform repository. Classify
the actual maintained source when adding an entry; use a reasoned exemption for
an empty, archived, documentation-only or upstream-fork repository instead.

### Environment Configuration

Optional workload-level and environment-level `cost_budget` declarations set
monthly alerting allowances, notification thresholds and recipients. Environment
fields override workload defaults. See [cost budget policy](cost-budget-policy.md)
for the schema, scope rules and deployment order.
Every environment needs a budget or a non-empty `cost_budget_exemption` reason;
repository-only definitions have no Azure environment to budget.

```json
{
  "name": "Development",
  "subscription": "sub-visualstudio-enterprise",
  "connect_to_github": true,
  "configure_for_terraform": true,
  "add_deploy_script_identity": true,
  "role_assignments": {
    "assigned_roles": [
      { "roles": ["Contributor"] },
      {
        "scope": "/subscriptions/.../resourceGroups/...",
        "roles": ["DNS Zone Contributor"]
      }
    ],
    "rbac_admin_roles": [
      { "allowed_roles": ["Key Vault Secrets User"] }
    ]
  },
  "directory_roles": [...],
  "graph_api_permissions": ["AppRoleAssignment.ReadWrite.All"],
  "administrative_unit_roles": {
    "administrative_unit": "molyneux-io-dev",
    "roles": ["Groups Administrator"]
  },
  "requires_terraform_state_access": [...]
}
```

## Configuration Properties

### GitHub Section

| Property                 | Type    | Required | Default  | Description                                   |
| ------------------------ | ------- | -------- | -------- | --------------------------------------------- |
| `description`            | string  | Yes      | -        | GitHub repository description                 |
| `topics`                 | array   | Yes      | -        | GitHub repository topics                      |
| `visibility`             | string  | Yes for managed repositories and non-`xi-*` policy-only entries | - | Repository visibility (`public` or `private`) |
| `has_downloads`          | boolean | No       | `false`  | Enable downloads section                      |
| `has_issues`             | boolean | No       | `true`   | Enable issues tracking                        |
| `has_projects`           | boolean | No       | `false`  | Enable projects board                         |
| `has_wiki`               | boolean | No       | `false`  | Enable wiki                                   |
| `auto_init`              | boolean | No       | `false`  | Create an initial README commit for a new repository |
| `is_template`            | boolean | No       | `false`  | Mark the managed GitHub repository as a template |
| `add_sonarcloud_secrets` | boolean | No       | `false`  | Project the existing Key Vault-backed Sonar token to Actions and Dependabot, including explicit policy-only opt-ins |
| `add_nuget_environment`  | boolean | No       | `false`  | Create the `NuGet` publishing environment with `NUGET_USER=frasermolyneux` for trusted publishing; no API key is distributed |
| `github_app.enabled`     | boolean | No       | `false`  | Broker the organization-owned GitHub App credentials into the repository |
| `github_app.app_id`      | string  | When enabled | -     | GitHub App ID exposed as the `GH_APP_ID` repository variable |
| `github_app.installation_id` | string | When enabled | - | App installation ID exposed as the `GH_APP_INSTALLATION_ID` repository variable |
| `actions_runner.enabled` | boolean | No | `false` | Enroll a private repository in the ARC runner catalog |
| `actions_runner.host` | string | When enabled | - | Stable bare-metal host identifier that owns the isolated runner VM |
| `actions_runner.scale_set_name` | string | When enabled | - | Unique ARC scale-set label, projected as `ACTIONS_RUNNER` |
| `actions_runner.copilot_code_review` | boolean | When enabled | - | Also project the backwards-compatible `COPILOT_CODE_REVIEW_RUNNER` alias |
| `forum_release.production_allowed_actors` | string[] | No | - | GitHub logins allowed to run an Invision app's production forum release, projected as the JSON-array repository variable `INVISION_PRODUCTION_ALLOWED_ACTORS` |
| `manage_repository`      | boolean | No       | `true`   | Manage repository lifecycle/settings; set `false` for policy-only catalog entries |
| `repository_analysis` | object | Non-`xi-*` catalog rows | - | Validated source profile, scanner/build recipe and analysis cadence, or explicit applicability exemption |
| `repository_standards` | object | No | - | Optional bounded exceptions and resource-scoped controls for centrally managed repository standards; default profiles derive from `repository_analysis` |
| `repository_policy.copilot_code_review.enabled` | boolean | No | `true` | Enroll the repository in the automatic Copilot review baseline |
| `repository_policy.copilot_code_review.exception_reason` | string | No | - | Required explanation when automatic review is explicitly disabled |

When `github_app.enabled` is true, Terraform also writes the Key Vault-backed
App private key to the repository Actions secret `GH_APP_PEM`. Workflows should
mint short-lived installation tokens and request only the permissions needed
for that operation; they must not expose or persist the private key.

Dedicated service identities use `github.runtime_apps`, not the shared CI key.
See [Runtime GitHub Apps](runtime-github-apps.md) for the manifest bootstrap,
exact repository-scope verification, direct workload Key Vault storage and
non-secret registration metadata. Incomplete registrations create no Actions
variables; private keys are never imported into Terraform state.

Invision app repositories that release into `xi-forums-test` and `xi-forums`
declare `forum_release`. Release workflows must check both `github.actor` and
`github.triggering_actor` against
`fromJSON(vars.INVISION_PRODUCTION_ALLOWED_ACTORS)` before minting any
production credential. The allowlist is a workflow gate, not an authority
boundary: anyone who can change the workflow on `main` can change the check.
Add collaborators only with the owner's approval. The dedicated
`xi-forums-release` GitHub App key is held in the platform Key Vault secret
`xi-forums-release-app-pem`; Terraform creates its placeholder. Each
`forum_release` repository gets a `forum-release` environment, restricted to
`main`, holding `FORUM_RELEASE_APP_ID` and the `FORUM_RELEASE_APP_PEM` secret.
Terraform refuses to distribute the placeholder.

For initial provisioning or an authorized key rotation, authenticate the
downloaded private key against the dedicated App before uploading it to the
platform-workloads vault as `xi-forums-release-app-pem`, with content type
`application/x-pem-file`. Use the Azure CLI's `az keyvault secret set --file`
option so the key is not placed in command arguments, output, or source control.
Do not replace an existing key without first checking whether it already
matches. With the verified vault and local file selected:

```powershell
az keyvault secret set --vault-name <platform-workloads-vault> --name xi-forums-release-app-pem --file <private-pem-path> --encoding utf-8 --content-type application/x-pem-file --output none
```

Terraform reads the latest vault secret and distributes it through the
normal production plan and apply; the key is also held in Terraform state.
Do not write the three environment secrets independently. GitHub does not
reveal their values: use the managed deployment's resource results and a real
release workflow's authentication result as evidence, not secret existence
alone. In the reusable release workflow, the credential-consuming job must
declare `environment: forum-release`. Callers must also pass the secret by name
or inherit secrets at each reusable-workflow hop, as described in
[GitHub's reusable workflow documentation](https://docs.github.com/en/actions/how-tos/reuse-automations/reuse-workflows#using-inputs-and-secrets-in-a-reusable-workflow).

Release requests are not proof of installation. Record the source revision,
application version and package digest, and establish the installed application,
Invision core and PHP versions for the target at the relevant promotion stage.
Test delivery does not require production evidence. For test only, minor
Invision core and PHP version differences in the local rehearsal are accepted;
record the differences and assess compatibility risk. This does not relax
production requirements: establish production's versions and verify its
actual upgrade path before production promotion. Test success alone does not
prove the production upgrade. Verify the target's installation and a relevant
workload signal through authorized evidence. Repository access or a release
workflow does not itself authorize host access; follow the current
[platform-baremetal operational-access policy](https://github.com/frasermolyneux/platform-baremetal/blob/main/AGENTS.md#operational-access).

`invision-xtremeidiots`, `invision-donations`, and `portal-invision` require
pull requests to `main` and approval from `@frasermolyneux` for paths owned
by that account in `.github/CODEOWNERS`. New commits dismiss stale approvals.
The sole bypass is the repository admin role (`RepositoryRole` 5), in
`pull_request` mode. This deliberately lets the owner merge their own PR
without self-approval but does not permit direct pushes. The bypass applies
to the role, not the login; granting admin access would extend it.

The `main-protection` rulesets of `xi-forums-test` and `xi-forums` deliberately
have no bypass actors. Every change, including the owner's and the release
App's, lands only through a pull request with a passing Quality `validate`
check. Other repositories that declare an admin `RepositoryRole` bypass are not
the model for these forums.

`github.actions_runner` is the desired-state boundary for repository-scoped ARC
scale sets. The contract accepts private repositories only and routes workflow
jobs through the `ACTIONS_RUNNER` ephemeral runner label. Repositories using
Copilot review also receive the legacy purpose-specific alias.
`platform-baremetal` consumes the resulting remote-state output and owns the
isolated virtual machine, Kubernetes runtime, resource limits, credentials,
Docker-in-Docker mode, and network controls. The catalog never contains the
fine-grained GitHub token. `platform-baremetal-ns512615` remains deliberately
unenrolled, preserving an independent recovery and deployment path. The
`COPILOT_CODE_REVIEW_RUNNER` variable only publishes the review runner label;
the central repository ruleset independently governs whether Copilot code
review runs.

The public `actions` policy entry opts into the existing Sonar token broker as a
prerequisite for its repository-owned CI analysis replacement. This does not create
a credential, purchase a plan, import the repository, change visibility, enable a
new analyzer or disable Automatic Analysis. The owning analysis workstream must
separately accept and govern the caller and provider-method cutover.

### Repository analysis policy

`github.repository_analysis` is the catalog authority for each repository's
analysis declaration; [`azure-workloads.repository-analysis.tf`](../terraform/azure-workloads.repository-analysis.tf)
validates the supported contract.
It contains `profile` (`repository-analysis-v1`, actual source languages, Sonar selection
and optional reasoned exemption), `sonar` (scanner/build declarations or `null`) and
`cadence` (daily freshness, a 168-hour maximum full-rescan age and exact-revision,
force-capable, default-branch-only dispatch). Exemptions require a kind, reason and
re-evaluation condition and retain `sonar`/`cadence: null`.

Terraform validates every non-`xi-*` row before creating analysis variables. It projects
`REPOSITORY_ANALYSIS_PROFILE` and `REPOSITORY_ANALYSIS_CADENCE` only to applicable
repositories; substantive public Sonar targets also receive
`REPOSITORY_ANALYSIS_SONAR_RECIPE` and `REPOSITORY_ANALYSIS_BUILD`. SDK selections,
Framework absent-test policy, original CMake arguments and static-site non-testing
dispositions remain declared, not inferred from successful commands.

These variables contain configuration, never credentials, source excerpts or findings.
Private repositories select permitted local analysis and no public Sonar recipe.
Runtime selection must still recheck live visibility and execution/publication entitlement;
a catalog visibility value is not authorization. Exempt and excluded repositories receive
no analysis-variable writes, and policy-only entries are not lifecycle-imported.

Projection does not install a caller, activate a scanner, change provider methods, modify
rulesets, merge identity or deployment triggers, or claim current analysis acceptance.
The owning alignment workstream separately governs immutable caller adoption and bootstrap.
No new Azure identity, RBAC, subscription, environment or cost-bearing resource is needed.

### Repository standards policy

Applicable non-`xi-*` repository analysis profiles receive one
`REPOSITORY_STANDARDS` Actions variable. Analysis exemptions receive no standards
variable. [`azure-workloads.repository-standards.tf`](../terraform/azure-workloads.repository-standards.tf)
is authoritative for profile selection, constraints and allowed exceptions.
The JSON contract is `repository-standards-v1` with a `managedFiles.checkov`
entry at `checkov-v1`. Profiles declaring `csharp` additionally receive the
`dotnet-editorconfig-v1` `curated-low-noise` and `actionable-only` profiles.
Sonar-enabled profiles receive `sonar-policy-v1` with `actionable-only` and
`common-vendor-assets`; JavaScript or TypeScript profiles receive the
`eslint-ignore-v1` `common-vendor-assets` profile.

Terraform also projects the complete deterministic repository-name-to-contract map
to `platform-devex` as `REPOSITORY_STANDARDS_CATALOG`. The platform-devex reconciler
reads that aggregate from its own `vars` context, while the per-target
`REPOSITORY_STANDARDS` variables remain available for repository-local tooling and
future consumers. Contract validation requires exact key parity, valid documents,
`platform-devex` applicability, and a conservative 48,000-byte maximum encoded size.

Every applicable repository receives the `base` profile. Repositories whose declared
analysis languages include `terraform` or `bicep` additionally receive, in order,
`cost-optimised`, `public-endpoints`, `app-service-standard`, and
`central-observability`. Workload JSON cannot arbitrarily replace this profile selection.

An infrastructure repository may set
`github.repository_standards.checkov.resource_scoped_checks` alongside `exceptions`
to a unique list containing only `CKV_AZURE_225` and/or `CKV_AZURE_109`. These select
`cost-optimised-resource-scoped` and `public-endpoints-resource-scoped`, respectively,
in the original profile slots. Each variant preserves every original exemption except
the named control, which remains enforced unless an individual resource carries a
reviewed inline Checkov exception. Baremetal selects the latter for workload secret
vaults, retaining management/runtime vault firewall checks; Sitewatch selects the
former for its FC1-only exception, retaining checks on other service plans. Other
repositories keep their original profiles. These controls are not global exceptions.

Exceptional generated content may declare only
`github.repository_standards.checkov.exceptions`. Each list item must contain exactly
`rule` and `reason`. The only approved rules are `CKV_OPENAPI_21` and `CKV_SECRET_6`.
The trimmed reason must contain 10 to 600 characters without U+0000-U+001F,
U+007F-U+009F, U+2028, U+2029, U+FFFE, or U+FFFF. This includes tabs, line
breaks, and all C0/C1 controls. Terraform HCL strings and `jsondecode` expose
Unicode scalar values, so unpaired UTF-16 surrogates are not representable at
this producer boundary. Exceptions are sorted deterministically before projection.

The editorconfig profiles are fixed by declared source language rather than workload
overrides. They own a marked section in repository `.editorconfig` files and suppress
the reviewed documentation, convention, modernisation and micro-performance backlog.
Compiler, nullability, cancellation, resource-lifetime, test-lifecycle, reliability and
security diagnostics remain enabled. Repository-specific formatting, generated-code
handling and stricter rule choices outside the marked section remain repository-owned.

The Sonar rule profiles are also fixed. A Sonar-enabled workload may add
`github.repository_standards.sonar.exclusions` only for reviewed third-party or generated
paths. Each item contains exactly `pattern` and `reason`; patterns are safe relative globs
without traversal, commas, backslashes or whitespace, and reasons are trimmed and bounded
to 10–240 characters. Exclusions are sorted deterministically. The current targeted
exception covers Geo Location's vendored theme sources and generated stylesheet; maintained
Portal Repository API clients remain analyzed.

The ESLint profile is selected only from declared JavaScript or TypeScript languages and
excludes package-manager, vendor, `wwwroot/lib` and minified JavaScript assets. First-party
DOM and injection findings remain visible.

This stack declares desired state only. It does not install or activate the separate
platform-devex reconciliation workflow; that behavior becomes active only after its
own implementation is merged and deployed.

### Repository policy defaults

Cataloged repositories receive the automatic Copilot review baseline by
default. The baseline adds `copilot_code_review` to `main-protection` with
`review_draft_pull_requests = false` and `review_on_push = false`, so Copilot
reviews once when a pull request becomes ready for review. If an enrolled
repository has no `main-protection` ruleset, Terraform creates a minimal
ruleset targeting `~DEFAULT_BRANCH` that contains only the Copilot rule.

Set `repository_policy.copilot_code_review.enabled` to `false` for archived,
empty, external/upstream, generated/documentation-only, or otherwise
exceptional repositories. Include `exception_reason` so the decision remains
auditable. Do not add a repository-only catalog entry merely to broaden
platform-workloads ownership; entries must be approved for central policy
management.

#### Baremetal collaborator governance

`platform-baremetal` explicitly has no `main-protection` bypass actors:
administrators and automation must use pull requests, pass the existing required
checks on an up-to-date branch, and resolve review threads. Human approval remains
at zero so the sole human maintainer is not locked out; automatic Copilot review
is not a human approval. Bot auto-merge continues through the normal checks,
without an administrator bypass.

This ruleset does not isolate deployment credentials from repository writers.
Development PR plans, labelled Development applies and optional Production PR
plans currently share the deployment environments and their write-capable
credentials. This privileged PR-workflow trust is retained deliberately for
self-service: identities, RBAC, credentials and environment access are unchanged.
Do not treat repository Write access as proposal-only access.

Baremetal's `CODEOWNERS` routes review requests for delivery-sensitive paths;
code-owner approval and human approval are not mandatory merge requirements.
Existing automated checks and thread resolution still apply to all actors.
Required environment reviewers are unavailable for this private repository on
GitHub Pro; see GitHub's [environment protection availability](https://docs.github.com/en/actions/reference/workflows-and-actions/deployments-and-environments).
Do not add main-only deployment-environment restrictions as collateral
hardening: they would block the current PR plans and labelled Development apply.

### Repository onboarding decisions

Before adding a definition:

1. Use an environment-backed workload only when this stack must create workload
   identity, integration, RBAC, or state resources.
2. Use a managed repository-only definition when Terraform should create and
   retain the repository but the repository is data-only or has no Azure
   environment.
3. Use a policy-only definition only for an existing repository whose lifecycle
   and general settings must remain outside this stack.
4. Record operator access and operational ownership in the target repository;
   this catalog does not manage collaborators or grant access to platform
   namespaces.

`platform-baremetal-ns512615` is the current managed repository-only pattern:
it is a private, data-only delegated-operations repository. Its lack of
`environments` prevents accidental creation of workload identities or Azure
infrastructure.

### Environment Section

| Property                          | Type    | Required | Description                                                                                                            |
| --------------------------------- | ------- | -------- | ---------------------------------------------------------------------------------------------------------------------- |
| `name`                            | string  | Yes      | Environment name (e.g., `Development`, `Production`)                                                                   |
| `subscription`                    | string  | Yes      | Subscription alias (e.g., `sub-visualstudio-enterprise`)                                                               |
| `connect_to_github`               | boolean | No       | Create GitHub environment and OIDC federation                                                                          |
| `container_registry_name`         | string  | No       | Project the reviewed registry name as `WORKLOAD_ACR_NAME` for an OIDC image publisher; registry RBAC remains owned by `platform-registry` |
| `configure_for_terraform`         | boolean | No       | Create Terraform storage with private `tfstate` and `tfplan` containers                                               |
| `add_deploy_script_identity`      | boolean | No       | Create managed identity for deployment scripts                                                                         |
| `role_assignments`                | object  | No       | Azure RBAC role assignments (roles, RBAC admin rules)                                                                  |
| `directory_roles`                 | array   | No       | Entra ID directory roles                                                                                               |
| `graph_api_permissions`           | array   | No       | Microsoft Graph application permissions to assign (e.g., AppRoleAssignment.ReadWrite.All, Application.Read.All)        |
| `administrative_unit_roles`       | object  | No       | Administrative Unit key and Entra ID roles scoped to it (e.g., Groups Administrator)                                 |
| `requires_terraform_state_access` | array   | No       | Workload state dependencies as names for the same environment or objects with explicit `workload` and `environment`    |
| `cloudflare_tokens`               | array   | No       | Cloudflare API tokens to create and inject as GitHub environment secrets (see [Cloudflare Tokens](#cloudflare-tokens)) |

### Role Assignments

Environment-level `role_assignments`:

```json
{
  "assigned_roles": [
    { "roles": ["Contributor", "Key Vault Secrets Officer"] },
    { "scope": "/subscriptions/.../resourceGroups/rg-foo", "roles": ["DNS Zone Contributor"] }
  ],
  "rbac_admin_roles": [
    { "allowed_roles": ["Key Vault Secrets User"] }
  ]
}
```

- If `scope` is omitted, the environment `subscription` is used.
- A `Reader` assignment is automatically added on the environment subscription; if an entry uses the environment's subscription alias (or omits its scope), `Reader` is merged into its roles.
- `assigned_roles.roles` accept any Azure RBAC role name.
- `graph_api_permissions` are applied to the workload service principal (and deploy script identity when enabled) against Microsoft Graph; values must match Graph app role values such as `AppRoleAssignment.ReadWrite.All` or `Application.Read.All`.
- Scope input options (case-insensitive prefixes):
  - Raw ARM IDs starting with `/` are passed through for environment-level assignments and RBAC administrator entries. Resource-group `assigned_roles` accepts raw IDs beginning with `/subscriptions/`.
  - `sub:<alias>` resolves to a subscription from `var.subscriptions` (e.g., `sub:sub-visualstudio-enterprise`).
  - `/subscriptions/...` uses a raw ARM ID (any level: subscription, RG, or resource).
  - `workload:<workload>/<Environment>` targets another workload environment’s subscription (e.g., `workload:portal-core/Production`).
  - `workload-rg:<workload>/<Environment>/<rg-name>/<location>` targets a workload resource group after templating (e.g., `workload-rg:portal-core/Production/rg-portal-core-prd-app-uksouth/uksouth`).
  - Unprefixed subscription aliases remain supported for backward compatibility.
- `rbac_admin_roles.allowed_roles` list the roles that the workload principal may assign; scope resolution uses the options above.
- Environment `assigned_roles` apply to the workload service principal and, when `add_deploy_script_identity` is enabled, also to the deploy script identity. Resource-group `assigned_roles` and `rbac_admin_roles` at either level apply only to the workload service principal.

Sitewatch's Flex Consumption runtime requires `Storage Blob Data Owner` on its
own host storage account. Its CI delegation allows that role alongside the
existing blob contributor, queue contributor and secrets reader roles, only
within its existing Development and regional Production resource groups.
The owning workload stack creates the storage-scoped runtime assignment; this
catalog allowance is not a direct data-plane grant or subscription delegation.

`requires_terraform_state_access` entries use the current environment by default:

```json
"requires_terraform_state_access": [
  "platform-monitoring",
  {
    "workload": "platform-registry",
    "environment": "Production"
  }
]
```

Use the object form only for an intentional cross-environment state dependency.
Both forms grant `Storage Blob Data Reader` on the target workload environment's
Terraform state storage account when that account exists in the configuration.
Missing or non-Terraform-enabled targets are skipped, not granted access; check
the target and the plan when adding a dependency.

Resource group `role_assignments` follow the same shape inside each `resource_groups` entry. If `scope` is omitted for a resource group role assignment, the resource group ID is used by default.

### Dependabot PR credentials

Declare the PR credential at its source, not as a second list of secrets.
The [PR credential selection](../terraform/azure-workloads.pr-credentials.tf)
drives repository Dependabot secrets from the same names and sources used by
Actions, except where a dedicated read-only token is configured. When adding
a credential, check the actual PR job, its environment and any reusable
workflow inputs. Do not copy deploy-only credentials, runtime App keys or
`GH_APP_PEM` used by separate trusted workflows.

- `github.add_sonarcloud_secrets` includes `SONAR_TOKEN` in both stores,
  including policy-only repositories.
- Connected environments with `add_deploy_script_identity` publish
  `AZURE_DEPLOY_SCRIPT_IDENTITY` to Actions. Only Development supplies the
  repository Dependabot value.
- For [Cloudflare tokens](#cloudflare-tokens), set `pr_validation: true`
  only with approval to share the actual Actions token with Dependabot.
  Otherwise keep the default `false`. Prefer a dedicated `dependabot_only`
  read token when it satisfies the plan. The flags are mutually exclusive.

[Dependabot-triggered PRs](https://docs.github.com/en/code-security/reference/supply-chain-security/troubleshoot-dependabot/dependabot-on-actions#accessing-secrets)
use the same `secrets.NAME` syntax but cannot read Actions repository or
environment secrets. There is **one Dependabot value per repository and
case-insensitive name**, not per environment. Duplicate sources fail planning.
Every eligible Dependabot job in the repository can reference that value;
the original job's environment, paths and labels do not protect the copy.
Review this exposure and the full production plan on every enrolment.
Terraform updates both destinations when the shared source rotates.

The automatic `GITHUB_TOKEN` is separate and defaults to read-only for
Dependabot. Secret projection does not grant job permissions. Azure
[OIDC](https://docs.github.com/en/actions/reference/security/oidc) requires
effective `id-token: write`, admission to the job environment and a matching
federated subject. The existing legacy and immutable repository/environment
subjects do not depend on the PR author. Keep the Azure environment variables
and federation; do not add client secrets or a bot-specific subject.
See [manual bootstrap](prerequisites.md#manual-github-bootstrap) for this stack.

### Cloudflare Tokens

Environment-level `cloudflare_tokens` create scoped Cloudflare API tokens and inject them as GitHub environment secrets.
An optional `secret_name` selects a separate destination (default
`CLOUDFLARE_API_KEY`); destinations must be unique within an environment. This
allows separate deployment and runtime tokens without broadening an existing
credential or overwriting it:

```json
{
  "cloudflare_tokens": [
    {
      "name_suffix": "cert-rotation",
      "policies": [
        {
          "permission_groups": ["DNS Write", "Zone Read"],
          "zone": "example.com"
        }
      ]
    }
  ]
}
```

- Each token is created with name `spn-{workload}-{env}-{name_suffix}`.
- The token value is injected as the configured `secret_name`, or `CLOUDFLARE_API_KEY` by default.
- `permission_groups` must be valid Cloudflare permission group names for the selected resource scope.
- `zone` (single domain) or `zones` (array of domains) selects the Cloudflare zone(s) the policy applies to. Prefer `zones` to group many domains into one policy — Cloudflare limits a token to **10 policies**, so one policy per domain does not scale.
- Account-level permissions instead use `account_from_zone`: the name of an existing zone whose account is discovered at plan time. The policy grants only its named permission groups on that account, not zone permissions or access to other accounts. Use exactly one of `zone`, `zones`, or `account_from_zone` per policy; every policy in a token must resolve to the same account.
- Load balancers require a zone-scoped `Load Balancers Write` policy; their monitors and pools require a separate account-scoped `Load Balancing: Monitors and Pools Write` policy. These are not billing permissions, and provisioning a token does not activate a subscription or change DNS. Account scope covers all monitors and pools in that account, so do not combine unrelated account permissions into the policy.
- All policies use `allow` effect by convention.
- The environment must have `connect_to_github: true` for the secret to be injected.
- `pr_validation: true` also publishes that environment's token to Dependabot. Production `platform-status-web` (edge) and `trip-side-kick` (DNS) share `CLOUDFLARE_API_KEY` for provider access. `platform-baremetal` shares the two named Production tokens below because its optional PR plan compares actual Key Vault inputs; substituting read-only values would incorrectly plan rotations.
- A Development token with `dependabot_only: true` is published as a repository Dependabot secret instead of an Actions environment secret. The repository-level secret is available to Dependabot plans in either environment; grant only the read permissions and zones those plans need. Secret names must be unique within the repository.
- Production provisioning requires `CLOUDFLARE_API_KEY` and `CLOUDFLARE_EMAIL` environment secrets on platform-workloads. Its Dependabot PR plans use a separate read-only `CLOUDFLARE_API_TOKEN` (see [prerequisites](prerequisites.md#dependabot-pr-plans-for-platform-workloads)).

The platform-connectivity Production deployment token grants DNS, zone settings,
WAF, cache rules, configuration rules, Single Redirects, and Page Rules
permissions uniformly across its explicitly listed zones (`Cache Settings Write`
and `Config Settings Write` cover the respective rules). This broadens the
impact of a compromised token to those capabilities on every listed zone;
permission does not establish resource ownership. Configuration must still
respect other stacks' DNS records, status-edge configuration rules, and
runtime-owned Workers routes. A separate zone policy grants `Bot Management Read`
and `Bot Management Write` only on `xtremeidiots.com`, not the other listed zones.
Its Workers Scripts permission remains account-scoped; account-level products and
new Cloudflare capabilities require separate review.

The platform-baremetal Production environment uses `CLOUDFLARE_ACME_DNS_API_TOKEN`
for ACME DNS challenges on `xtremeidiots.com`, `xtremeidiots.net`, and
`mxstatus.io`. `CLOUDFLARE_MAINTENANCE_TRAFFIC_API_TOKEN` is a separate token
for maintenance routes and account analytics, scoped to the configured traffic
zones, including `molyneux.io`, `talkwithtiles.com`, `tripsidekick.app`, and
`tripsidekick.net`. These are distinct from the
platform-workloads provider's Global API Key and platform-status-web's edge token.

## Examples

See `terraform/workloads/{platform,portal,geo-location}/` for production configurations.

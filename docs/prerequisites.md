# Prerequisites

## Service Principal Configuration

1. **App Registration**: `spn-platform-workloads-production`
   - Entra ID: Global Administrator role
   - RBAC: Owner at `/` scope (required for cross-subscription role assignments)

2. **Federated Credential**: GitHub Actions deploying Azure resources
   - Subject: `repo:frasermolyneux/platform-workloads:environment:Production`

3. **GitHub Environment Variables and Secrets** (`Production`):

| Variable                     | Purpose                                           |
| ---------------------------- | ------------------------------------------------- |
| `AZURE_CLIENT_ID`            | App registration client ID                        |
| `AZURE_SUBSCRIPTION_ID`      | Management subscription ID                        |
| `AZURE_TENANT_ID`            | Entra tenant ID                                   |

| Secret                       | Purpose                                           |
| ---------------------------- | ------------------------------------------------- |
| `TERRAFORM_GITHUB_TOKEN`     | GitHub provider authentication                    |
| `CLOUDFLARE_API_KEY`         | Cloudflare Global API Key                         |
| `CLOUDFLARE_EMAIL`           | Cloudflare account email                          |

4. **Saved plan storage**: The separately bootstrapped production backend
   storage account must have a private `tfplan` container. The Production OIDC
   identity needs Storage Blob Data Contributor access to that container; the
   existing account-scoped grant also satisfies this requirement.

## Manual GitHub bootstrap

### Dependabot PR plans for platform-workloads

The owner must add **two new read-only repository Dependabot secrets** under
Settings > Secrets and variables > Dependabot in `platform-workloads`.
Do not copy the Production PAT, Global API Key or email. This stack does not
provision its own provider credentials. Rotate these tokens independently.

| Dependabot secret | Input to [PR Verify](../.github/workflows/pr-verify.yml) |
| --- | --- |
| `TERRAFORM_GITHUB_TOKEN` | Fine-grained PAT for `frasermolyneux`, **All repositories**, read-only. Passed to the GitHub provider as `GITHUB_TOKEN`, distinct from the automatic job token. |
| `CLOUDFLARE_API_TOKEN` | User API token for the same Cloudflare user that owns the managed tokens. **User > API Tokens: Read** and **Zone > Zone: Read** on **all zones**. |

The PAT must cover repository metadata, settings and vulnerability alerts,
rulesets, labels, Pages where enabled, environments, Actions secrets and
variables, and Dependabot secret metadata. Use [GitHub's read permissions](https://docs.github.com/en/rest/authentication/permissions-required-for-fine-grained-personal-access-tokens)
for Metadata, Administration, Issues, Pages, Actions, Environments, Secrets,
Variables and Dependabot secrets. Do not grant write access.
Cloudflare token refresh and [permission group discovery](https://developers.cloudflare.com/api/user/tokens/permission-groups/methods/list/)
use the user permission; [zone lookup](https://developers.cloudflare.com/api/zones/methods/list/)
uses Zone Read.

These are **repository-wide** credentials. Other eligible Dependabot
jobs can reference them without entering Production. GitHub does not pass
Actions environment secrets to Dependabot-triggered PRs. Review the
[PR credential convention](workload-configuration.md#dependabot-pr-credentials)
before adding credentials. Verify names only; never log values.

PR Verify selects the token only for `github.actor == 'dependabot[bot]'`.
Other actors retain the Production key and email. Omit unused authentication
variables rather than setting them to empty strings: the pinned SDK builds
headers for variables that are present. PR Verify plans only; [Deploy Prd](../.github/workflows/deploy-prd.yml)
excludes the Dependabot actor and uses Production credentials on a separate
run. The trigger actor, not the PR author, determines this boundary.
A qualifying human merge can still deploy normally.

If Dependabot triggers Deploy Prd, the workflow **fails** before entering
Production. After checking the current `main` revision and its reviewed plan,
a human must start **Actions > Deploy Prd > Run workflow > main**
(`workflow_dispatch`) to use Actions secrets. Do not re-run the failed run:
[re-runs retain the original actor's privileges](https://docs.github.com/en/actions/how-tos/manage-workflow-runs/re-run-workflows-and-jobs).
Also check that a run actually started after an automated merge:
[pushes made with `GITHUB_TOKEN` do not trigger push workflows](https://docs.github.com/en/actions/how-tos/write-workflows/choose-when-workflows-run/trigger-a-workflow#triggering-a-workflow-from-a-workflow).
Use the same human dispatch if a qualifying merge has no deployment.

Do not duplicate `AZURE_CLIENT_ID`, `AZURE_SUBSCRIPTION_ID` or `AZURE_TENANT_ID`
as Dependabot secrets. PR Verify reads the Production **variables** above and
uses OIDC. Read-only provider tokens do **not** restrict the Production Azure
identity: the plan still locks state and uploads a saved plan.

### Automatically delete head branches

In `platform-workloads`, `actions`, `.github` and `41-bovet-street`, enable
Settings > General > Pull Requests > **Automatically delete head branches**.
These policy-only entries set `github.manage_repository: false`, so Terraform
does not own their general settings. Lifecycle-managed repositories already set
`delete_branch_on_merge = true`. This setting affects future merges, not
existing stale branches. Do not import repositories or edit their rulesets
to enable it.

## Owner Role Assignment

```powershell
az role assignment create --scope '/' --role 'Owner' `
  --assignee-object-id $(az ad sp list --display-name "spn-platform-workloads-production" --query '[].id' -o tsv) `
  --assignee-principal-type ServicePrincipal
```

## Key Vault Tokens

The following tokens must be stored in the platform-workloads Key Vault. First-time runs fail if referenced secrets don't exist.

| Secret Name                            | Purpose                                                                                                         |
| -------------------------------------- | --------------------------------------------------------------------------------------------------------------- |
| `sonarcloud-token`                     | SonarCloud token injected into workload GitHub secrets (for workloads with `add_sonarcloud_secrets`)             |

Terraform also creates a `github-app-pem` placeholder whose value is managed
outside Terraform. Replace it with the shared App's private key before enabling
the shared GitHub App integration. See [`key_vault.tf`](../terraform/key_vault.tf).

## Cloudflare Authentication

Production deployment and non-Dependabot plans use the Global API Key.
Dependabot PR plans use the separate [read-only user token](#dependabot-pr-plans-for-platform-workloads)
instead. An account-only token cannot supply the required user-level access.

Add these as GitHub environment secrets on the `Production` environment of `platform-workloads`:

| Secret             | Value                                                        |
| ------------------ | ------------------------------------------------------------ |
| `CLOUDFLARE_API_KEY` | Global API Key from [Cloudflare dashboard](https://dash.cloudflare.com/profile/api-tokens) |
| `CLOUDFLARE_EMAIL`   | The email address associated with the Cloudflare account     |

The Global API Key is used by Terraform to create scoped, per-workload API tokens with minimal permissions (e.g., DNS Write on a specific zone).

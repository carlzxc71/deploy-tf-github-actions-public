# deploy-tf-github-actions-public

A minimal example showing how to run **Terraform against Azure from GitHub Actions** using **OIDC federated credentials** — no client secrets, no service principal passwords stored anywhere.

The example deploys a single empty Azure resource group, but the plumbing (remote state in Azure Storage, OIDC login, plan-on-PR / apply-on-merge workflows) is the reusable bit.

## How it works

| Piece | Purpose |
|---|---|
| `scripts/create-tf-backend.sh` | One-shot bootstrap: creates the tfstate storage account, a User-Assigned Managed Identity (UAMI), GitHub OIDC federated credentials, and the role assignments. |
| `main.tf` / `variables.tf` | The Terraform config you actually want to apply. |
| `.github/workflows/plan.yml` | Runs `terraform plan` on every PR to `main`. |
| `.github/workflows/apply.yml` | Runs `terraform apply` on every push to `main`. |

Authentication flow: GitHub Actions requests an OIDC token → Azure trusts that token via the federated credential on the UAMI → the workflow gets an Azure access token without any stored secret.

## Prerequisites

- An Azure subscription you can create resources in.
- The [Azure CLI](https://aka.ms/azcli), logged in (`az login`) and pointed at the right subscription (`az account set --subscription <id>`).
- A GitHub repo (this one, forked) where you can create environments and variables.

## Setup

### 1. Fork this repo

You need your own fork so you can configure GitHub Actions variables and environments.

### 2. Create the GitHub environments

In your fork, go to **Settings → Environments** and create two environments:

- `terraform-plan`
- `terraform-apply`

(Optionally add a required reviewer on `terraform-apply` so applies are gated.)

These names match the OIDC subject claims the bootstrap script will federate against, and the `environment:` keys in the workflows.

### 3. Run the bootstrap script

```bash
GITHUB_REPO=mehmetnuricetin/deploy-tf-github-actions-public./scripts/create-tf-backend.sh
```

Optional overrides (all have defaults):

```bash
RESOURCE_GROUP=my-tfstate-rg \
LOCATION=westus2 \
STORAGE_ACCOUNT=mytfstate12345 \
GITHUB_REPO=myorg/myrepo \
./scripts/create-tf-backend.sh
```

The script prints, at the end, the three values you need for GitHub plus the Terraform backend block.

### 4. Configure GitHub Actions variables

In your fork, go to **Settings → Secrets and variables → Actions → Variables** and add (as repository **variables**, not secrets — these aren't sensitive):

| Variable | Value |
|---|---|
| `AZURE_CLIENT_ID` | UAMI client id (from script output) |
| `AZURE_TENANT_ID` | Your tenant id (from script output) |
| `AZURE_SUBSCRIPTION_ID` | Your subscription id (from script output) |

### 5. Wire the values into the workflows

The workflows in `.github/workflows/` currently contain `(update this)` placeholders. Replace them with the variable references and your storage account name, e.g.:

```yaml
- name: Azure Login
  uses: azure/login@v2
  with:
    client-id: ${{ vars.AZURE_CLIENT_ID }}
    tenant-id: ${{ vars.AZURE_TENANT_ID }}
    subscription-id: ${{ vars.AZURE_SUBSCRIPTION_ID }}
```

And in the `terraform init` step, set `storage_account_name` to the account the bootstrap script created.

Also update `azure_subscription_id` in `variables.tf`.

### 6. Try it

- Open a PR → `plan.yml` runs and posts the Terraform plan in the job log.
- Merge the PR → `apply.yml` runs and creates the resource group.

## Cleanup

```bash
# Destroy what Terraform created
terraform destroy

# Remove the bootstrap resources
az group delete --name tfstate-rg --yes
```

## License

[MIT](LICENSE)

# RUN-001: Bootstrap Platform Foundation

## Status
Active

## Purpose
Recreate the Terraform state backend, platform service principal, and
Azure DevOps project from zero. Run once per environment lifetime.
If these resources already exist, do not re-run — this is not idempotent
for the storage account (random suffix changes each run).

## Prerequisites
- Azure CLI installed and authenticated (`az login`)
- Contributor access on the target subscription
- Azure DevOps organization `kprempawan1` exists
- Access to portal.azure.com and dev.azure.com

## Resources created by this runbook
| Resource | Name | Type |
|---|---|---|
| Resource group | rg-boa-bootstrap-eus2 | Resource Group |
| Storage account | stboatfstate8459 | Storage Account (ZRS) |
| Blob container | tfstate | Blob Container |
| App registration | sp-boa-platform-tf | Entra ID App Registration |
| Service principal | sp-boa-platform-tf | Enterprise Application |
| Role assignment | Contributor | Subscription scope |
| Role assignment | User Access Administrator | Subscription scope |
| Service connection | sc-boa-platform-tf-wif | Azure DevOps WIF connection |
| Federated credential | azdo-wif-platform | Entra ID Federated Credential |
| Budget | budget-boa-monthly | Cost Management Budget |

## Step 1 — Authenticate

    az login
    az account set --subscription "k.prempawan1"
    az account show --output table

Expected: your subscription shown as active.

## Step 2 — Create state backend

    chmod +x scripts/bootstrap.sh
    ./scripts/bootstrap.sh

Expected output ends with:
    ✅ Bootstrap complete.
       Resource group : rg-boa-bootstrap-eus2
       Storage account: stboatfstate<random>
       Container      : tfstate

IMPORTANT: write down the storage account name. It is used in
backend.tf in every Terraform root module.

## Step 3 — Create service principal

1. portal.azure.com → Microsoft Entra ID → App registrations → + New registration
2. Name: sp-boa-platform-tf, Single tenant, no Redirect URI → Register
3. Copy Application (client) ID and Directory (tenant) ID from Overview page

## Step 4 — Assign roles

1. portal.azure.com → Subscriptions → k.prempawan1 → Access control (IAM)
2. + Add → Add role assignment → Contributor → sp-boa-platform-tf → Review + assign
3. + Add → Add role assignment → User Access Administrator →
   sp-boa-platform-tf → Allow user to assign all roles → Review + assign

Verify: IAM → Role assignments → filter by sp-boa-platform-tf → 2 rows shown

## Step 5 — Create Azure DevOps project and repo

1. dev.azure.com/kprempawan1 → + New project
   - Name: bank-of-anthos-platform, Private, Git, Agile
2. Project Settings → Repositories → rename default repo to infra-terraform
3. Repos → Initialize (README + Terraform .gitignore)
4. Repos → Branches → + New branch: develop from main
5. Branch policies on main:
   - 1 reviewer, self-approval allowed
   - Comment resolution required
   - Squash merge only

## Step 6 — Create service connection

1. Project Settings → Service connections → New service connection
2. Azure Resource Manager → App registration (manual) → Workload identity federation
3. Fill in:
   - Subscription ID: <your-subscription-id>
   - Service principal ID: <Application client ID from Step 3>
   - Tenant ID: <Directory tenant ID from Step 3>
   - Name: sc-boa-platform-tf-wif
   - Grant access to all pipelines: ON
4. Save → copy Issuer URL and Subject identifier from the details page

## Step 7 — Add federated credential

1. portal.azure.com → Entra ID → App registrations → sp-boa-platform-tf
2. Certificates & secrets → Federated credentials → + Add credential
3. Scenario: Other issuer
4. Fill in:
   - Issuer: <copied from Step 6>
   - Subject identifier: <copied from Step 6>
   - Name: azdo-wif-platform
   - Audience: api://AzureADTokenExchange (default)
5. Add

## Step 8 — Verify federation

Run the test pipeline (see pipeline-templates/test-wif.yml or create
a one-off pipeline with AzureCLI@2 task using sc-boa-platform-tf-wif).
Expected: pipeline logs show servicePrincipal auth and lists resource groups.

## Step 9 — Create budget

1. portal.azure.com → Cost Management → Budgets → + Add
2. Scope: subscription k.prempawan1
3. Name: budget-boa-monthly, Monthly, $50, 5-year expiry
4. Alerts: 50% / 80% / 100% → your email

## Rollback

If bootstrap must be torn down completely:

    az group delete --name rg-boa-bootstrap-eus2 --yes

Then delete sp-boa-platform-tf from Entra ID App registrations.
Then delete sc-boa-platform-tf-wif from Azure DevOps service connections.
Then delete the federated credential from the app registration.

WARNING: deleting rg-boa-bootstrap-eus2 deletes the tfstate storage
account. All Terraform state is lost. Only do this if starting over
from zero.

## Known issues

- Storage account name has a random suffix — record it at creation time.
  It is needed in backend.tf for every Terraform root module.
- If the service connection is deleted and recreated, the Subject
  identifier changes. The federated credential must be deleted and
  recreated with the new Subject identifier.
- ob-dev-tfstate-rg is a legacy resource group from a prior project.
  Delete it with: az group delete --name ob-dev-tfstate-rg --yes
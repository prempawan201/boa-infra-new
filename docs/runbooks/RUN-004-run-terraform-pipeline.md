# RUN-004: Run the Terraform Pipeline

## Status
Active

## Purpose
Step-by-step for triggering the tf-platform pipeline to plan, apply, or
destroy Terraform in any environment.

## Prerequisites
- Access to Azure DevOps project bank-of-anthos-platform
- Pipeline tf-platform exists at pipelines/terraform.yml
- Service connection sc-boa-platform-tf-wif verified
- TerraformTaskV4 extension installed at org level

## When to use which action

| Goal                                    | Action  |
|-----------------------------------------|---------|
| Preview changes before applying         | plan    |
| Create or update infrastructure         | apply   |
| Tear down infrastructure (ephemeral)    | destroy |

## Steps

1. Azure DevOps → Pipelines → tf-platform → Run pipeline
2. Pick target environment:
   - hub  - persistent, applied once
   - dns  - persistent, applied after hub + at least one spoke
   - dev  - ephemeral, applied/destroyed daily
   - qa   - ephemeral
   - prod - ephemeral
3. Pick action: plan | apply | destroy
4. Click Run
5. Watch pipeline progress

## Verification

Plan: "Plan: X to add, Y to change, Z to destroy" or "No changes"
Apply: "Apply complete! Resources: X added"
Destroy: "Destroy complete! Resources: X destroyed"

## Common failures

| Symptom                                | Fix |
|----------------------------------------|-----|
| AuthorizationFailed on init            | Recreate federated credential per PLAT-1.4 |
| terraform plan error on remote_state   | Apply hub first, then dns, then spokes |
| TerraformTaskV4 not found              | Install extension from marketplace |
| Working directory does not exist       | Re-run with correct env param |
| 409 backend lock conflict              | Break blob lease via portal |

## Order of operations for clean start

1. hub apply
2. dev apply
3. dns apply
4. Use dev as needed
5. End of day: dns destroy, dev destroy (hub stays up)
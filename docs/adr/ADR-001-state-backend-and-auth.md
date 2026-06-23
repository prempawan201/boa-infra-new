# ADR-001: Terraform State Backend and Pipeline Authentication

## Status
Accepted

## Context
The platform requires a Terraform state backend that is:
- Shared across pipeline runs (not local to the agent)
- Protected against concurrent modification
- Recoverable in the event of accidental deletion or corruption

The platform also requires a mechanism for Azure Pipelines to
authenticate to Azure when running Terraform. Options considered:

State backend options:
- Local state (default): state lives on the agent, lost after each run
- Terraform Cloud: external SaaS, requires another vendor account
- Azure Blob Storage: native Azure, same IAM model as everything else

Pipeline authentication options:
- Personal account: tied to a human, breaks when they leave
- Service principal with client secret: long-lived credential, rotation burden
- Service principal with Workload Identity Federation (OIDC): no credential stored

## Decision

**State backend:** Azure Blob Storage (azurerm backend) in a dedicated
resource group rg-boa-bootstrap-eus2, Standard_ZRS SKU, with blob
versioning and 7-day soft delete enabled.

**Pipeline authentication:** Workload Identity Federation. Azure DevOps
service connection sc-boa-platform-tf-wif is configured with OIDC
federation against app registration sp-boa-platform-tf. No client
secret exists anywhere in the platform.

## Consequences

State backend:
+ State is shared across all pipeline runs and agents
+ Blob lease provides automatic state locking (no concurrent apply)
+ ZRS survives an availability zone failure
+ Versioning allows rollback to any prior state version
+ Soft delete provides 7-day recovery window after accidental deletion
- Storage account name must be recorded at creation (random suffix)
- Bootstrap is manual (cannot Terraform its own backend)

Pipeline authentication:
+ No long-lived credential exists anywhere — nothing to leak or rotate
+ Token lifetime is minutes, not months
+ Federation trust is scoped to one specific service connection
+ Meets modern security standards (OIDC, zero-secret)
- Federation must be reconfigured if the service connection is recreated
- Cannot be tested with az login locally — only verifiable via pipeline run
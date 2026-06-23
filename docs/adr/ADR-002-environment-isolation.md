# ADR-002: Per-Environment Directory Structure (over Terraform Workspaces)

## Status
Accepted

## Context
Terraform supports two patterns for managing multiple environments:

1. Terraform workspaces — same code, partitioned state within one backend
2. Per-environment directories — each env has its own root module and state file key

Workspaces share a single backend container and a single set of credentials.
A misconfigured pipeline can read or write the wrong workspace's state if
RBAC is imperfect. HashiCorp's own guidance recommends against using
workspaces for environment separation; they were designed for short-lived
branch testing.

## Decision
Each environment (dev, qa, prod) lives in its own folder under environments/.
Each has its own backend.tf with a distinct state file key (dev.tfstate,
qa.tfstate, prod.tfstate) in the same storage container.

Per-environment values are passed via terraform.tfvars files. Module code
is shared from modules/ — repetition is limited to the root module call
sites in each environment, which are intentionally thin.

A pipeline parameter selects which environment folder to run against.

## Consequences
+ Hard isolation: a pipeline running against dev cannot accidentally touch prod state
+ Per-environment RBAC is possible if we later split service principals
+ Promotion path is visible as a tfvars diff between environments
+ Follows HashiCorp's recommended pattern; recognised by any senior reviewer
- Some boilerplate duplication across environments/*/ (backend.tf, providers.tf)
- Adding a new environment is a copy-paste task rather than a one-command operation
# ADR-009: Key Vault RBAC Authorization Mode

## Status
Accepted

## Context
Azure Key Vault offers two authorization models:
1. Access Policies — legacy, vault-local list of (principal, permissions)
2. RBAC — uses Azure RBAC roles (Key Vault Administrator, Secrets User, etc.)

Switching modes after creation requires careful migration.

## Decision
All Key Vaults are created with enable_rbac_authorization = true.

Roles used by the platform:
- Key Vault Administrator — break-glass human access (your account)
- Key Vault Secrets User — read secrets (AKS workload identities)
- Key Vault Secrets Officer — write secrets (rotation pipelines)
- Key Vault Crypto User — use keys for signing (userservice JWT)

## Consequences
+ Consistent with how every other Azure resource grants access
+ Better audit trail via Azure Activity Log
+ Higher principal count limits (RBAC > 1024 access policies)
+ Microsoft's recommended pattern as of 2026
- Cannot use legacy tooling that assumes access policy mode
- Slight propagation delay on role assignments (~30s) vs immediate
  access policies
# ADR-016: Workload Identity (Not AAD Pod Identity, Not Connection Strings)

## Status
Accepted

## Context
Pods on AKS often need to authenticate to Azure services. Options:
1. Connection strings / SP secrets in env vars
2. AAD Pod Identity (legacy)
3. Workload Identity (current Microsoft-recommended pattern)

Connection strings put secrets in plaintext throughout the cluster.

AAD Pod Identity is deprecated since 2022. It used iptables tricks to
intercept IMDS calls — fragile, performance-impacting, with security
caveats.

Workload Identity is GA, Microsoft-recommended, OIDC-based. No stored
secrets. Per-pod scope via Kubernetes ServiceAccount.

## Decision
Every pod that needs Azure access uses Workload Identity.

For each app:
1. Entra ID app registration (one per app)
2. Federated credential on the app, subject system:serviceaccount:<ns>:<sa>
3. Kubernetes ServiceAccount annotated with the app's client ID
4. Pod uses the SA and is labeled azure.workload.identity/use=true
5. Azure RBAC roles assigned to the SP, scoped to what the app needs

## Consequences
+ No stored secrets — Kubernetes SA tokens are short-lived (1h default)
+ Per-pod RBAC scope — app A can read its KV; app B can't
+ Lifecycle tied to ServiceAccount — delete the SA, the federation is dead
+ Modern, supported, OIDC-based
- More moving parts than env vars (app registration + federation + SA + label)
- Requires AKS oidc_issuer_enabled = true (set in PLAT-4.1)
- Engineers must remember the azure.workload.identity/use: "true" pod label
  — without it, the token isn't projected and auth fails silently
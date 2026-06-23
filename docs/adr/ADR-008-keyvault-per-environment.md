# ADR-008: Key Vault Per Environment vs Single Shared Vault

## Status
Accepted

## Context
Secrets management requires Azure Key Vault. Options:

1. One KV in hub, all environments share it (matches ACR pattern)
2. One KV per environment, in each spoke RG
3. KV in hub for shared secrets + per-env KVs for env-specific secrets

## Decision
One Key Vault per environment, in the spoke resource group. Each spoke
creates its own KV and its own private endpoint into it. Vaults are
ephemeral — destroyed and recreated with the spoke.

The Postgres admin password, JWT signing key, and future application
secrets live in the env-specific KV. There are no platform-wide secrets
that warrant a shared hub KV.

This is a deliberate divergence from the ACR pattern. ACR holds public
bytes (same image runs everywhere); KV holds secrets that differ per
environment by definition.

## Consequences
+ Dev secrets cannot accidentally leak to prod via shared vault access
+ A compromised dev SP cannot read prod secrets
+ RBAC scoping is per-environment; simpler audit story
+ Ephemeral lifecycle matches the rest of the spoke
- Per-env KV means per-env secret rotation work (mitigated: rotation
  pipeline runs the same playbook against each environment)
- Higher resource count (3 KVs vs 1)
- Bootstrap data: each environment needs its own initial secret seeding
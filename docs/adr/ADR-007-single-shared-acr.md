# ADR-007: Single Shared Azure Container Registry vs Per-Environment Registries

## Status
Accepted

## Context
Each environment needs container image storage. Options:

1. One ACR per environment (3 registries — dev, qa, prod)
2. One shared ACR consumed by all environments via private endpoints
3. External registry (Docker Hub, GitHub Container Registry, Quay)

External registries are out — they're public, rate-limited, and don't
authenticate with Entra ID.

## Decision
A single Premium-tier Azure Container Registry shared across all
environments. Each spoke environment creates its own private endpoint
into the registry, with DNS resolution to a private IP via the shared
privatelink.azurecr.io zone.

Image promotion across environments is a tag operation, not a re-push.
The exact image bytes that run in dev are the bytes that run in qa and
prod.

Public network access is enabled during bootstrap (PLAT-3.1) and
disabled after the self-hosted agent VM exists (PLAT-3.4). This is a
documented bootstrap window, not a permanent state.

Admin user authentication is disabled. Authentication is via Entra ID
and Azure RBAC roles (AcrPull for consumers, AcrPush for publishers).

## Lifecycle (see PLAT-3 cost annex)
The ACR resource itself lives in environments/acr/ with its own state
file, destroyed alongside the dev spoke at end of active learning day.
This is a learning-platform cost optimization. A real production
deployment would treat ACR as persistent — images represent months or
years of release history that cannot be regenerated on demand.

## Consequences
+ Image promoted across environments by re-tagging, not re-pushing
+ Single source of truth for image versions
+ One Premium ACR (~$50/month when running) vs three (~$150)
+ Centralized image scanning and quarantine policies possible
+ AKS in any spoke pulls from the shared registry via private endpoint
- Single blast radius for ACR outage (mitigated: Premium geo-replication)
- Cross-region replication required for multi-region deployments
- Bootstrap window with public access enabled is a documented acceptance
  that must close in PLAT-3.4
- Lifecycle deviation from production (see annex) must be remembered when
  defending this design in interviews — the architectural choice (single
  shared ACR) is production-grade; only the lifecycle (destroyed nightly)
  is learning-grade
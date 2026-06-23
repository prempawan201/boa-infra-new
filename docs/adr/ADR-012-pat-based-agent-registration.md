# ADR-012: PAT-Based Agent Registration (Interim Until SP-Based GA)

## Status
Accepted (interim — see Future section)

## Context
Azure DevOps self-hosted agent registration supports three auth modes:
1. PAT (Personal Access Token) — long-supported, mature
2. Service Principal — preview as of 2025, not fully GA across all flows
3. Negotiate / Integrated Auth — Windows AD scenarios only, not applicable

## Decision
Use PAT-based agent registration. PAT is generated manually in Azure
DevOps with the minimum scope (Agent Pools: read & manage), 30-day
expiration. Stored in dev KV as secret azdo-agent-pat. VM's managed
identity fetches the PAT at boot via cloud-init.

PAT rotation runbook (RUN-008) documents the 30-day cycle.

## Consequences
+ Stable, mature auth path supported by every Azure DevOps tutorial
+ PAT at-rest only in KV with full audit trail
+ Rotation is a runbook-driven procedure, not an infrastructure change
- PAT is a long-lived credential within its 30-day window
- Manual rotation required every 30 days until SP-based registration is GA
- If PAT leaks, an attacker could register hostile agents into our pool
  and execute pipeline jobs with the agent's permissions

## Future
Migrate to SP-based registration when GA. Migration is a config.sh
re-run on the existing VM; no rebuild needed. Track for revisit when
Microsoft announces general availability.
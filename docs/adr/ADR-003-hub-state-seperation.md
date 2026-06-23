# ADR-003: Hub Network in Separate State File

## Status
Accepted

## Context
The hub VNet is shared infrastructure used by all spokes (dev, qa, prod).
Its lifecycle differs sharply from the spokes — the hub is created once
and rarely changes; spokes are destroyed and recreated nightly for cost
control.

If the hub were defined in each environment's root module, three problems:
- Three Terraform applies would each try to create the same hub
- A spoke destroy would attempt to destroy the hub
- State would be duplicated across spokes

## Decision
The hub lives in its own root module environments/hub/ with its own
state file hub.tfstate. Spoke root modules consume the hub's outputs
(VNet ID, RG name) via terraform_remote_state data source.

## Consequences
+ Hub has independent lifecycle from spokes
+ Spoke destroys cannot touch the hub
+ One source of truth for hub configuration
+ Matches real-shop pattern of "platform layer" vs "workload layer" Terraform
- Cross-state dependency: hub must be applied before any spoke can plan
- terraform_remote_state requires the consuming SP to have read access on hub state blob
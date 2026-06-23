# ADR-005: Private DNS Zones Centralized in Hub Resource Group

## Status
Accepted

## Context
Azure private endpoints require private DNS zones with specific
privatelink.* names to override public FQDN resolution inside a VNet.
Options for zone placement:

1. Per-spoke zones — each environment has its own copy of every zone
2. Hub-owned zones, VNet-linked to spokes — one set of zones shared
3. Dedicated DNS subscription — applicable for very large orgs

## Decision
A single set of privatelink DNS zones lives in a dedicated DNS resource
group rg-boa-dns-eus2, in its own Terraform state file (dns.tfstate).
Each zone is virtual-network-linked to the hub VNet and to each spoke
VNet that should use it.

The DNS state file is persistent and shared across all environments.
It consumes spoke VNet IDs via terraform_remote_state.

## Consequences
+ Single source of truth for private DNS configuration
+ Adding a new private endpoint anywhere just creates the endpoint;
  DNS resolution works automatically because zones already exist
+ Zone IDs exposed as outputs for downstream modules
+ Matches industry pattern for hub-spoke private DNS
- DNS state depends on hub and spoke states (must apply in order)
- A destroyed spoke leaves a dangling VNet link until DNS is re-applied
- A future on-prem DNS forwarder for hybrid resolution will need to
  point to the hub VNet's DNS resolver
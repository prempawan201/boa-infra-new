# ADR-004: Subnet Sizing for Hub and Spoke VNets

## Status
Accepted

## Context
Subnet sizing is irreversible without resource recreation. Undersized
subnets cause IP exhaustion outages, particularly for AKS where pod IPs
draw from the node subnet under classic Azure CNI. Oversized subnets
waste address space and limit future expansion.

## Decision
VNets at /16 (65,536 addresses). Hub = 10.0.0.0/16; dev = 10.10.0.0/16;
qa = 10.20.0.0/16; prod = 10.30.0.0/16.

Subnets:
- AKS nodes: /22 (1024 IPs). Supports up to ~25 nodes with 30 pods each
  under classic Azure CNI, with headroom for rolling upgrades and autoscale.
- Postgres: /27 (32 IPs). Minimum practical for delegated Flexible Server.
- Private endpoints: /24 (256 IPs). Comfortable for many PE NICs.
- Ingress: /27 (32 IPs). LoadBalancer frontend IPs only.
- Hub agent: /24. Single VM agent now; supports VMSS expansion later.
- Hub gateway: /27 (reserved name GatewaySubnet). Minimum for VPN Gateway.
- Hub bastion: /26 (reserved name AzureBastionSubnet). Minimum for Bastion.

## Consequences
+ /22 AKS subnet survives reasonable scale without IP exhaustion
+ Non-overlapping spoke CIDRs allow all three environments peered to hub
+ Reserved subnet names provisioned even if services not yet deployed
- If we migrate to Azure CNI Overlay later, /22 AKS subnet is overprovisioned
  (revisit at PLAT-4)
- Postgres delegated subnet cannot hold anything else
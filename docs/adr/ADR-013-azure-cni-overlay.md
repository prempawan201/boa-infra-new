# ADR-013: Azure CNI Overlay for AKS Networking

## Status
Accepted

## Context
AKS supports three networking modes: Kubenet, Azure CNI (classic), and
Azure CNI Overlay. The choice is largely irreversible — switching modes
requires creating a new cluster.

Kubenet has limited network policy support and is on a deprecation path.

Azure CNI (classic) gives every pod a VNet IP. Direct pod connectivity,
full network policy support, but the node subnet must be sized for
nodes × max-pods. For 25 nodes × 30 pods that's 750+ IPs minimum.

Azure CNI Overlay gives pods IPs from an overlay range (default
10.244.0.0/16). Nodes get VNet IPs from the node subnet (small). Direct
pod connectivity (Azure routes overlay traffic between nodes), full
network policy support including Cilium dataplane.

## Decision
Azure CNI Overlay with Cilium dataplane and Cilium network policy.

Pod CIDR: 10.244.0.0/16 (overlay, non-routable outside cluster).
Service CIDR: 172.16.0.0/16 (cluster-internal).
DNS service IP: 172.16.0.10.

Node subnet remains /22 (oversized for Overlay, retained from PLAT-2.2;
can shrink at next cluster recreation).

## Consequences
+ Microsoft's recommended default for new clusters in 2025+
+ Node subnet does not scale with pod density
+ Cilium gives eBPF performance and Hubble observability
+ Network policy support out of the box
+ Future-proofs against Kubenet deprecation
- Pod IPs are not routable from outside the cluster — pod-to-pod across
  VNets requires explicit Azure network routing or service exposure
- Slight learning curve for engineers familiar with classic Azure CNI
- Node subnet is overprovisioned for current need
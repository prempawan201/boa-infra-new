# ADR-014: Cilium Dataplane and Network Policy

## Status
Accepted

## Context
AKS network policy options on Azure CNI Overlay:
1. Calico (mature, Kubernetes-native)
2. Azure NPM (Microsoft's, basic)
3. Cilium (eBPF, modern)

## Decision
Cilium dataplane (network_dataplane = "cilium") and Cilium network policy
(network_policy = "cilium").

## Consequences
+ eBPF performance (no iptables)
+ Hubble observability for flow logs
+ Microsoft first-party support (Azure CNI Powered by Cilium)
+ Network policy syntax compatible with standard Kubernetes NetworkPolicy
- Cilium-specific features (CiliumNetworkPolicy CRDs) tie us to Cilium
- Slightly newer in production; less StackOverflow material than Calico
- Cilium dataplane is selected at cluster creation; switching requires
  cluster recreation
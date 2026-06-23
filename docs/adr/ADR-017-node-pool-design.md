# ADR-017: System and User Node Pool Separation

## Status
Accepted

## Context
AKS strongly recommends separating system pods (kube-system) from user
workloads. Options:
1. Single pool — system and user share nodes
2. System pool tainted + dedicated user pool(s)
3. Multiple user pools per workload class (e.g. compute-intensive, memory)

## Decision
Two pools per cluster:

- system: Standard_D2as_v5, autoscale 1-3, only_critical_addons_enabled=true
- workload: Standard_D2as_v5, autoscale 1-4, mode=User

User pods schedule on the workload pool by default. System pool is
reserved for kube-system + cluster addons.

Spot pools deferred to Week 3 cost-optimization work.

## Consequences
+ Kube-system isolated from user workloads — no resource starvation
+ User pool autoscales independently
+ Standard pattern matches Microsoft AKS best practices
- Two pools = two VMSS = small additional control-plane work
- Cluster cost floor is 2 nodes (1 system + 1 workload) even when idle
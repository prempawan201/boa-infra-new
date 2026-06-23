# RUN-010: kubectl Into the Private AKS Cluster

## Status
Active

## Purpose
Get a working kubectl session against the private AKS API. Required for
every other operation on the cluster.

## Prerequisites
- AKS cluster exists (from PLAT-4.1)
- Self-hosted agent VM exists (from PLAT-3.4)
- Your Entra ID account has Azure Kubernetes Service Cluster User Role
  on the cluster (or the VM MI does)

## Path 1 — kubectl from the agent VM (primary)

1. SSH to the agent VM (RUN-007)
2. Authenticate to Azure:
   az login --identity

3. Pull the kubeconfig:
   az aks get-credentials \
     --resource-group rg-boa-workload-dev-eus2 \
     --name aks-boa-dev-eus2 \
     --overwrite-existing

4. Verify:
   kubectl get nodes
   Expected: 1 node Ready (system pool).

   kubectl get pods -n kube-system
   Expected: CoreDNS, konnectivity-agent, Cilium agent pods Running.

## Path 2 — az aks command invoke (no VM needed)

Microsoft's tunnel-based command runner. Runs kubectl from a transient pod.

   az aks command invoke \
     --resource-group rg-boa-workload-dev-eus2 \
     --name aks-boa-dev-eus2 \
     --command "kubectl get nodes"

Pros: works from anywhere with az login. Cons: each command is a fresh
pod with cold-start latency; not great for interactive debugging.

## Common failures

| Symptom | Cause | Fix |
|---------|-------|-----|
| connection refused / timeout | Trying from outside VNet | Use VM or command invoke |
| Forbidden | RBAC role missing | Assign Azure Kubernetes Service Cluster User Role |
| nslookup returns public IP | DNS zone not linked to your VNet | Check dns module includes your VNet in vnet_links |
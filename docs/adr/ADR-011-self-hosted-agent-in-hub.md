# ADR-011: Self-Hosted Agent VM in Hub VNet

## Status
Accepted

## Context
With private endpoints on KV, ACR, and (PLAT-4) AKS API, Microsoft-hosted
pipeline agents cannot reach these resources from the public internet.
Options for in-VNet pipeline execution:

1. Azure VPN Gateway from Microsoft-hosted agents (~$140/month, complex)
2. Self-hosted agent VM inside the VNet
3. AKS-hosted agent (in-cluster pod)
4. VMSS-based agent pool (auto-scaling)

## Decision
A single self-hosted agent VM in the hub VNet's snet-agent subnet.
Standard_B2s VM, Ubuntu 22.04 LTS, system-assigned managed identity.
Registers into Azure DevOps pool boa-self-hosted at boot via cloud-init.

PAT for registration is fetched from dev KV using the VM's managed
identity. The VM's MI has Key Vault Secrets User on dev KV, AcrPush on
ACR, and (PLAT-4) AKS Cluster User on the AKS cluster.

The VM is in the hub but reads the PAT from dev KV (cross-state
dependency). Apply order: dev first to create KV, then hub to create VM.
This is awkward and documented as a known wart; a future cleanup would
add a hub-local KV for VM bootstrap secrets.

## Lifecycle (see PLAT-3 cost annex)
The VM is auto-stopped outside working hours via Azure Automation
runbook or DevTest Lab schedule. Deallocated cost is ~$3/month; running
cost during active hours is pennies per hour. Realistic cost: ~$5/month
instead of ~$30 running 24/7.

On long breaks the entire hub including this VM is destroyed and
recreated on resume. The auto-stop schedule is itself in Terraform.

## Consequences
+ All pipelines reaching private resources go through this VM
+ Public access can be disabled on ACR, KV, AKS API
+ MI replaces stored credentials for KV / ACR / AKS access
+ Pipeline pool parameter lets us fall back to Microsoft-hosted if VM dies
- Single point of failure for pipelines (mitigated: pool parameter fallback)
- Cross-state dependency hub → dev for PAT fetch
- VM compromise = wide blast radius (mitigated: NSG, SSH key only,
  Bastion in Week 3 to remove SSH inbound entirely)

Future evolution path: VMSS agent pool with auto-scaling (Week 3+).
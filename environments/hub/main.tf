# ============================================================
# environments/hub — shared persistent infrastructure
# ------------------------------------------------------------
# The hub of the hub-and-spoke. Persistent — never destroyed with
# ephemeral workload envs. Provides:
#   - hub VNet + subnets (spokes peer into this)
#   - central Log Analytics (staging/prod ship diagnostics here)
#   - the self-hosted agent VM that deploys PRIVATE staging/prod
#     environments a hosted agent can't reach
#
# Consumed by staging/prod via remote state. Dev does NOT use the
# hub (dev is a standalone public VNet).
#
# Agent auth: managed_identity — the VM's user-assigned identity
# authenticates directly to Azure DevOps. NO PAT, no secret stored
# anywhere, so nothing here depends on the ephemeral dev vault.
# Requires a one-time ADO-org bootstrap (see README).
# ============================================================

module "hub_networking" {
  source = "../../modules/hub-networking"

  location     = var.location
  common_tags  = var.common_tags
  hub_cidr     = var.hub_cidr
  your_home_ip = var.your_home_ip
}

output "hub_vnet_id" { value = module.hub_networking.hub_vnet_id }
output "hub_vnet_name" { value = module.hub_networking.hub_vnet_name }
output "hub_resource_group_name" { value = module.hub_networking.hub_resource_group_name }
output "agent_subnet_id" { value = module.hub_networking.agent_subnet_id }

# Central log sink. staging/prod modules pass this workspace ID to
# wire their diagnostics/Container Insights. Dev passes null and
# skips diagnostics entirely (cost saving).
module "log_analytics" {
  source = "../../modules/log-analytics"

  name                = var.log_analytics_name
  resource_group_name = module.hub_networking.hub_resource_group_name
  location            = var.location
  common_tags         = var.common_tags
  retention_in_days   = 30
}

output "log_analytics_workspace_id" { value = module.log_analytics.id }

# Self-hosted agent VM, managed_identity mode.
# - Creates a user-assigned identity with a stable client_id.
# - No PAT, no KV dependency for registration.
# - Outputs uami_client_id (register in ADO) and principal_id
#   (staging/prod grant this Secrets User on their own KVs for
#   deployment-time secret reads).
module "agent_vm" {
  source = "../../modules/agent-vm"

  name                = var.agent_vm_name
  resource_group_name = module.hub_networking.hub_resource_group_name
  location            = var.location
  common_tags         = var.common_tags
  subnet_id           = module.hub_networking.agent_subnet_id
  ssh_public_key      = var.agent_ssh_public_key
  azdo_org_url        = var.azdo_org_url
  azdo_pool_name      = var.azdo_pool_name
  vm_size             = var.agent_vm_size

  agent_auth_mode = "managed_identity"
  # No azdo_pat_kv_uri / keyvault_id — PAT plumbing not used in MID mode.
}

output "agent_vm_id" { value = module.agent_vm.vm_id }
output "agent_vm_private_ip" { value = module.agent_vm.private_ip }

# The agent identity principal — staging/prod read this via remote
# state and grant it Secrets User on their KV for deployment work.
output "agent_principal_id" { value = module.agent_vm.principal_id }

# The UAMI client_id — register THIS in the Azure DevOps org
# (one-time bootstrap) so the agent can authenticate PAT-free.
output "agent_uami_client_id" { value = module.agent_vm.uami_client_id }
# ============================================================
# modules/agent-vm — Self-hosted Azure DevOps agent VM
# ------------------------------------------------------------
# STAGING/PROD ONLY. In-VNet pipeline agent for deploying private
# clusters / private endpoints that hosted agents can't reach.
#
# Dual auth mode via var.agent_auth_mode:
#   "pat"              → MSI reads a PAT from Key Vault, registers
#                        with --auth pat. Proven, default.
#   "managed_identity" → VM's user-assigned identity authenticates
#                        directly to Azure DevOps, no PAT anywhere.
#                        Requires one-time ADO-org bootstrap (see README).
#
# This is a deliberate selectable mode, NOT runtime failover —
# you pick the mode and apply; you don't silently fall back.
# ============================================================

locals {
  use_pat = var.agent_auth_mode == "pat"
  use_mid = var.agent_auth_mode == "managed_identity"

  cloud_init = templatefile("${path.module}/cloud-init.yaml", {
    admin_user = var.admin_username
    azdo_url   = var.azdo_org_url
    azdo_pool  = var.azdo_pool_name
    auth_mode  = var.agent_auth_mode
    # PAT-only inputs — empty string in MID mode (template branches on auth_mode).
    kv_secret_uri = local.use_pat ? var.azdo_pat_kv_uri : ""
    # MID-only input — the UAMI client_id the agent presents to ADO.
    uami_client_id = local.use_mid ? azurerm_user_assigned_identity.agent[0].client_id : ""
  })
}

# ---- User-assigned identity (MID mode only) ----
# MID mode needs a STABLE client_id known before boot, so it can be
# pre-registered in the ADO org. System-assigned wouldn't exist
# until VM create and can't be pre-registered. Gated — not created
# in PAT mode.
resource "azurerm_user_assigned_identity" "agent" {
  count               = local.use_mid ? 1 : 0
  name                = "id-${var.name}"
  resource_group_name = var.resource_group_name
  location            = var.location
  tags                = var.common_tags
}

resource "azurerm_network_interface" "vm" {
  name                = "nic-${var.name}"
  resource_group_name = var.resource_group_name
  location            = var.location
  tags                = var.common_tags

  ip_configuration {
    name                          = "internal"
    subnet_id                     = var.subnet_id
    private_ip_address_allocation = "Dynamic"
  }
}

resource "azurerm_linux_virtual_machine" "agent" {
  name                = var.name
  resource_group_name = var.resource_group_name
  location            = var.location
  size                = var.vm_size
  admin_username      = var.admin_username
  tags                = var.common_tags

  network_interface_ids = [azurerm_network_interface.vm.id]

  admin_ssh_key {
    username   = var.admin_username
    public_key = var.ssh_public_key
  }

  os_disk {
    caching              = "ReadWrite"
    storage_account_type = "StandardSSD_LRS"
  }

  source_image_reference {
    publisher = "Canonical"
    offer     = "0001-com-ubuntu-server-jammy"
    sku       = "22_04-lts-gen2"
    version   = "latest"
  }

  # Identity type depends on mode:
  #   PAT → SystemAssigned (just needs to read the PAT from KV)
  #   MID → UserAssigned   (stable client_id, pre-registered in ADO)
  dynamic "identity" {
    for_each = local.use_pat ? [1] : []
    content {
      type = "SystemAssigned"
    }
  }
  dynamic "identity" {
    for_each = local.use_mid ? [1] : []
    content {
      type         = "UserAssigned"
      identity_ids = [azurerm_user_assigned_identity.agent[0].id]
    }
  }

  custom_data = base64encode(local.cloud_init)
}

# ---- PAT mode: VM identity reads the PAT from Key Vault ----
# Gated to PAT mode. In MID mode there is no PAT, so this grant
# does not exist. The principal differs by identity type:
#   PAT uses the system-assigned identity's principal.
resource "azurerm_role_assignment" "vm_kv_read" {
  count                = local.use_pat ? 1 : 0
  scope                = var.keyvault_id
  role_definition_name = "Key Vault Secrets User"
  principal_id         = azurerm_linux_virtual_machine.agent.identity[0].principal_id
}

# ---- RBAC propagation guard (PAT mode) ----
# cloud-init runs on boot and may race ahead of the role assignment
# propagating, causing a 403 on the PAT read (the loud PAT guard in
# cloud-init would then abort boot). This sleep gives RBAC time to
# propagate before the VM's identity is used.
resource "time_sleep" "wait_for_kv_rbac" {
  count           = local.use_pat ? 1 : 0
  depends_on      = [azurerm_role_assignment.vm_kv_read]
  create_duration = "60s"
}
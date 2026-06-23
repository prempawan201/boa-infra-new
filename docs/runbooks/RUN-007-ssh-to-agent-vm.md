# RUN-007: SSH to the Agent VM

## Status
Active

## Purpose
Manual shell access to the agent VM for troubleshooting (cloud-init
failures, agent service issues, PAT rotation).

## Prerequisites
- Agent VM exists (vm-boa-agent-01)
- Your home IP is in the NSG allow rule (or you're using Bastion when
  Week 3 adds it)
- Your SSH private key matches the public key in tfvars

## Path 1 — direct SSH (bootstrap window only)

During PLAT-3.4 first deploy, the VM is reachable on its private IP from
within the VNet. Without Bastion, the easiest path is to temporarily
expose a public IP for first-boot debugging:

1. Portal → vm-boa-agent-01 → Networking → Add public IP (temporary)
2. SSH from your laptop:
   ssh azureuser@<temporary-public-ip>
3. Debug as needed
4. Remove public IP when done

## Path 2 — Azure Bastion (Week 3 onward)

1. Portal → vm-boa-agent-01 → Connect → Bastion
2. Username: azureuser
3. Authentication: SSH private key from local file
4. Connect

No public IP required. Bastion proxies the SSH session through Microsoft's
managed jump-host service.

## Verify agent is healthy

Once logged in:
    sudo systemctl status vsts.agent.*
    Expected: active (running)

    cd /opt/azagent
    ls _diag/   # agent's own log dir
    tail -50 _diag/Agent_*.log

If the agent service is not running, restart:
    sudo ./svc.sh stop
    sudo ./svc.sh start

If registration is broken (e.g. PAT expired), follow RUN-008.

## Common failures

| Symptom | Cause | Fix |
|---|---|---|
| Connection refused on SSH | NSG blocking your IP | Update nsg-agent inbound rule to your current public IP |
| Permission denied (publickey) | Wrong private key | Verify ~/.ssh/id_ed25519 matches the agent_ssh_public_key in hub tfvars |
| Agent service not running after reboot | systemd misconfig | sudo /opt/azagent/svc.sh install azureuser && start |
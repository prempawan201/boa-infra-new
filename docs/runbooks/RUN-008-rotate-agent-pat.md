# RUN-008: Rotate the Azure DevOps Agent PAT

## Status
Active. Run every 30 days. Set a calendar reminder for day 25.

## Purpose
Replace the expiring PAT used by the agent VM to maintain its registration
in the boa-self-hosted pool. If the PAT expires before rotation, the
agent stays online until next service restart; once the service restarts
without a valid PAT, the agent goes offline and all queued pipeline jobs
hang.

## Prerequisites
- Access to Azure DevOps with permissions to create PATs
- Access to dev KV (Key Vault Administrator role)
- SSH access to agent VM (RUN-007)

## Steps

1. Generate new PAT in Azure DevOps:
   - User avatar (top-right) → Personal access tokens → + New Token
   - Name: boa-agent-registration-<YYYY-MM-DD>
   - Expiration: 30 days
   - Scope: Custom defined → Agent Pools (read & manage)
   - Create → copy token to clipboard

2. Update KV secret:
   az keyvault secret set \
     --vault-name kv-boa-dev-8459 \
     --name azdo-agent-pat \
     --value "<new-pat>"

3. SSH to vm-boa-agent-01 (RUN-007).

4. Stop the agent service:
   sudo systemctl stop "vsts.agent.kprempawan1.boa-self-hosted.*"

5. Remove old registration:
   cd /opt/azagent
   sudo -u azureuser ./config.sh remove --auth pat --token "<new-pat>"

6. Re-register with new PAT:
   sudo -u azureuser ./config.sh \
     --unattended \
     --url https://dev.azure.com/kprempawan1 \
     --auth pat --token "<new-pat>" \
     --pool boa-self-hosted \
     --agent "$(hostname)" \
     --acceptTeeEula

7. Restart service:
   sudo ./svc.sh install azureuser
   sudo ./svc.sh start

8. Verify in Azure DevOps:
   Org settings → Agent pools → boa-self-hosted → agent shows Online

9. Revoke old PAT in Azure DevOps:
   User avatar → Personal access tokens → find old → Revoke

## Emergency: PAT already expired and agent offline

If you discover the agent is offline because the PAT already expired:

1. Generate new PAT (step 1 above)
2. Update KV secret (step 2)
3. Run tf-platform pipeline with pool=microsoft-hosted (bypasses dead agent)
   to apply hub (no-op if no changes), proving the fallback works.
4. SSH to the VM via RUN-007 Path 1 (temporary public IP if needed)
5. Continue from step 4 above

## Future
When SP-based agent registration is GA (ADR-012), this runbook is replaced
by a Terraform-managed federated credential — no manual rotation.
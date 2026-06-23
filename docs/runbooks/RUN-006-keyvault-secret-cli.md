# RUN-006: Read and Write Key Vault Secrets via CLI

## Status
Active

## Purpose
Manual secret read/write during development. Production secret rotation
goes through pipelines, not this runbook.

## Prerequisites
- KV exists (kv-boa-dev-8459 for dev)
- You have Key Vault Administrator role on the target KV
- az login session active
- During bootstrap window: laptop has direct access via temporarily
  enabled public access OR you SSH to the agent VM first
- After PLAT-3.4 hardening: agent VM only

## Steps

Write a secret:
    az keyvault secret set \
      --vault-name kv-boa-dev-8459 \
      --name jwt-signing-key \
      --value "$(openssl rand -base64 32)"

Read a secret:
    az keyvault secret show \
      --vault-name kv-boa-dev-8459 \
      --name jwt-signing-key \
      --query value -o tsv

List all secrets:
    az keyvault secret list \
      --vault-name kv-boa-dev-8459 \
      --query "[].name" -o table

Delete a secret (goes to soft-delete):
    az keyvault secret delete \
      --vault-name kv-boa-dev-8459 \
      --name jwt-signing-key

Recover a soft-deleted secret:
    az keyvault secret recover \
      --vault-name kv-boa-dev-8459 \
      --name jwt-signing-key

## Common failures

| Symptom | Cause | Fix |
|---|---|---|
| 403 Forbidden | Role not assigned to your user | Re-run terraform apply or assign role manually |
| 403 from inside VNet, OK outside | Public access disabled, no PE yet | Apply spoke PE first |
| "vault is in soft-deleted state" | Old vault still in retention | Wait 7 days OR use different name |
| 404 on first read | Role assignment propagation delay | Wait 30 seconds, retry |
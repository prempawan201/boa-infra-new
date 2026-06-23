# RUN-011: Add a Workload Identity for a New Microservice

## Status
Active

## Purpose
Procedure for wiring up a new microservice to authenticate to Azure via
Workload Identity. Repeat for each microservice in PLAT-7+.

## Prerequisites
- AKS cluster exists with oidc_issuer_enabled = true
- The microservice's Kubernetes namespace and SA name are decided
- Terraform code lives in infra-terraform repo

## Steps

1. Decide the K8s namespace and SA name. Convention:
   - namespace: bank-of-anthos (or per-env: bank-of-anthos-dev)
   - sa name: <service-name>-sa (e.g. userservice-sa)

2. In environments/<env>/main.tf, add a module call:

   module "userservice_wi" {
     source = "../../modules/workload-identity"
     app_name                 = "wi-userservice-${var.environment}"
     k8s_namespace            = "bank-of-anthos"
     k8s_service_account_name = "userservice-sa"
     aks_oidc_issuer_url      = module.aks.oidc_issuer_url
   }

3. Assign Azure roles needed by the service:

   resource "azurerm_role_assignment" "userservice_kv" {
     scope                = module.keyvault.id
     role_definition_name = "Key Vault Secrets User"
     principal_id         = module.userservice_wi.service_principal_object_id
   }

4. Apply via pipeline (env=dev, action=apply, pool=self-hosted)

5. Get the client ID:
   terraform -chdir=environments/dev output -raw userservice_wi_client_id

6. In the microservice's Helm chart values:

   serviceAccount:
     name: userservice-sa
     annotations:
       azure.workload.identity/client-id: "<client-id-from-step-5>"

   podLabels:
     azure.workload.identity/use: "true"

7. Deploy the microservice. First call from the pod to Azure should succeed.

## Common failures

| Symptom | Cause | Fix |
|---------|-------|-----|
| 401/403 from Azure | Missing pod label | Add azure.workload.identity/use: "true" |
| 401 with token issue error | Subject mismatch on federation | Recheck namespace + SA name match exactly |
| Permission denied on KV | Role not yet propagated or not assigned | Wait 30s; verify azurerm_role_assignment exists |
| No federated token mounted | SA missing client-id annotation | Re-apply SA with annotation |
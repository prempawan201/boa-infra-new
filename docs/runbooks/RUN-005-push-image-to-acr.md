# RUN-005: Push Your First Image to the Private ACR

## Status
Active during bootstrap window (public access ON). Update for in-VNet
push path after PLAT-3.4 lockdown.

## Purpose
Procedure for pushing a container image to the platform ACR. Used during
PLAT-3.1 verification and any time during the bootstrap window when an
image needs to be made available to AKS for testing.

## Prerequisites
- ACR exists (acrbankofanthos8459 or check current name in acr state output)
- You have AcrPush role on the registry (or admin access via Entra ID)
- Public network access is enabled (PLAT-3.1 bootstrap window — true)
  OR you are running this from the in-VNet agent VM (PLAT-3.4 onward)
- Docker installed locally
- az CLI session active

## Steps

1. Find the ACR login server:
   az acr show -n acrbankofanthos8459 --query loginServer -o tsv
   Expected: acrbankofanthos8459.azurecr.io

2. Log in to ACR:
   az acr login -n acrbankofanthos8459
   Expected: "Login Succeeded"

3. Tag a local image for ACR:
   docker pull nginx:1.27
   docker tag nginx:1.27 acrbankofanthos8459.azurecr.io/test-nginx:smoke

4. Push:
   docker push acrbankofanthos8459.azurecr.io/test-nginx:smoke
   Expected: blob and manifest uploads complete

5. Verify:
   az acr repository list -n acrbankofanthos8459 -o table
   Expected: test-nginx listed

   az acr repository show-tags -n acrbankofanthos8459 \
     --repository test-nginx -o table
   Expected: smoke

## Post-PLAT-3.4 hardening — push from inside VNet

After ACR public access is disabled (PLAT-3.4), pushes from outside the
VNet fail. The above procedure must run from the agent VM:

1. SSH to vm-boa-agent-01 (RUN-007)
2. az login --identity   (uses the VM managed identity)
3. Follow steps 1-5 above

## Common failures

| Symptom | Cause | Fix |
|---------|-------|-----|
| 401 Unauthorized on az acr login | Your account lacks AcrPush | Assign AcrPush via portal or Terraform |
| Connection refused / timeout | Public access disabled, pushing from laptop | Switch to agent VM (RUN-007) |
| denied: requested access to the resource is denied | Wrong scope on AAD token | az logout && az login, retry |
| Image push hangs at "preparing" | Large image, slow connection | Wait, or push from agent VM (faster from inside Azure) |
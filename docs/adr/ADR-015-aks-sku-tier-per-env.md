# ADR-015: AKS SKU Tier per Environment

## Status
Accepted

## Context
AKS has three control-plane SKU tiers:
- Free: 99.5% best-effort, $0
- Standard: 99.95% SLA, ~$73/cluster/month
- Premium: 99.95% SLA + LTS Kubernetes, ~$146/cluster/month

Free has no financial SLA. Standard and Premium have backed SLAs.

## Decision
- dev/qa: Free tier
- prod: Standard tier

Premium is reserved for clusters needing Kubernetes LTS support — not
applicable for our learning platform.

## Consequences
+ Cost-appropriate: dev/qa pay $0, prod pays for SLA
+ Standard's 99.95% SLA matches Bank of Anthos production expectations
- Free tier control plane outages are not credited (Microsoft will fix
  but won't refund)
- If dev needs to be promoted to long-running staging, revisit
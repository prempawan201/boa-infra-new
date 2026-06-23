# ADR-010: Centralized Log Analytics Workspace in Hub

## Status
Accepted

## Context
Every Azure resource emits logs. Options for collection:
1. Per-environment LA workspace
2. Single shared LA workspace in hub
3. Per-resource-type workspace (e.g. one for AKS, one for everything else)

## Decision
Single Log Analytics workspace log-boa-platform-eus2 in the hub resource
group. All platform resources (ACR, KV per env, AKS per env, NSGs per env)
send diagnostic logs to this single workspace.

Each consumer module accepts an optional log_analytics_workspace_id input
and creates an azurerm_monitor_diagnostic_setting only if the input is
non-null. This pattern keeps modules reusable in environments without LA
(testing, isolated examples) while wiring up the central workspace in
real deployments.

SKU: PerGB2018 (pay-as-you-go). Retention: 30 days for the learning
platform; 90 days minimum for any production deployment.

Archive to storage account after retention is deferred to Week 3.

## Consequences
+ Cross-environment correlation in one KQL pane
+ One bill, one retention setting, one access control point
+ Standard hub-spoke logging pattern
- Single point of failure for logs (mitigated by Azure SLA + multi-AZ LA)
- Workspace permissions must be scoped carefully — dev engineers should
  not be able to read prod logs without elevated access; handled via
  Log Analytics RBAC roles scoped by query
- Cost scales with total platform log volume; control via diagnostic
  category selection (we deliberately don't log every metric)
- Cross-state dependency: ACR (in environments/acr) reads workspace ID
  from hub state. Apply order: hub before acr.
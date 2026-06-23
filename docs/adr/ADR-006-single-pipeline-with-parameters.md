# ADR-006: Single Parameterized Pipeline vs Pipeline-per-Environment

## Status
Accepted

## Context
The platform supports five Terraform root modules (hub, dns, dev, qa, prod)
with three possible actions each (plan, apply, destroy). Options:

1. One pipeline per environment per action (15 pipelines)
2. One pipeline per environment, action as parameter (5 pipelines)
3. One pipeline with environment + action as parameters (1 pipeline)

## Decision
Single pipeline tf-platform at pipelines/terraform.yml with runtime
parameters: environment (hub|dns|dev|qa|prod) and action (plan|apply|destroy).
Flat Task Assistant YAML format using TerraformTaskV4 tasks. Conditional
execution on apply and destroy steps via condition expressions.

## Consequences
+ One source of truth for pipeline logic
+ No drift between environment pipelines
+ Operator sees one familiar interface regardless of target
+ Adding a new environment is a parameter value addition
- All-or-nothing pipeline updates — a bug affects all environments
- No per-environment approval gates in flat format (deferred to Week 3)
- Wrong environment selection is possible — mitigated by parameter dropdowns
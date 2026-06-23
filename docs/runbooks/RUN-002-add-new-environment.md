# RUN-002: Add a New Environment to the Platform

## Status
Stub — flesh out when first non-dev environment is built

## Purpose
Procedure for adding a new environment (e.g. staging, uat) to the platform.

## Prerequisites
- Bootstrap (RG, storage account, tfstate container) already exists
- Service principal sp-boa-platform-tf has Contributor on the subscription

## Steps (high-level)
1. Copy environments/dev/ to environments/<new-env>/
2. Update backend.tf key to <new-env>.tfstate
3. Update terraform.tfvars environment and common_tags to match
4. Choose a non-overlapping CIDR for the spoke VNet
5. Run terraform init && terraform plan in the new folder
6. Open a PR for the new env folder
7. Once merged, trigger the apply pipeline with environment parameter set

## Detail
TODO: fill in when we actually do this.
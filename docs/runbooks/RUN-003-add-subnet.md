# RUN-003: Add a New Subnet to an Existing VNet

## Status
Stub — flesh out on first real subnet addition

## Purpose
Procedure for adding a new subnet without disrupting existing workloads.

## Prerequisites
- VNet exists and has unallocated address space
- Decide CIDR that does not overlap existing subnets

## Steps
1. Pick a CIDR that fits in the parent VNet's /16
2. Edit the module (modules/spoke-networking or hub-networking) to add the subnet
3. If the subnet needs an NSG, add it and the association
4. Add the subnet's outputs to outputs.tf
5. Run terraform plan in the appropriate environment
6. Review the plan — ensure no existing resources are recreated
7. Apply

## Notes
- Adding a subnet does not require VNet recreation
- Deleting a subnet does require it to be empty first
- Reserved names (GatewaySubnet, AzureBastionSubnet, AzureFirewallSubnet)
  must match exactly — Azure won't accept variations
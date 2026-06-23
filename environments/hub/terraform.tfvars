subscription_id = "cad883ef-38be-4c80-9913-4aaa7aac8d6d"
location        = "eastus2"
hub_cidr        = "10.0.0.0/16"
your_home_ip    = "171.79.56.242/32" # curl ifconfig.me

common_tags = {
  workload    = "bank-of-anthos"
  owner       = "prem"
  lifecycle   = "persistent"
  managed-by  = "terraform"
  cost-center = "learning"
}

log_analytics_name = "log-boa-platform-eus2"

agent_vm_name  = "vm-boa-agent-01"
agent_vm_size  = "Standard_D2s_v3" # B2s is cheaper if you want to trim idle cost
azdo_org_url   = "https://dev.azure.com/kprempawan1"
azdo_pool_name = "boa-self-hosted"

agent_ssh_public_key = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIEJHIpRcM5X3c0gz3RZJmGscAmnYnXChah9+Uoq/bjVP prem_201@PPK"

# No PAT / KV vars — agent uses managed_identity. The agent's UAMI
# (output agent_uami_client_id) must be registered once in the ADO
# org — see README.
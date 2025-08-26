#!/bin/bash
set -e

# Ensure script runs from terraform/testing/ and finds terraform/ state
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
TF_DIR="$SCRIPT_DIR/.."

# Load .env from terraform/ directory
# shellcheck disable=SC1091
if [ -f "$TF_DIR/.env" ]; then
  source "$TF_DIR/.env"
else
  echo "Error: $TF_DIR/.env not found"
  exit 1
fi

# Helper function to compare Terraform output with Azure resource
compare() {
  local name=$1
  local tf_value=$2
  local az_value=$3
  if [ "$tf_value" == "$az_value" ]; then
    echo "$name matches"
  else
    echo "$name mismatch! Terraform: $tf_value, Azure: $az_value"
    exit 1
  fi
}

# Change to terraform/ directory to ensure terraform output works
cd "$TF_DIR"

# 1. Resource Group
rg_name=$(terraform output -raw rg_name)
rg_id=$(terraform output -raw rg_id)
actual_rg_id=$(az group show --name "$rg_name" --query id -o tsv)
compare "rg_id" "$rg_id" "$actual_rg_id"

# 2. Networking
vnet_id=$(terraform output -raw vnet_id)
actual_vnet_id=$(az network vnet show --ids "$vnet_id" --query id -o tsv)
compare "vnet_id" "$vnet_id" "$actual_vnet_id"

private_subnet_id=$(terraform output -raw private_subnet_id)
actual_private_subnet_id=$(az network vnet subnet show --ids "$private_subnet_id" --query id -o tsv)
compare "private_subnet_id" "$private_subnet_id" "$actual_private_subnet_id"

bastion_subnet_id=$(terraform output -raw bastion_subnet_id)
actual_bastion_subnet_id=$(az network vnet subnet show --ids "$bastion_subnet_id" --query id -o tsv)
compare "bastion_subnet_id" "$bastion_subnet_id" "$actual_bastion_subnet_id"

public_subnet_id=$(terraform output -raw public_subnet_id)
actual_public_subnet_id=$(az network vnet subnet show --ids "$public_subnet_id" --query id -o tsv)
compare "public_subnet_id" "$public_subnet_id" "$actual_public_subnet_id"

postgres_vm_subnet_id=$(terraform output -raw postgres_vm_subnet_id)
actual_postgres_vm_subnet_id=$(az network vnet subnet show --ids "$postgres_vm_subnet_id" --query id -o tsv)
compare "postgres_vm_subnet_id" "$postgres_vm_subnet_id" "$actual_postgres_vm_subnet_id"

nat_gateway_id=$(terraform output -raw nat_gateway_id)
actual_nat_gateway_id=$(az network nat gateway show --ids "$nat_gateway_id" --query id -o tsv)
compare "nat_gateway_id" "$nat_gateway_id" "$actual_nat_gateway_id"

nsg_id=$(terraform output -raw nsg_id)
actual_nsg_id=$(az network nsg show --ids "$nsg_id" --query id -o tsv)
compare "nsg_id" "$nsg_id" "$actual_nsg_id"

nat_public_ip=$(terraform output -raw nat_public_ip)
actual_nat_public_ip=$(az network public-ip list \
  --resource-group "$rg_name" \
  --query "[?ipAddress=='$nat_public_ip'].ipAddress" -o tsv)

compare "nat_public_ip" "$nat_public_ip" "$actual_nat_public_ip"

# 3. Bastion
bastion_id=$(terraform output -raw bastion_id)
actual_bastion_id=$(az network bastion show --ids "$bastion_id" --query id -o tsv)
compare "bastion_id" "$bastion_id" "$actual_bastion_id"

bastion_pip_id=$(terraform output -raw bastion_pip_id)
actual_bastion_pip_id=$(az network public-ip show --ids "$bastion_pip_id" --query id -o tsv)
compare "bastion_pip_id" "$bastion_pip_id" "$actual_bastion_pip_id"

# 4. VM
vm_id=$(terraform output -raw vm_id)
actual_vm_id=$(az vm show --ids "$vm_id" --query id -o tsv)
compare "vm_id" "$vm_id" "$actual_vm_id"

vm_nic_id=$(terraform output -raw vm_nic_id)
actual_vm_nic_id=$(az network nic show --ids "$vm_nic_id" --query id -o tsv)
compare "vm_nic_id" "$vm_nic_id" "$actual_vm_nic_id"

vm_principal_id=$(terraform output -raw vm_principal_id)
actual_vm_principal_id=$(az ad sp show --id "$vm_principal_id" --query id -o tsv || echo "")
compare "vm_principal_id" "$vm_principal_id" "$actual_vm_principal_id"

# 5. Postgres VM
postgres_vm_id=$(terraform output -raw postgres_vm_id)
actual_postgres_vm_id=$(az vm show --ids "$postgres_vm_id" --query id -o tsv)
compare "postgres_vm_id" "$postgres_vm_id" "$actual_postgres_vm_id"

# 6. App Gateway
# Compare public IP address (not just ID)
app_gw_public_ip=$(terraform output -raw app_gw_public_ip)
actual_app_gw_public_ip=$(az network public-ip list \
  --resource-group "$rg_name" \
  --query "[?ipAddress=='$app_gw_public_ip'].ipAddress" -o tsv)

compare "app_gw_public_ip" "$app_gw_public_ip" "$actual_app_gw_public_ip"

# 8. Test website endpoints
echo "Testing website endpoints..."
curl -s -o /dev/null -w "%{http_code}\n" "http://$app_gw_public_ip/health/" | grep -q 200 && echo "Health endpoint OK" || echo "Health endpoint failed"
curl -s -o /dev/null -w "%{http_code}\n" "http://$app_gw_public_ip/swagger/" | grep -q 200 && echo "Swagger endpoint OK" || echo "Swagger endpoint failed"
curl -s -o /dev/null -w "%{http_code}\n" "http://$app_gw_public_ip/admin/" | grep -q 302 && echo "Admin endpoint OK (302 redirect expected)" || echo "Admin endpoint failed"
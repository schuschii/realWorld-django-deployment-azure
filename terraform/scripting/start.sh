#!/bin/bash
set -e
# Always work from terraform root (parent of scripting/)
cd "$(dirname "$0")/.."

# ---- Load updated .env values ----
set -a
# shellcheck disable=SC1091
source "./.env"
set +a


# ---- Export TF_VARs for Terraform ----
export TF_VAR_subscription_id="$ARM_SUBSCRIPTION_ID"
export TF_VAR_postgres_user="$POSTGRES_USER"
export TF_VAR_postgres_password="$POSTGRES_PASSWORD"
export TF_VAR_postgres_db="$POSTGRES_DB"

TF_VAR_ssh_public_key="$(cat ./keys/azure_id_rsa.pub)"
export TF_VAR_ssh_public_key

terraform fmt
terraform validate
terraform plan
terraform apply
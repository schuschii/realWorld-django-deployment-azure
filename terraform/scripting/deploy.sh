#!/bin/bash
set -e

# Build Docker image in app
cd "$(dirname "$0")/../../app"
echo ">>> Building Docker image in $(pwd)..."

docker buildx build --platform linux/amd64 -t realworldacr.azurecr.io/realworld-django:latest .

# Push Docker image to ACR 
az acr login --name realworldacr
docker push realworldacr.azurecr.io/realworld-django:latest

# Deploy to VM from ./terraform 
cd "$(dirname "$0")/.."
echo ">>> Back in $(pwd) (terraform/)"
az vm run-command invoke \
  --resource-group realworld-rg \
  --name backend-vm \
  --command-id RunShellScript \
  --scripts '
    set -e
    echo ">>> Logged into backend VM, pulling image..."

    # Login with managed identity (no browser)
    az login --identity
    az acr login --name realworldacr

    # Pull latest image
    docker pull realworldacr.azurecr.io/realworld-django:latest

    # Run migrations
    docker run --rm \
      --env-file /home/azureuser/.env \
      realworldacr.azurecr.io/realworld-django:latest \
      python manage.py migrate

    # Stop old container if exists
    docker rm -f realworld-django || true

    # Run app container
    docker run -d -p 8000:8000 \
      --name realworld-django \
      --env-file /home/azureuser/.env \
      realworldacr.azurecr.io/realworld-django:latest
  '
# Test endpoints through App Gateway 
app_gw_public_ip=$(az vm run-command invoke \
  --resource-group realworld-rg \
  --name backend-vm \
  --command-id RunShellScript \
  --scripts "grep APP_GATEWAY_PUBLIC_IP /home/azureuser/.env | cut -d'=' -f2" \
  --query "value[0].message" -o tsv | tr -d '\r')

echo "Application Gateway public IP (from VM .env): $app_gw_public_ip"

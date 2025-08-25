#!/bin/bash
set -e

# --- CONFIGURATION ---
APP_VM_IP=$(terraform output -raw vm_public_ip)       # VM with backend container
DB_VM_IP=$(terraform output -raw postgres_vm_ip)     # VM with DB container
APP_CONTAINER="myapp"
DB_CONTAINER="mydb"
DB_USER="user"
DB_NAME="mydb"
APP_PORT=8080
APP_HEALTH_ENDPOINT="/health"
SSH_USER="azureuser"   # Replace with your VM user

# --- 1. Check if containers are running ---
ssh "$SSH_USER@$APP_VM_IP" "docker ps --format '{{.Names}}' | grep -w '$APP_CONTAINER'" \
  && echo "App container running" \
  || { echo "App container NOT running"; exit 1; }

ssh "$SSH_USER@$DB_VM_IP" "docker ps --format '{{.Names}}' | grep -w '$DB_CONTAINER'" \
  && echo "DB container running" \
  || { echo "DB container NOT running"; exit 1; }

# --- 2. Check database connectivity ---
ssh "$SSH_USER@$DB_VM_IP" "docker exec $DB_CONTAINER psql -U $DB_USER -d $DB_NAME -c '\l'" \
  && echo "Database connectivity OK" \
  || { echo "DB connection failed"; exit 1; }

# --- 3. Check app health endpoint ---
status=$(ssh "$SSH_USER@$APP_VM_IP" "curl -s -o /dev/null -w '%{http_code}' http://localhost:$APP_PORT$APP_HEALTH_ENDPOINT")
if [ "$status" -eq 200 ]; then
  echo "App health endpoint OK"
else
  echo "App health endpoint failed with status $status"
  exit 1
fi

# --- 4. Optional: check logs for errors ---
ssh "$SSH_USER@$APP_VM_IP" "docker logs $APP_CONTAINER 2>&1 | grep -i 'error'" \
  && echo "Errors found in app logs" \
  || echo "No errors in app logs"
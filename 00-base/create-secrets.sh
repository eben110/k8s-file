#!/usr/bin/env bash
set -euo pipefail

# Demo-grade secrets for the OpenTelemetry Demo deployment.
# In production these would come from AWS Secrets Manager or SealedSecrets.
# Do NOT commit real credentials here.

PG_PASSWORD="${PG_PASSWORD:-password123}"
ADMIN_PASSWORD="${ADMIN_PASSWORD:-password123}"
LLM_KEY="${LLM_API_KEY:-sk-ant-placeholder-replace-with-your-key}"

echo "Creating postgres-secrets in ecommerce-data..."
kubectl create secret generic postgres-secrets -n ecommerce-data \
  --from-literal=POSTGRES_PASSWORD="$PG_PASSWORD" \
  --from-literal=POSTGRES_ASTRONOMY_PASSWORD="$PG_PASSWORD" \
  --from-literal=POSTGRES_MONITORING_PASSWORD="$PG_PASSWORD" \
  --dry-run=client -o yaml | kubectl apply -f -

echo "Creating app-secrets in ecommerce-app..."
kubectl create secret generic app-secrets -n ecommerce-app \
  --from-literal=ACCOUNTING_DB_CONNECTION_STRING="postgres://postgres:${PG_PASSWORD}@astronomy-db.ecommerce-data.svc.cluster.local:5432/accounting" \
  --from-literal=DB_CONNECTION_STRING="postgres://postgres:${PG_PASSWORD}@astronomy-db.ecommerce-data.svc.cluster.local:5432/product_catalog" \
  --from-literal=PRODUCT_CATALOG_DB_CONNECTION_STRING="postgres://postgres:${PG_PASSWORD}@astronomy-db.ecommerce-data.svc.cluster.local:5432/product_catalog" \
  --from-literal=FLAGD_UI_SECRET_KEY_BASE="0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef" \
  --dry-run=client -o yaml | kubectl apply -f -

echo "Creating collector-secrets in observability..."
kubectl create secret generic collector-secrets -n observability \
  --from-literal=POSTGRES_MONITORING_PASSWORD="$PG_PASSWORD" \
  --dry-run=client -o yaml | kubectl apply -f -

echo "Creating grafana-admin in observability..."
kubectl create secret generic grafana-admin -n observability \
  --from-literal=admin-user=admin \
  --from-literal=admin-password="$ADMIN_PASSWORD" \
  --dry-run=client -o yaml | kubectl apply -f -

echo "Creating basic-auth in ecommerce-app..."
# htpasswd format — user:password base64-encoded. For demo only.
AUTH_STRING=$(printf "admin:%s" "$ADMIN_PASSWORD" | base64)
kubectl create secret generic basic-auth -n ecommerce-app \
  --from-literal=auth="admin:${AUTH_STRING}" \
  --dry-run=client -o yaml | kubectl apply -f -

echo "Creating ai-secrets in ai-assistant..."
kubectl create secret generic ai-secrets -n ai-assistant \
  --from-literal=LLM_API_KEY="$LLM_KEY" \
  --dry-run=client -o yaml | kubectl apply -f -

echo "All secrets created."
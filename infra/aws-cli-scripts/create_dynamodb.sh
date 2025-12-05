#!/bin/bash

################################################################################
# DynamoDB Table Creation Script
# Creates a DynamoDB table named 'tracking' with on-demand pricing
# AWS CLI required and configured
################################################################################

set -e

# Configuration
TABLE_NAME="${1:-tracking}"
AWS_REGION="${2:-us-east-1}"

echo "═══════════════════════════════════════════════════════════════"
echo "DynamoDB Table Creation"
echo "═══════════════════════════════════════════════════════════════"
echo "Table Name: $TABLE_NAME"
echo "Region:     $AWS_REGION"
echo ""

# Check if table already exists
echo "[*] Checking if table '$TABLE_NAME' already exists..."
if aws dynamodb describe-table \
  --table-name "$TABLE_NAME" \
  --region "$AWS_REGION" \
  2>/dev/null; then
  echo "[✓] Table already exists. Skipping creation."
  exit 0
fi

echo "[*] Table does not exist. Creating..."

# Create DynamoDB table with PAY_PER_REQUEST billing
# - Primary key: id (String)
# - TTL attribute: ttl (for automatic cleanup of old records)
# - On-demand billing (no need to provision capacity)
aws dynamodb create-table \
  --table-name "$TABLE_NAME" \
  --attribute-definitions \
    AttributeName=id,AttributeType=S \
  --key-schema \
    AttributeName=id,KeyType=HASH \
  --billing-mode PAY_PER_REQUEST \
  --region "$AWS_REGION" \
  --tags Key=Environment,Value=provesi Key=Experiment,Value=ASR-S4

echo "[✓] Table creation request submitted."

# Wait for table to be created (active status)
echo "[*] Waiting for table to be ACTIVE (this may take 1-2 minutes)..."
aws dynamodb wait table-exists \
  --table-name "$TABLE_NAME" \
  --region "$AWS_REGION"

echo "[✓] Table is now ACTIVE."

# Enable TTL on the table (optional, but recommended for cost optimization)
echo "[*] Enabling TTL on 'ttl' attribute..."
sleep 5  # Wait a moment before enabling TTL
aws dynamodb update-time-to-live \
  --table-name "$TABLE_NAME" \
  --time-to-live-specification Enabled=true,AttributeName=ttl \
  --region "$AWS_REGION" \
  2>/dev/null || echo "[!] TTL may already be enabled or not available in this region"

echo "[✓] DynamoDB table creation complete!"
echo ""
echo "Table Details:"
aws dynamodb describe-table \
  --table-name "$TABLE_NAME" \
  --region "$AWS_REGION" \
  --query 'Table.[TableName,TableStatus,BillingModeSummary.BillingMode,TableArn]' \
  --output table

#!/bin/bash

################################################################################
# Cognito User Pool & App Client Creation Script
# Creates a Cognito User Pool and application client for ASR-S4-3 (Security)
# Outputs ARNs and credentials for reference
################################################################################

set -e

# Configuration
POOL_NAME="${1:-provesi-tracking-pool}"
APP_NAME="${2:-tracking-app}"
AWS_REGION="${3:-us-east-1}"
CALLBACK_URL="${4:-http://localhost:8080/callback}"

echo "═══════════════════════════════════════════════════════════════"
echo "Cognito User Pool & App Client Creation"
echo "═══════════════════════════════════════════════════════════════"
echo "Pool Name:    $POOL_NAME"
echo "App Name:     $APP_NAME"
echo "Region:       $AWS_REGION"
echo "Callback URL: $CALLBACK_URL"
echo ""

# Check if pool already exists
echo "[*] Checking for existing Cognito user pool..."
POOL_ID=$(aws cognito-idp list-user-pools \
  --max-results 10 \
  --region "$AWS_REGION" \
  --query "UserPools[?Name=='$POOL_NAME'].Id" \
  --output text)

if [ -n "$POOL_ID" ]; then
  echo "[!] User pool already exists: $POOL_ID"
else
  echo "[*] Creating Cognito User Pool: $POOL_NAME"
  
  # Create user pool with security settings
  POOL_OUTPUT=$(aws cognito-idp create-user-pool \
    --pool-name "$POOL_NAME" \
    --region "$AWS_REGION" \
    --policies 'PasswordPolicy={MinimumLength=8,RequireUppercase=true,RequireLowercase=true,RequireNumbers=true,RequireSymbols=false}' \
    --auto-verified-attributes email \
    --username-attributes email \
    --schema Name=email,AttributeDataType=String,Mutable=true \
    --output json)
  
  POOL_ID=$(echo "$POOL_OUTPUT" | jq -r '.UserPool.Id')
  POOL_ARN=$(echo "$POOL_OUTPUT" | jq -r '.UserPool.Arn')
  
  echo "[✓] User Pool created: $POOL_ID"
  echo "[✓] Pool ARN: $POOL_ARN"
fi

# Get pool details if it already existed
if [ -z "$POOL_ARN" ]; then
  POOL_ARN=$(aws cognito-idp describe-user-pool \
    --user-pool-id "$POOL_ID" \
    --region "$AWS_REGION" \
    --query 'UserPool.Arn' \
    --output text)
  echo "[✓] Pool ARN: $POOL_ARN"
fi

# Create app client for the user pool
echo "[*] Creating App Client: $APP_NAME"

APP_CLIENT_OUTPUT=$(aws cognito-idp create-user-pool-client \
  --user-pool-id "$POOL_ID" \
  --client-name "$APP_NAME" \
  --region "$AWS_REGION" \
  --generate-secret \
  --explicit-auth-flows ALLOW_USER_PASSWORD_AUTH ALLOW_REFRESH_TOKEN_AUTH ALLOW_ADMIN_USER_PASSWORD_AUTH \
  --supported-identity-providers COGNITO \
  --callback-urls "$CALLBACK_URL" \
  --logout-urls "$CALLBACK_URL" \
  --allowed-o-auth-flows code implicit \
  --allowed-o-auth-scopes openid profile email \
  --allowed-o-auth-flows-user-pool-client \
  --output json 2>/dev/null || echo "[!] App client may already exist")

if [ "$?" -eq 0 ]; then
  CLIENT_ID=$(echo "$APP_CLIENT_OUTPUT" | jq -r '.UserPoolClient.ClientId')
  CLIENT_SECRET=$(echo "$APP_CLIENT_OUTPUT" | jq -r '.UserPoolClient.ClientSecret')
  CLIENT_ARN=$(echo "$APP_CLIENT_OUTPUT" | jq -r '.UserPoolClient.ClientId')  # App client doesn't have ARN, using ID
  
  echo "[✓] App Client created: $CLIENT_ID"
else
  # Try to get existing client
  echo "[*] Attempting to retrieve existing App Client..."
  CLIENTS=$(aws cognito-idp list-user-pool-clients \
    --user-pool-id "$POOL_ID" \
    --region "$AWS_REGION" \
    --query "UserPoolClients[?ClientName=='$APP_NAME'].ClientId" \
    --output text)
  
  if [ -n "$CLIENTS" ]; then
    CLIENT_ID=$(echo "$CLIENTS" | awk '{print $1}')
    echo "[✓] Using existing App Client: $CLIENT_ID"
    CLIENT_SECRET="<retrieve-from-console-or-store>"
  else
    echo "[!] Could not create or find app client"
    exit 1
  fi
fi

# Create test user
echo "[*] Creating test user: testuser@provesi.local"
TEST_EMAIL="testuser@provesi.local"
TEST_PASSWORD="TempPassword123!"

aws cognito-idp admin-create-user \
  --user-pool-id "$POOL_ID" \
  --username "$TEST_EMAIL" \
  --region "$AWS_REGION" \
  --user-attributes Name=email,Value="$TEST_EMAIL" Name=email_verified,Value=true \
  --message-action SUPPRESS \
  --temporary-password "$TEST_PASSWORD" \
  2>/dev/null || echo "[!] Test user may already exist"

echo "[✓] Test user created or already exists: $TEST_EMAIL"

# Set permanent password for test user
aws cognito-idp admin-set-user-password \
  --user-pool-id "$POOL_ID" \
  --username "$TEST_EMAIL" \
  --password "$TEST_PASSWORD" \
  --permanent \
  --region "$AWS_REGION" \
  2>/dev/null || echo "[!] Could not set permanent password"

echo ""
echo "═══════════════════════════════════════════════════════════════"
echo "Cognito Setup Complete!"
echo "═══════════════════════════════════════════════════════════════"
echo ""
echo "Save these values for API Gateway configuration:"
echo ""
echo "User Pool ID:        $POOL_ID"
echo "User Pool ARN:       $POOL_ARN"
echo "App Client ID:       $CLIENT_ID"
echo "App Client Secret:   $CLIENT_SECRET"
echo "Region:              $AWS_REGION"
echo ""
echo "Test User Credentials:"
echo "Email:    $TEST_EMAIL"
echo "Password: $TEST_PASSWORD"
echo ""
echo "Next steps:"
echo "1. Configure API Gateway with Cognito authorizer"
echo "2. Use the Client ID and User Pool ID in the authorizer"
echo "3. Test with the provided test user credentials"
echo ""

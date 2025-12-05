# ASR-S4-3 Security Experiment - Complete Runbook

**Step-by-step guide to deploy and execute ASR-S4-3 (Security) experiment on AWS.**

Tests Cognito authentication, API Gateway authorizer, and WAF protection. Estimated time: **45-60 minutes**.

---

## Table of Contents

1. [Prerequisites](#prerequisites)
2. [Step 1: Create Cognito User Pool](#step-1-create-cognito-user-pool)
3. [Step 2: Create API Gateway with Cognito Authorizer](#step-2-create-api-gateway-with-cognito-authorizer)
4. [Step 3: Create WAF Web ACL](#step-3-create-waf-web-acl)
5. [Step 4: Test Authentication (401 Scenarios)](#step-4-test-authentication-401-scenarios)
6. [Step 5: Test Authorization (200 Scenario)](#step-5-test-authorization-200-scenario)
7. [Step 6: Test Rate Limiting & Attack Scenarios](#step-6-test-rate-limiting--attack-scenarios)
8. [Step 7: Capture Screenshots](#step-7-capture-screenshots)

---

## Prerequisites

- [ ] AWS Account with appropriate permissions
- [ ] Tracking service from ASR-S4-2 running (or new EC2 instance with tracking service)
- [ ] AWS CLI configured
- [ ] Postman or `curl` installed locally
- [ ] 45-60 minutes

---

## Step 1: Create Cognito User Pool

### Option A: Using Bash Script (Fastest)

```bash
# From local machine in provesi-sprint4 directory
bash infra/aws-cli-scripts/create_cognito.sh \
  provesi-tracking-pool \
  tracking-app \
  us-east-1
```

**Expected Output:**
```
User Pool ID:        us-east-1_xxxxxxxxxxxxx
User Pool ARN:       arn:aws:cognito-idp:us-east-1:...
App Client ID:       xxxxxxxxxxxxxxxxxxxxxxxxxx
Test User Email:     testuser@provesi.local
Password:            TempPassword123!
```

**Save these values for later use.**

### Option B: Using AWS Console (Manual)

**Navigation:**
1. AWS Console → Search "Cognito" → Click "Cognito"
2. Left sidebar → "User pools"
3. Button: "Create user pool"

**Pool Configuration:**

| Setting | Value |
|---------|-------|
| **Pool name** | `provesi-tracking-pool` |
| **Username attributes** | Email |
| **Password policy** | Minimum 8, require uppercase, lowercase, numbers |

**Sign-up Experience:**
- Email: ✓ Enabled
- Allow self sign-up: OFF

**MFA and Device Tracking:**
- MFA: OFF (for testing)

**Review and Create** → Pool created

### Option C: Using CloudFormation

```bash
aws cloudformation create-stack \
  --stack-name provesi-cognito-stack \
  --template-body file://infra/cloudformation/cognito-template.yaml \
  --parameters \
    ParameterKey=UserPoolName,ParameterValue=provesi-tracking-pool \
    ParameterKey=AppClientName,ParameterValue=tracking-app \
    ParameterKey=EmailAddress,ParameterValue=admin@provesi.local \
  --region us-east-1

# Wait for creation
aws cloudformation wait stack-create-complete \
  --stack-name provesi-cognito-stack \
  --region us-east-1

# Get outputs
aws cloudformation describe-stacks \
  --stack-name provesi-cognito-stack \
  --query 'Stacks[0].Outputs' \
  --region us-east-1
```

### Get Cognito Details

```bash
# Get User Pool ID
USER_POOL_ID=$(aws cognito-idp list-user-pools \
  --max-results 10 \
  --region us-east-1 \
  --query "UserPools[?Name=='provesi-tracking-pool'].Id" \
  --output text)

# Get App Client ID
APP_CLIENT_ID=$(aws cognito-idp list-user-pool-clients \
  --user-pool-id $USER_POOL_ID \
  --region us-east-1 \
  --query "UserPoolClients[0].ClientId" \
  --output text)

echo "User Pool ID: $USER_POOL_ID"
echo "App Client ID: $APP_CLIENT_ID"

# Get user pool ARN
USER_POOL_ARN=$(aws cognito-idp describe-user-pool \
  --user-pool-id $USER_POOL_ID \
  --region us-east-1 \
  --query 'UserPool.Arn' \
  --output text)

echo "User Pool ARN: $USER_POOL_ARN"
```

**Screenshot**: `CAP-S1` - Cognito User Pool created
```bash
# Console → Cognito → User pools → Click pool name
# Screenshot showing: Pool ID, General settings, User pool ARN
```

### Create Test User

```bash
# Create test user
aws cognito-idp admin-create-user \
  --user-pool-id $USER_POOL_ID \
  --username testuser@provesi.local \
  --user-attributes Name=email,Value=testuser@provesi.local Name=email_verified,Value=true \
  --message-action SUPPRESS \
  --region us-east-1

# Set permanent password
aws cognito-idp admin-set-user-password \
  --user-pool-id $USER_POOL_ID \
  --username testuser@provesi.local \
  --password "TestPassword123!" \
  --permanent \
  --region us-east-1

echo "Test user created successfully"
echo "Email: testuser@provesi.local"
echo "Password: TestPassword123!"
```

---

## Step 2: Create API Gateway with Cognito Authorizer

### Step 2a: Create API Gateway

**Navigation:**
1. AWS Console → API Gateway
2. Button: "Create API"
3. Choose: "REST API"
4. Settings:
   - **API name**: `provesi-tracking-api`
   - **Description**: Security testing API
   - **Endpoint type**: Regional
5. Click "Create API"

**Screenshot**: `CAP-S2` - API Gateway created
```bash
# Console → API Gateway → APIs → Select 'provesi-tracking-api'
# Screenshot showing: API name, endpoint type
```

### Step 2b: Create Cognito Authorizer

**From API Gateway console:**

1. **Left sidebar → Authorizers**
2. **Create Authorizer** button
3. **Configuration:**
   - **Name**: `CognitoAuth`
   - **Type**: Cognito User Pool
   - **Provider name**: Select `provesi-tracking-pool`
   - **Token source**: `Authorization`
   - **Token validation**: Leave unchecked (for testing)
4. **Create Authorizer**

### Step 2c: Create Proxy Integration

**From API Gateway console:**

1. **Left sidebar → Resources**
2. **Click "/" (root resource)**
3. **Right-click → Create Resource**
   - **Resource name**: `{proxy+}`
   - **Resource path**: `{proxy+}`
   - **✓ Enable API Gateway CORS**
   - **Create Resource**

4. **Select `{proxy+}` resource**
5. **Create Method → ANY**
   - **Integration type**: HTTP Proxy
   - **HTTP method**: ANY
   - **Endpoint URL**: `http://tracking-service-ip:8080/{proxy}`
   - **Create**

### Step 2d: Add Cognito Authorization to Method

1. **Select `ANY` method under `{proxy+}`**
2. **Method Request**
3. **Authorization**: 
   - Click dropdown → Select `CognitoAuth`
   - **API Key Required**: OFF
4. **Save**

### Step 2e: Deploy API

1. **Top menu → Deploy API**
2. **Stage**: `prod`
3. **Create new stage**: `prod`
4. **Deployment description**: "Initial deployment with Cognito auth"
5. **Deploy**

**Get API Endpoint:**

```bash
# Copy from deployment message or:
API_ENDPOINT=$(aws apigatewayv2 get-apis \
  --region us-east-1 \
  --query "Items[?Name=='provesi-tracking-api'].ApiEndpoint" \
  --output text)

# Note: This gets REST API differently
API_ID=$(aws apigateway get-rest-apis \
  --region us-east-1 \
  --query "items[?name=='provesi-tracking-api'].id" \
  --output text)

API_ENDPOINT="https://$API_ID.execute-api.us-east-1.amazonaws.com/prod"

echo "API Endpoint: $API_ENDPOINT"
```

**Screenshot**: `CAP-S3` - API Gateway deployed
```bash
# Console → API Gateway → Stages → prod
# Screenshot showing: Invoke URL, Resources, Methods
```

---

## Step 3: Create WAF Web ACL

### Option A: Using Bash Script (Fastest)

```bash
bash infra/aws-cli-scripts/create_waf.sh \
  provesi-tracking-waf \
  us-east-1 \
  2000
```

**Expected Output:**
```
Web ACL ID:  xxxxxxxx-xxxx-xxxx-xxxx-xxxxxxxxxxxx
Web ACL ARN: arn:aws:wafv2:...
```

### Option B: Using AWS Console

**Navigation:**
1. AWS Console → WAF & Shield
2. Left sidebar → "Web ACLs"
3. **Create Web ACL**

**Configuration:**
- **Resource type**: Regional resources
- **Web ACL name**: `provesi-tracking-waf`
- **CloudWatch metric name**: `provesi-tracking-waf`
- **Region**: `us-east-1`

**Add Rules:**
1. **Rate-based rule**:
   - Name: `RateLimitRule`
   - Type: Rate-based
   - Limit: 2000 requests in 5 minutes per IP
   - Action: Block

2. **Core Rule Group**:
   - Name: `AWSManagedRulesCommonRuleSet`
   - Vendor: AWS Managed Rules
   - Action: Block

3. **Default action**: Allow

**Click "Create Web ACL"**

### Attach WAF to API Gateway

**Via Console:**
1. API Gateway → APIs → `provesi-tracking-api`
2. **Settings** (left sidebar)
3. Scroll to **WAF and Shield Advanced**
4. **Associate Web ACL**
5. Select: `provesi-tracking-waf`
6. **Save**

**Via CLI:**

```bash
WAF_ARN="arn:aws:wafv2:us-east-1:xxxx:regional/webacl/provesi-tracking-waf/xxxxx"

aws apigateway associate-web-acl \
  --resource-arn $API_ID \
  --web-acl-arn $WAF_ARN \
  --region us-east-1
```

**Screenshot**: `CAP-S4` - WAF attached to API
```bash
# Console → API Gateway → Settings
# Screenshot showing: WAF Web ACL associated
```

---

## Step 4: Test Authentication (401 Scenarios)

### Test 4a: Unauthenticated Request

```bash
# Request WITHOUT token (should fail with 401)
curl -v https://<API_ID>.execute-api.us-east-1.amazonaws.com/prod/track/T1

# Expected response:
# HTTP/1.1 401 Unauthorized
# {"message":"Unauthorized"}
```

**Screenshot**: `CAP-S5a` - 401 Unauthenticated
```bash
# Screenshot of curl output showing HTTP 401 response
```

### Test 4b: Invalid Token

```bash
# Request with INVALID token
curl -v \
  -H "Authorization: Bearer invalid.token.here" \
  https://<API_ID>.execute-api.us-east-1.amazonaws.com/prod/track/T1

# Expected response:
# HTTP/1.1 401 Unauthorized
# {"message":"Unauthorized"}
```

**Screenshot**: `CAP-S5b` - 401 Invalid token
```bash
# Screenshot of curl output showing HTTP 401 response
```

### Test 4c: Expired Token

```bash
# Get expired token (example - use real JWT tool)
EXPIRED_TOKEN="eyJhbGc..."  # (expired JWT)

curl -v \
  -H "Authorization: Bearer $EXPIRED_TOKEN" \
  https://<API_ID>.execute-api.us-east-1.amazonaws.com/prod/track/T1

# Expected response:
# HTTP/1.1 401 Unauthorized
```

---

## Step 5: Test Authorization (200 Scenario)

### Step 5a: Obtain Valid JWT Token

```bash
# Get valid authentication token from Cognito
aws cognito-idp admin-initiate-auth \
  --user-pool-id $USER_POOL_ID \
  --client-id $APP_CLIENT_ID \
  --auth-flow ADMIN_NO_SRP_AUTH \
  --auth-parameters USERNAME=testuser@provesi.local,PASSWORD=TestPassword123! \
  --region us-east-1 \
  --output json > /tmp/auth_response.json

# Extract ID token
ID_TOKEN=$(jq -r '.AuthenticationResult.IdToken' /tmp/auth_response.json)
ACCESS_TOKEN=$(jq -r '.AuthenticationResult.AccessToken' /tmp/auth_response.json)

echo "ID Token: $ID_TOKEN"
echo "Access Token: $ACCESS_TOKEN"
```

### Step 5b: Test Authenticated Request

```bash
# Request WITH valid token (should succeed with 200)
curl -v \
  -H "Authorization: $ID_TOKEN" \
  https://<API_ID>.execute-api.us-east-1.amazonaws.com/prod/track/T1

# Expected response:
# HTTP/1.1 200 OK
# {"success":true,"source":"cache",...}
```

**Screenshot**: `CAP-S5c` - 200 Authenticated
```bash
# Screenshot of curl output showing HTTP 200 response
```

### Step 5c: Test POST with Authentication

```bash
# Create record with valid token
curl -v \
  -X POST \
  -H "Authorization: $ID_TOKEN" \
  -H "Content-Type: application/json" \
  -d '{"id":"T_SEC1","payload":{"test":"security"}}' \
  https://<API_ID>.execute-api.us-east-1.amazonaws.com/prod/track

# Expected response:
# HTTP/1.1 201 Created
# {"success":true,"id":"T_SEC1",...}
```

---

## Step 6: Test Rate Limiting & Attack Scenarios

### Test 6a: Rate Limiting (429 Response)

```bash
# Script to send multiple requests quickly
#!/bin/bash

TOKEN=$(jq -r '.AuthenticationResult.IdToken' /tmp/auth_response.json)
API_URL="https://<API_ID>.execute-api.us-east-1.amazonaws.com/prod"
COUNT=0
BLOCKED=0

for i in {1..2100}; do
  HTTP_CODE=$(curl -s -o /dev/null -w "%{http_code}" \
    -H "Authorization: $TOKEN" \
    "$API_URL/track/T1")
  
  ((COUNT++))
  
  if [ "$HTTP_CODE" == "429" ]; then
    ((BLOCKED++))
  fi
  
  if [ $((COUNT % 500)) -eq 0 ]; then
    echo "Requests: $COUNT, Blocked (429): $BLOCKED"
  fi
done

echo "Final: Sent $COUNT requests, Rate-limited: $BLOCKED times"
```

**Expected:**
```
After ~2000 requests: HTTP/1.1 429 Too Many Requests
WAF blocks further requests with rate limit error
```

**Screenshot**: `CAP-S6a` - 429 Rate limited
```bash
# Screenshot of HTTP 429 response from curl or Postman
```

### Test 6b: Simulate SQL Injection Attack

```bash
# Request with SQL injection payload
curl -v \
  -H "Authorization: $ID_TOKEN" \
  "https://<API_ID>.execute-api.us-east-1.amazonaws.com/prod/track/T1' OR '1'='1"

# Expected:
# HTTP/1.1 403 Forbidden
# WAF blocks malicious request pattern
```

**Screenshot**: `CAP-S6b` - 403 WAF blocks attack
```bash
# Screenshot of HTTP 403 response from WAF rule
```

### Test 6c: Simulate XSS Attack

```bash
# Request with XSS payload
curl -v \
  -H "Authorization: $ID_TOKEN" \
  -X POST \
  -H "Content-Type: application/json" \
  -d '{"id":"test","payload":{"xss":"<script>alert(1)</script>"}}' \
  "https://<API_ID>.execute-api.us-east-1.amazonaws.com/prod/track"

# Expected:
# HTTP/1.1 403 Forbidden
# WAF blocks XSS pattern
```

**Screenshot**: `CAP-S6c` - 403 WAF blocks XSS
```bash
# Screenshot of HTTP 403 response
```

---

## Step 7: Capture Screenshots

**Required Screenshots for ASR-S4-3:**

| Screenshot | Test | Details |
|-----------|------|---------|
| `CAP-S1` | Cognito Pool | User pool ID, ARN, settings |
| `CAP-S2` | API Gateway | REST API created, endpoint |
| `CAP-S3` | API Gateway Authorizer | Cognito authorizer attached to method |
| `CAP-S4` | WAF Attached | Web ACL associated to API |
| `CAP-S5a` | 401 Unauthenticated | curl output: Unauthorized |
| `CAP-S5b` | 401 Invalid Token | curl output: Unauthorized |
| `CAP-S5c` | 200 Authenticated | curl output: 200 OK response |
| `CAP-S6a` | 429 Rate Limited | curl output: Too Many Requests |
| `CAP-S6b` | 403 WAF SQL Injection | curl output: Forbidden (WAF) |
| `CAP-S6c` | 403 WAF XSS | curl output: Forbidden (WAF) |

---

## Testing Checklist

- [ ] **Authentication Tests:**
  - [ ] 401 without token
  - [ ] 401 with invalid token
  - [ ] 401 with expired token
  - [ ] 200 with valid token

- [ ] **Authorization Tests:**
  - [ ] GET request authorized
  - [ ] POST request authorized
  - [ ] Data correctly stored in DynamoDB

- [ ] **Rate Limiting Tests:**
  - [ ] First 2000 requests: 200 OK
  - [ ] Request 2001+: 429 Too Many Requests
  - [ ] Rate limit resets after 5 minutes

- [ ] **Attack Prevention Tests:**
  - [ ] SQL injection blocked (403)
  - [ ] XSS payload blocked (403)
  - [ ] Malformed requests rejected

---

## Cleanup

```bash
# Delete API Gateway
aws apigateway delete-rest-api \
  --rest-api-id $API_ID \
  --region us-east-1

# Delete WAF Web ACL
aws wafv2 delete-web-acl \
  --id <web-acl-id> \
  --scope REGIONAL \
  --region us-east-1

# Delete Cognito User Pool
aws cognito-idp delete-user-pool \
  --user-pool-id $USER_POOL_ID \
  --region us-east-1
```

---

## Troubleshooting

### API Gateway Returns "Unauthorized" for Valid Token

```bash
# Verify Cognito authorizer is attached
aws apigateway get-method \
  --rest-api-id $API_ID \
  --resource-id <resource-id> \
  --http-method GET \
  --region us-east-1

# Check authorizer configuration
aws apigateway get-authorizers \
  --rest-api-id $API_ID \
  --region us-east-1
```

### WAF Not Blocking Attacks

```bash
# Verify WAF is attached to API
aws apigateway get-stage \
  --rest-api-id $API_ID \
  --stage-name prod \
  --region us-east-1 \
  --query 'WebAclArn'

# Check WAF rule execution
# Console → WAF & Shield → Web ACLs → Select WAF → Requests tab
```

### Rate Limiting Not Working

```bash
# Check WAF metrics in CloudWatch
aws cloudwatch get-metric-statistics \
  --namespace AWS/WAFV2 \
  --metric-name BlockedRequests \
  --dimensions Name=Rule,Value=RateLimitRule Name=WebACL,Value=provesi-tracking-waf \
  --start-time 2024-01-15T00:00:00Z \
  --end-time 2024-01-15T23:59:59Z \
  --period 300 \
  --statistics Sum
```

---

## Summary

✓ Cognito User Pool created  
✓ API Gateway with Cognito authorizer deployed  
✓ WAF Web ACL created and attached  
✓ Authentication tests passed (401 scenarios)  
✓ Authorization tests passed (200 scenario)  
✓ Rate limiting validated (429 response)  
✓ Attack prevention tested (403 WAF blocks)  
✓ Screenshots captured  

**Experiment complete!**

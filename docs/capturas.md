# Screenshot Checklist (capturas.md)

**Complete list of screenshots required for ASR-S4-2 and ASR-S4-3 experiments.**

Each screenshot should be saved with the specified filename in your results folder.

---

## ASR-S4-2 (Latency) Screenshots

### CAP-L1: DynamoDB Table Created

**What to capture:**
- AWS Console showing DynamoDB table details
- Table name: `tracking`
- Primary key: `id` (String)
- Billing mode: `PAY_PER_REQUEST`
- Table status: `ACTIVE`

**Navigation:**
```
AWS Console → DynamoDB → Tables → Click 'tracking'
```

**Filename to save:** `CAP-L1_DynamoDB_table_created.png`

**How to take screenshot:**
```bash
# In browser, navigate to:
# https://console.aws.amazon.com/dynamodb/
# Click Tables → tracking
# Screenshot the main panel showing table details
```

---

### CAP-L2: ElastiCache Redis Cluster Deployed

**What to capture:**
- AWS Console showing ElastiCache cluster details
- Cluster identifier: `provesi-tracking-redis`
- Status: `available`
- Node type: `cache.t3.micro`
- **Endpoint**: Primary endpoint with address and port

**Navigation:**
```
AWS Console → ElastiCache → Clusters → Click 'provesi-tracking-redis'
```

**Filename to save:** `CAP-L2_ElastiCache_Redis_endpoint.png`

**Important:** This screenshot **MUST show the endpoint** (e.g., `provesi-tracking-redis.xxxxx.ng.0001.use1.cache.amazonaws.com:6379`) as proof of successful deployment.

**How to take screenshot:**
```bash
# In browser:
# https://console.aws.amazon.com/elasticache/
# Click Clusters → Select provesi-tracking-redis
# Scroll to see Primary Endpoint
# Screenshot showing endpoint
```

---

### CAP-L3: Tracking Service EC2 Instance Running

**What to capture:**
- AWS Console EC2 Instances
- Instance name: `tracking-service`
- Instance status: `running`
- **Public IPv4 address**: Visible for SSH access

**Navigation:**
```
AWS Console → EC2 → Instances → Select 'tracking-service'
```

**Filename to save:** `CAP-L3_EC2_tracking_service_running.png`

**Important:** This screenshot should show the public IP address.

**How to take screenshot:**
```bash
# In browser:
# https://console.aws.amazon.com/ec2/
# Instances → Click tracking-service instance
# Screenshot showing Instance ID, Public IPv4, Status
```

---

### CAP-L4: Tracking Service Health Check

**What to capture:**
- Terminal output showing successful health check
- Endpoint: `http://localhost:8080/health`
- Response: `{"status":"ok","service":"tracking-service",...}`

**Filename to save:** `CAP-L4_tracking_service_health_check.png`

**How to take screenshot:**
```bash
# From EC2 instance terminal:
# curl http://localhost:8080/health

# Screenshot the successful response (can be in:
# - SSH terminal window
# - VS Code terminal
# - Putty terminal
# Whatever tool you're using to connect to EC2
```

**Expected output to show:**
```json
{
  "status": "ok",
  "service": "tracking-service",
  "timestamp": "2024-01-15T10:30:45.123Z"
}
```

---

### CAP-L5: Load Test Running

**What to capture:**
- Locust terminal showing active load test
- Number of users ramping up or running
- Request count increasing
- Response times displayed

**Filename to save:** `CAP-L5_locust_load_test_running.png`

**How to take screenshot:**
```bash
# While running: bash start_locust.sh ...
# Screenshot the terminal output showing:
# - User spawn progress (e.g., "50 locust instances, 50 spawned, 100 total")
# - Request statistics
# - Response times updating
```

**Example terminal output to capture:**
```
[00:00:05] 50 locust instances, 50 spawned, 100 total
...
Type      Name           # requests  # failures  Median  Average  Min   Max   95%ile
GET       /track/[id]    500         0           10      15       2     150   25
POST      /track         200         0           45      50       30    200   75
GET       /health        150         0           5       6        1     50    8
```

---

### CAP-L6: Load Test Results (CSV)

**What to capture:**
- CSV spreadsheet showing load test metrics
- Columns: Type, Name, # requests, # failures, Median, Average, Min, Max, 95%ile, 99%ile
- Key metrics highlighted:
  - **95%ile latency** (should be <100ms)
  - **99%ile latency** (should be <200ms)
  - **Request count** (should be >1000)

**Filename to save:** `CAP-L6_load_test_results_csv.png`

**How to open and screenshot:**
```bash
# Copy CSV from Locust EC2
scp -i ~/.ssh/key.pem ec2-user@locust-ip:/opt/locust-testing/results/load_test_stats.csv .

# Open in Excel/LibreOffice Calc
open load_test_stats.csv  # macOS
# or
libreoffice load_test_stats.csv  # Linux

# Screenshot showing:
# - All columns visible
# - p95 and p99 values highlighted/visible
# - Multiple rows of data (GET, POST, health)
```

**Example CSV data to show:**
```
Type,Name,# requests,# failures,Median response time,Average response time,Min response time,Max response time,95%ile response time,99%ile response time
GET,/track/[id],3500,0,10,15,2,150,25,45
POST,/track,1500,0,45,52,30,200,75,120
GET,/health,1000,0,5,6,1,50,8,12
```

---

### CAP-L7: DynamoDB & Redis Metrics (CloudWatch)

**What to capture:**
- CloudWatch dashboard or metrics showing:
  - DynamoDB read/write metrics
  - ElastiCache CPU utilization
  - Network traffic (Redis bytes in/out)
  - No errors or throttling

**Filename to save:** `CAP-L7_CloudWatch_metrics_dashboard.png`

**Navigation:**
```
AWS Console → CloudWatch → Dashboards
```

**How to create and screenshot:**

```bash
# Option 1: Create custom dashboard
# Console → CloudWatch → Dashboards → Create dashboard
# Add widgets for:
#   - DynamoDB: Consumed Read/Write Capacity Units
#   - ElastiCache: CPU Utilization, Network Bytes In
#   - Set time range to test period

# Option 2: View individual service metrics
# Console → DynamoDB → Tables → tracking → Metrics
# Screenshot showing metrics during test period

# Option 3: View ElastiCache metrics
# Console → ElastiCache → Clusters → provesi-tracking-redis → Metrics
```

---

## ASR-S4-3 (Security) Screenshots

### CAP-S1: Cognito User Pool Created

**What to capture:**
- AWS Console showing Cognito User Pool details
- Pool name: `provesi-tracking-pool`
- **User Pool ID**: Visible
- **ARN**: Visible
- Status: Created and accessible

**Filename to save:** `CAP-S1_Cognito_user_pool_created.png`

**Navigation:**
```
AWS Console → Cognito → User pools → Click 'provesi-tracking-pool'
```

**How to take screenshot:**
```bash
# In browser:
# https://console.aws.amazon.com/cognito/
# User pools → Select provesi-tracking-pool
# Screenshot showing Pool ID and ARN in overview
```

---

### CAP-S2: API Gateway REST API Created

**What to capture:**
- AWS Console showing API Gateway
- API name: `provesi-tracking-api`
- **Invoke URL**: The full endpoint URL
- Protocol: HTTPS
- Stage: `prod`

**Filename to save:** `CAP-S2_API_Gateway_created.png`

**Navigation:**
```
AWS Console → API Gateway → APIs → Click 'provesi-tracking-api'
```

**How to take screenshot:**
```bash
# In browser:
# https://console.aws.amazon.com/apigateway/
# APIs → Select provesi-tracking-api
# Navigate to Stages → prod
# Screenshot showing Invoke URL
```

**Important:** This screenshot should clearly show the **Invoke URL** endpoint.

---

### CAP-S3: Cognito Authorizer Attached to API Method

**What to capture:**
- AWS Console showing API Gateway method configuration
- Method: GET or POST (under {proxy+} resource)
- Authorization: `CognitoAuth`
- Authorizer: `provesi-tracking-pool` (Cognito)

**Filename to save:** `CAP-S3_API_Gateway_Cognito_authorizer.png`

**Navigation:**
```
AWS Console → API Gateway → APIs → provesi-tracking-api → Resources → ANY method
```

**How to take screenshot:**
```bash
# In browser:
# API Gateway → provesi-tracking-api → Resources
# Click ANY method under {proxy+} resource
# Click "Method Request"
# Screenshot showing Authorization set to CognitoAuth
```

---

### CAP-S4: WAF Web ACL Associated with API

**What to capture:**
- AWS Console showing WAF attachment to API Gateway
- Web ACL name: `provesi-tracking-waf`
- Status: Associated
- Rules active (rate limiting, AWS managed rules)

**Filename to save:** `CAP-S4_WAF_attached_to_API.png`

**Navigation:**
```
AWS Console → API Gateway → API Settings → WAF section
```

**How to take screenshot:**
```bash
# In browser:
# API Gateway → Select provesi-tracking-api
# Go to Settings (left sidebar)
# Scroll to "WAF and Shield Advanced" section
# Screenshot showing Web ACL associated
```

---

### CAP-S5a: HTTP 401 - Unauthenticated Request

**What to capture:**
- Terminal/Postman output showing HTTP 401 response
- **Status**: 401 Unauthorized
- **Message**: "Unauthorized"
- Request URL visible

**Filename to save:** `CAP-S5a_401_unauthorized_no_token.png`

**How to get output:**
```bash
curl -v https://<API_ID>.execute-api.us-east-1.amazonaws.com/prod/track/T1
# Screenshot showing:
# - Request header
# - HTTP/1.1 401 Unauthorized
# - Response body with error message
```

---

### CAP-S5b: HTTP 401 - Invalid Token

**What to capture:**
- Terminal/Postman output showing HTTP 401 response
- Request with **invalid Bearer token**
- **Status**: 401 Unauthorized
- Demonstrates token validation working

**Filename to save:** `CAP-S5b_401_unauthorized_invalid_token.png`

**How to get output:**
```bash
curl -v \
  -H "Authorization: Bearer invalid.token.here" \
  https://<API_ID>.execute-api.us-east-1.amazonaws.com/prod/track/T1
# Screenshot showing HTTP 401 response
```

---

### CAP-S5c: HTTP 200 - Valid Authenticated Request

**What to capture:**
- Terminal/Postman output showing HTTP 200 response
- Request with **valid JWT token**
- **Status**: 200 OK
- Response body showing successful data retrieval

**Filename to save:** `CAP-S5c_200_ok_authenticated.png`

**How to get output:**
```bash
# First get valid token:
TOKEN=$(aws cognito-idp admin-initiate-auth \
  --user-pool-id <USER_POOL_ID> \
  --client-id <APP_CLIENT_ID> \
  --auth-flow ADMIN_NO_SRP_AUTH \
  --auth-parameters USERNAME=testuser@provesi.local,PASSWORD=TestPassword123! \
  --region us-east-1 \
  --query 'AuthenticationResult.IdToken' \
  --output text)

# Then make request:
curl -v \
  -H "Authorization: $TOKEN" \
  https://<API_ID>.execute-api.us-east-1.amazonaws.com/prod/track/T1

# Screenshot showing HTTP 200 and response data
```

---

### CAP-S6a: HTTP 429 - Rate Limit Exceeded

**What to capture:**
- Terminal/Postman output showing HTTP 429 response
- **Status**: 429 Too Many Requests
- Demonstrates WAF rate limiting working
- After ~2000+ requests in 5-minute window

**Filename to save:** `CAP-S6a_429_rate_limit_exceeded.png`

**How to get output:**
```bash
# Run load test that exceeds rate limit:
for i in {1..2100}; do
  curl -s -w "Request %{seq_num}: %{http_code}\n" \
    -H "Authorization: $TOKEN" \
    https://<API_ID>.execute-api.us-east-1.amazonaws.com/prod/track/T1
done

# Screenshot showing requests eventually returning 429
```

---

### CAP-S6b: HTTP 403 - WAF Blocks SQL Injection

**What to capture:**
- Terminal/Postman output showing HTTP 403 response
- **Status**: 403 Forbidden
- Request with **SQL injection payload** (e.g., `' OR '1'='1`)
- Demonstrates WAF rule blocking attack

**Filename to save:** `CAP-S6b_403_waf_blocks_sql_injection.png`

**How to get output:**
```bash
curl -v \
  -H "Authorization: $TOKEN" \
  "https://<API_ID>.execute-api.us-east-1.amazonaws.com/prod/track/T1' OR '1'='1"

# Screenshot showing HTTP 403 Forbidden from WAF
```

---

### CAP-S6c: HTTP 403 - WAF Blocks XSS Attack

**What to capture:**
- Terminal/Postman output showing HTTP 403 response
- **Status**: 403 Forbidden
- Request with **XSS payload** (e.g., `<script>` tag)
- Demonstrates WAF blocking XSS attack

**Filename to save:** `CAP-S6c_403_waf_blocks_xss.png`

**How to get output:**
```bash
curl -v \
  -X POST \
  -H "Authorization: $TOKEN" \
  -H "Content-Type: application/json" \
  -d '{"payload":"<script>alert(1)</script>"}' \
  "https://<API_ID>.execute-api.us-east-1.amazonaws.com/prod/track"

# Screenshot showing HTTP 403 Forbidden from WAF
```

---

## Screenshot Naming Convention

All screenshots should follow this naming pattern:

```
CAP-<EXPERIMENT>-<NUMBER>_<BRIEF_DESCRIPTION>.png
```

**Examples:**
- `CAP-L1_DynamoDB_table_created.png`
- `CAP-L2_ElastiCache_Redis_endpoint.png`
- `CAP-S1_Cognito_user_pool_created.png`
- `CAP-S5c_200_ok_authenticated.png`

---

## Screenshot Organization

Create a folder structure:
```
results/
├── ASR-S4-2_Latency/
│   ├── CAP-L1_*.png
│   ├── CAP-L2_*.png
│   ├── CAP-L3_*.png
│   ├── CAP-L4_*.png
│   ├── CAP-L5_*.png
│   ├── CAP-L6_*.png
│   └── CAP-L7_*.png
└── ASR-S4-3_Security/
    ├── CAP-S1_*.png
    ├── CAP-S2_*.png
    ├── CAP-S3_*.png
    ├── CAP-S4_*.png
    ├── CAP-S5a_*.png
    ├── CAP-S5b_*.png
    ├── CAP-S5c_*.png
    ├── CAP-S6a_*.png
    ├── CAP-S6b_*.png
    └── CAP-S6c_*.png
```

---

## Screenshot Checklist

### ASR-S4-2 (Latency) - 7 Screenshots

- [ ] CAP-L1: DynamoDB table created
- [ ] CAP-L2: ElastiCache Redis endpoint visible
- [ ] CAP-L3: EC2 tracking service running with public IP
- [ ] CAP-L4: Health check curl response successful
- [ ] CAP-L5: Locust load test running with user ramp-up
- [ ] CAP-L6: Load test CSV results with p95/p99 metrics
- [ ] CAP-L7: CloudWatch metrics showing DynamoDB & Redis performance

### ASR-S4-3 (Security) - 10 Screenshots

- [ ] CAP-S1: Cognito user pool with ID visible
- [ ] CAP-S2: API Gateway invoke URL visible
- [ ] CAP-S3: Cognito authorizer attached to API method
- [ ] CAP-S4: WAF Web ACL associated with API
- [ ] CAP-S5a: HTTP 401 unauthenticated request
- [ ] CAP-S5b: HTTP 401 invalid token request
- [ ] CAP-S5c: HTTP 200 authenticated valid request
- [ ] CAP-S6a: HTTP 429 rate limit exceeded
- [ ] CAP-S6b: HTTP 403 SQL injection blocked
- [ ] CAP-S6c: HTTP 403 XSS attack blocked

**Total: 17 screenshots required**

---

## Screenshot Tips

1. **Clear terminal output**: Remove sensitive data (tokens, IPs if required by policy)
2. **Highlight key information**: Use arrows or circles to emphasize important values
3. **Include timestamps**: Some screenshots show server time, helps verify test sequence
4. **Use high resolution**: At least 1920x1080 for readability
5. **Consistent format**: Use same tool (browser console, terminal) for similar screenshots
6. **Multiple attempts**: Take several shots to get clean captures without overlapping windows

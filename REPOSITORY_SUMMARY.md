# provesi-sprint4 Repository - Complete Structure

Generated: January 15, 2024

## ✓ Repository Created Successfully

Complete AWS infrastructure and application setup for ASR-S4 experiments (Latency & Security).

---

## Directory Structure

```
provesi-sprint4/
├── tracking-service/
│   ├── server.js                    ✓ Express app with cache-aside pattern
│   ├── package.json                 ✓ Dependencies (aws-sdk, ioredis, express)
│   ├── Dockerfile                   ✓ Multi-stage Docker build
│   └── README.md                    ✓ Complete deployment guide
│
├── infra/
│   ├── aws-cli-scripts/
│   │   ├── create_dynamodb.sh       ✓ DynamoDB table creation (idempotent)
│   │   ├── create_cognito.sh        ✓ Cognito user pool + app client
│   │   ├── create_elasticache_instructions.txt  ✓ ElastiCache setup guide
│   │   └── create_waf.sh            ✓ WAF Web ACL creation
│   │
│   └── cloudformation/
│       ├── dynamodb-template.yaml   ✓ IaC for DynamoDB
│       └── cognito-template.yaml    ✓ IaC for Cognito
│
├── locust/
│   ├── locustfile.py                ✓ Load test scenario (70% GET, 30% POST)
│   ├── start_locust.sh              ✓ Headless test launcher
│   ├── README.md                    ✓ Load testing guide
│   └── results/                     (CSV files generated during tests)
│
├── scripts/
│   ├── setup_tracking_ec2.sh        ✓ Deploy tracking service to EC2
│   └── setup_locust_ec2.sh          ✓ Deploy load generator to EC2
│
└── docs/
    ├── README_repo.md               ✓ Repository overview & deployment paths
    ├── runbook_latency.md           ✓ ASR-S4-2 step-by-step guide (60-90 min)
    ├── runbook_security.md          ✓ ASR-S4-3 step-by-step guide (45-60 min)
    ├── capturas.md                  ✓ Screenshot checklist (CAP-L1..CAP-S6)
    └── openapi/
        └── adapter-openapi.yaml     ✓ API specification for adapters
```

**Total Files**: 19 files created
**Documentation**: 6 complete guides
**Scripts**: 4 automation scripts (all idempotent)
**Infrastructure**: 2 CloudFormation templates + 4 CLI scripts

---

## Key Components

### 1. Tracking Service (Node.js)
- **Cache-aside pattern**: Redis (60s TTL) → DynamoDB
- **Endpoints**: GET/POST /track, GET /health, GET /stats
- **Metrics**: Response time tracking for each operation
- **Deployment**: Local, EC2 with PM2, Docker container

### 2. Infrastructure Scripts
- **DynamoDB**: On-demand table with TTL enabled
- **ElastiCache**: Redis cluster with detailed setup instructions
- **Cognito**: User pool + app client for authentication
- **WAF**: Rate limiting (2000 req/5min) + AWS managed rules

### 3. Load Testing (Locust)
- **Realistic pattern**: 70% reads, 30% writes
- **Metrics**: p95/p99 latency, request counts, success rates
- **CSV export**: Detailed results for analysis
- **Modes**: Interactive web UI + headless automation

### 4. EC2 Setup Scripts
- **Idempotent**: Safe to run multiple times
- **Automated**: Node.js, npm, PM2, PM2+ systemd
- **Configuration**: Environment variables for all services
- **Validation**: Health checks after setup

### 5. Comprehensive Documentation
- **Runbooks**: Copy/paste commands for every step
- **Console navigation**: Exact AWS Console paths
- **Screenshots**: Checklist for 17 required images
- **Troubleshooting**: Common issues and solutions

---

## Quick Start Commands

### ASR-S4-2 (Latency)

```bash
# 1. Create infrastructure
bash infra/aws-cli-scripts/create_dynamodb.sh
bash infra/aws-cli-scripts/create_cognito.sh

# 2. Launch EC2 instances
# (See docs/runbook_latency.md for detailed AWS Console steps)

# 3. Deploy tracking service
export REDIS_ENDPOINT=your-redis-endpoint.cache.amazonaws.com
export REPO_URL=https://github.com/YOUR-ORG/provesi-sprint4.git
bash scripts/setup_tracking_ec2.sh

# 4. Deploy load generator
bash scripts/setup_locust_ec2.sh

# 5. Run load test
cd locust
bash start_locust.sh http://tracking-service-ip:8080 100 10 5m

# 6. Analyze results
cat results/load_test_stats.csv
```

**Expected Results**:
- Cache hit latency: <10ms (p95)
- Database latency: 50-150ms (p95)
- Throughput: >1000 req/s

### ASR-S4-3 (Security)

```bash
# 1. Create Cognito
bash infra/aws-cli-scripts/create_cognito.sh

# 2. Create API Gateway with Cognito authorizer
# (Manual: See docs/runbook_security.md Step 2)

# 3. Create WAF
bash infra/aws-cli-scripts/create_waf.sh

# 4. Test authentication scenarios
curl -v https://<API>/prod/track/T1              # 401 Unauthorized
curl -H "Authorization: Bearer $TOKEN" \
  https://<API>/prod/track/T1                    # 200 OK

# 5. Test rate limiting
for i in {1..2100}; do curl https://<API>/prod/track/T1; done

# 6. Test attack prevention
curl "https://<API>/prod/track/T1' OR '1'='1"    # 403 Forbidden
```

**Expected Results**:
- Unauthenticated requests: 401 Unauthorized
- Valid token requests: 200 OK
- Rate limited requests: 429 Too Many Requests
- Attack patterns: 403 Forbidden (WAF)

---

## Files Overview

### tracking-service/

| File | Purpose | Size | Lines |
|------|---------|------|-------|
| server.js | Main Express app | ~14 KB | 350+ |
| package.json | Dependencies | ~0.5 KB | 25 |
| Dockerfile | Docker build | ~1 KB | 40 |
| README.md | Deployment guide | ~15 KB | 400+ |

**Dependencies**:
- `express`: Web framework
- `aws-sdk`: AWS SDK v2 (DynamoDB DocumentClient)
- `ioredis`: Redis client
- `uuid`: ID generation
- `dotenv`: Environment configuration

### infra/

| Script/Template | Purpose | Type |
|-----------------|---------|------|
| create_dynamodb.sh | DynamoDB table | Bash (CLI) |
| create_cognito.sh | Cognito setup | Bash (CLI) |
| create_elasticache_instructions.txt | Redis cluster | Documentation |
| create_waf.sh | WAF Web ACL | Bash (CLI) |
| dynamodb-template.yaml | DynamoDB IaC | CloudFormation |
| cognito-template.yaml | Cognito IaC | CloudFormation |

### locust/

| File | Purpose | Type |
|------|---------|------|
| locustfile.py | Load test scenario | Python |
| start_locust.sh | Test launcher | Bash |
| README.md | Testing guide | Markdown |

**Load Test Characteristics**:
- 1000 tracking IDs (T1-T1000)
- 70% GET requests (cache testing)
- 30% POST requests (write testing)
- Random sensor data (temp, humidity, pressure)
- Configurable users, spawn rate, duration

### scripts/

| Script | Purpose | Target |
|--------|---------|--------|
| setup_tracking_ec2.sh | Service deployment | EC2 (Amazon Linux 2) |
| setup_locust_ec2.sh | Load generator | EC2 (Amazon Linux 2) |

**Features**:
- Idempotent (safe to run multiple times)
- Error handling (`set -e`)
- Auto-restart with PM2/systemd
- Health checks
- Colored output for clarity

### docs/

| Document | Purpose | Length |
|----------|---------|--------|
| README_repo.md | Repository overview | ~500 lines |
| runbook_latency.md | ASR-S4-2 guide | ~600 lines |
| runbook_security.md | ASR-S4-3 guide | ~400 lines |
| capturas.md | Screenshot checklist | ~300 lines |
| openapi/adapter-openapi.yaml | API spec | ~350 lines |

---

## Environment Variables Used

### Core Service
```
NODE_ENV=production
AWS_REGION=us-east-1
PORT=8080
TRACKING_TABLE=tracking
```

### Cache & Storage
```
REDIS_ENDPOINT=<redis-cluster-endpoint>
REDIS_PORT=6379
AWS_ACCESS_KEY_ID=<optional, use IAM role>
AWS_SECRET_ACCESS_KEY=<optional, use IAM role>
```

### EC2 Setup Scripts
```
REPO_URL=https://github.com/YOUR-ORG/provesi-sprint4.git
REPO_BRANCH=main
TRACKING_SERVICE_URL=http://tracking-ip:8080
```

---

## AWS Services Used

| Service | Purpose | Estimated Cost |
|---------|---------|-----------------|
| **DynamoDB** | Data storage (on-demand) | ~$0-5/month |
| **ElastiCache** | Redis cache | ~$10-20/month |
| **EC2** | Compute (2 instances, t3.medium) | ~$60-80/month |
| **API Gateway** | REST API (optional) | ~$1-3/month |
| **Cognito** | Authentication | ~$0.005-0.01/user |
| **WAF** | Attack protection | ~$5-10/month |

**Total for 1-month testing**: ~$75-125

---

## Security Notes

✓ **No Secrets in Repository**: All credentials use environment variables or IAM roles
✓ **EC2 Scripts**: Use `set -e` for fail-fast execution
✓ **HTTPS**: API Gateway enforces TLS (ASR-S4-3)
✓ **Authentication**: Cognito JWT tokens required for authorized endpoints
✓ **Rate Limiting**: WAF configured with 2000 req/5min threshold
✓ **Attack Prevention**: AWS managed WAF rules for SQL injection, XSS

---

## Testing Checklist

### ASR-S4-2 (Latency)
- [ ] DynamoDB table created and active
- [ ] ElastiCache Redis endpoint accessible
- [ ] Tracking service healthy (curl /health = 200)
- [ ] Locust load test runs without errors
- [ ] CSV results saved with latency metrics
- [ ] p95/p99 values meet targets
- [ ] Screenshots CAP-L1 through CAP-L7 captured

### ASR-S4-3 (Security)
- [ ] Cognito user pool created
- [ ] API Gateway deployed with authorizer
- [ ] WAF Web ACL attached to API
- [ ] Test users created and working
- [ ] 401 response for unauthenticated requests
- [ ] 200 response for authenticated requests
- [ ] 429 response for rate-limited requests
- [ ] 403 response for attack attempts
- [ ] Screenshots CAP-S1 through CAP-S6 captured

---

## Next Steps

1. **Review Documentation**
   - Start with `docs/README_repo.md` for overview
   - Choose deployment path (local, manual, IaC, or Docker)

2. **Deploy ASR-S4-2 (Latency)**
   - Follow `docs/runbook_latency.md` step-by-step
   - Expected time: 60-90 minutes

3. **Deploy ASR-S4-3 (Security)**
   - Follow `docs/runbook_security.md` step-by-step
   - Expected time: 45-60 minutes

4. **Capture Screenshots**
   - Use `docs/capturas.md` checklist
   - Save with CAP-* naming convention

5. **Analyze Results**
   - Review load test CSV files
   - Document latency improvements (cache vs DB)
   - Verify security controls working

---

## Support

**Issue**: Command not found
→ Verify bash scripts are executable: `chmod +x scripts/*.sh`

**Issue**: AWS CLI errors
→ Configure credentials: `aws configure` (or use IAM roles on EC2)

**Issue**: Redis endpoint not connecting
→ Verify security group allows port 6379 from tracking service EC2

**Issue**: High latency in results
→ Check CloudWatch metrics for throttling or check network connectivity

---

## Repository Information

- **Name**: provesi-sprint4
- **Type**: AWS Infrastructure + Application
- **Language**: Node.js (server), Python (tests), Bash (automation)
- **License**: MIT
- **Status**: ✓ Ready for deployment

---

**Repository successfully created! Ready for ASR-S4-2 and ASR-S4-3 experiments.**

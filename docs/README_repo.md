# Repository Overview: provesi-sprint4

**Complete AWS infrastructure and application setup for ASR-S4 experiments (Latency & Security).**

## Quick Start

This repository contains everything needed to deploy and test two AWS experiments:

1. **ASR-S4-2 (Latency)**: Measure and optimize cache-aside pattern performance with DynamoDB + Redis
2. **ASR-S4-3 (Security)**: Test API security with Cognito authentication and WAF protection

### For the Impatient

```bash
# 1. Deploy infrastructure (see docs/runbook_latency.md for step-by-step)
bash infra/aws-cli-scripts/create_dynamodb.sh
bash infra/aws-cli-scripts/create_cognito.sh
# ... (see runbooks for ElastiCache, WAF, API Gateway setup)

# 2. Deploy tracking service to EC2
REDIS_ENDPOINT=your-redis-endpoint.cache.amazonaws.com \
REPO_URL=https://github.com/YOUR-ORG/provesi-sprint4.git \
bash scripts/setup_tracking_ec2.sh

# 3. Run load tests
cd locust
bash start_locust.sh http://tracking-service-ip:8080 100 10 5m

# 4. Analyze results
cat results/load_test_stats.csv
```

## Repository Structure

```
provesi-sprint4/
├── tracking-service/          # Node.js service (cache-aside pattern)
│   ├── server.js              # Express app with DynamoDB + Redis
│   ├── package.json           # Dependencies
│   ├── Dockerfile             # Container image
│   └── README.md              # Local/EC2 deployment guide
│
├── infra/                     # Infrastructure as Code
│   ├── aws-cli-scripts/       # AWS CLI commands for manual/scripted setup
│   │   ├── create_dynamodb.sh
│   │   ├── create_cognito.sh
│   │   ├── create_elasticache_instructions.txt
│   │   └── create_waf.sh
│   │
│   └── cloudformation/        # CloudFormation templates (alternative IaC)
│       ├── dynamodb-template.yaml
│       └── cognito-template.yaml
│
├── locust/                    # Load testing (ASR-S4-2)
│   ├── locustfile.py          # Load test scenario
│   ├── start_locust.sh        # Headless test launcher
│   ├── README.md              # Load testing guide
│   └── results/               # Generated CSV metrics
│
├── scripts/                   # EC2 automation scripts
│   ├── setup_tracking_ec2.sh  # Deploy tracking service to EC2
│   └── setup_locust_ec2.sh    # Deploy load generator to EC2
│
└── docs/                      # Complete experiment documentation
    ├── README_repo.md         # This file
    ├── capturas.md            # Screenshot checklist (CAP-L1..CAP-S6)
    ├── runbook_latency.md     # Step-by-step ASR-S4-2 deployment
    ├── runbook_security.md    # Step-by-step ASR-S4-3 deployment
    └── openapi/
        └── adapter-openapi.yaml  # API specification example
```

## Experiments Overview

### ASR-S4-2: Latency Optimization with Cache-Aside Pattern

**Objective**: Measure and compare latency with and without Redis caching.

**Key Metrics**:
- **p95 latency** (95th percentile response time)
- **p99 latency** (99th percentile response time)
- **Cache hit rate** (requests served from Redis)
- **Throughput** (requests per second)

**Components**:
- DynamoDB table (`tracking`): Primary data store
- ElastiCache Redis: Cache layer with 60s TTL
- Locust: Load testing with 100-500 concurrent users
- EC2 instances: Service + load generator

**Expected Results**:
- Cache hits: <10ms response time (5-10x faster than DB)
- Cache misses: 50-150ms (DynamoDB query + Redis set)
- Sustained throughput: >1000 req/s (with proper instance sizing)

**Screenshots to Capture**: CAP-L1 through CAP-L7

### ASR-S4-3: Security with Cognito + WAF

**Objective**: Validate authentication and attack prevention mechanisms.

**Key Tests**:
- **Unauthenticated Request**: GET without token → HTTP 401
- **Valid Token**: GET with valid JWT → HTTP 200
- **Expired Token**: GET with expired JWT → HTTP 401
- **Invalid Token**: GET with malformed JWT → HTTP 401
- **Rate Limiting**: Send 2000+ requests in 5 min → HTTP 429
- **SQL Injection**: Simulate attack → Blocked by WAF

**Components**:
- Cognito User Pool: Identity management
- API Gateway: Request filtering + authorizer
- WAF Web ACL: Rate limiting + rule sets
- Test scripts: Simulate authenticated and attack scenarios

**Screenshots to Capture**: CAP-S1 through CAP-S6

## Environment Variables

### Tracking Service (.env)

```bash
# Core configuration
NODE_ENV=production
PORT=8080                                        # HTTP server port
AWS_REGION=us-east-1                            # AWS region

# DynamoDB
TRACKING_TABLE=tracking                         # Table name
AWS_ACCESS_KEY_ID=<your-key>                    # (or use IAM role)
AWS_SECRET_ACCESS_KEY=<your-secret>             # (or use IAM role)

# Redis
REDIS_ENDPOINT=redis-xxxxx.cache.amazonaws.com  # Cluster endpoint
REDIS_PORT=6379                                 # Redis port
```

### EC2 Setup Scripts

```bash
# Tracking service EC2
export AWS_REGION=us-east-1
export TRACKING_TABLE=tracking
export REDIS_ENDPOINT=redis-xxxxx.cache.amazonaws.com
export REDIS_PORT=6379
export PORT=8080
export REPO_URL=https://github.com/YOUR-ORG/provesi-sprint4.git
bash scripts/setup_tracking_ec2.sh

# Locust EC2
export TRACKING_SERVICE_URL=http://tracking-ip:8080
export REPO_URL=https://github.com/YOUR-ORG/provesi-sprint4.git
bash scripts/setup_locust_ec2.sh
```

## Deployment Paths

### Path 1: Local Development (Quick Testing)

Best for development and testing before AWS deployment.

```bash
# Prerequisites
- Node.js 18+
- Redis running locally
- AWS credentials configured
- DynamoDB local or AWS DynamoDB table

# Run tracking service
cd tracking-service
npm install
npm start

# In another terminal, run Locust tests
cd locust
python3 -m venv venv
source venv/bin/activate
pip install locust
locust -f locustfile.py --host http://localhost:8080
```

### Path 2: AWS with Manual Setup (Console)

Best for learning AWS Console and understanding infrastructure.

**Time**: ~30 minutes to 1 hour

1. Create DynamoDB table (docs/runbook_latency.md § Step 1)
2. Create ElastiCache Redis (docs/runbook_latency.md § Step 2)
3. Create Cognito User Pool (docs/runbook_security.md § Step 1)
4. Launch EC2 instances (docs/runbook_latency.md § Step 3)
5. Deploy tracking service (manual git clone + npm install)
6. Deploy load generator EC2
7. Run tests and capture screenshots

### Path 3: AWS with Infrastructure as Code (Recommended)

Best for reproducible, automated deployments.

**Time**: ~15 minutes

```bash
# 1. Deploy infrastructure via CloudFormation
aws cloudformation create-stack \
  --stack-name provesi-tracking-stack \
  --template-body file://infra/cloudformation/dynamodb-template.yaml
  
aws cloudformation create-stack \
  --stack-name provesi-cognito-stack \
  --template-body file://infra/cloudformation/cognito-template.yaml

# 2. Deploy EC2 instances with automation scripts
# (See docs/runbook_latency.md for detailed instructions)

# 3. SSH to instances and run setup scripts
REDIS_ENDPOINT=<your-redis> REPO_URL=<repo> bash setup_tracking_ec2.sh
```

### Path 4: AWS with Docker (Enterprise)

Best for containerized deployments and scaling.

```bash
# Build image
cd tracking-service
docker build -t tracking-service:latest .

# Push to ECR
aws ecr get-login-password | docker login --username AWS --password-stdin <account-id>.dkr.ecr.us-east-1.amazonaws.com
docker tag tracking-service:latest <account-id>.dkr.ecr.us-east-1.amazonaws.com/tracking-service:latest
docker push <account-id>.dkr.ecr.us-east-1.amazonaws.com/tracking-service:latest

# Deploy to ECS or EKS
# (See infrastructure provider documentation)
```

## Key Files Reference

| File | Purpose | For Experiment |
|------|---------|-----------------|
| `tracking-service/server.js` | Core application logic | Both |
| `infra/aws-cli-scripts/create_dynamodb.sh` | DynamoDB table setup | S4-2 |
| `infra/aws-cli-scripts/create_elasticache_instructions.txt` | Redis cluster setup | S4-2 |
| `infra/aws-cli-scripts/create_cognito.sh` | User pool setup | S4-3 |
| `infra/aws-cli-scripts/create_waf.sh` | WAF rules setup | S4-3 |
| `locust/locustfile.py` | Load test scenario | S4-2 |
| `scripts/setup_tracking_ec2.sh` | Automate EC2 deployment | Both |
| `docs/runbook_latency.md` | ASR-S4-2 step-by-step guide | S4-2 |
| `docs/runbook_security.md` | ASR-S4-3 step-by-step guide | S4-3 |
| `docs/capturas.md` | Screenshot checklist | Both |

## Experiment Execution Checklist

### ASR-S4-2 (Latency)

- [ ] DynamoDB table created
- [ ] ElastiCache Redis deployed
- [ ] Tracking service running on EC2 (health check passes)
- [ ] Redis connectivity verified
- [ ] Locust load generator deployed
- [ ] Load test executed for 5 minutes
- [ ] CSV results exported and analyzed
- [ ] Screenshots captured (CAP-L1 through CAP-L7)
- [ ] p95/p99 metrics documented
- [ ] Comparison: cache vs no-cache performance

### ASR-S4-3 (Security)

- [ ] Cognito user pool created
- [ ] Test users created and verified
- [ ] API Gateway created with Cognito authorizer
- [ ] WAF Web ACL created and attached
- [ ] Test 401 (unauthenticated): Verified fails
- [ ] Test 200 (authenticated): Verified passes
- [ ] Test rate limiting: 2000+ requests blocked
- [ ] Test attack scenario: WAF blocks malicious request
- [ ] Screenshots captured (CAP-S1 through CAP-S6)
- [ ] Security test results documented

## Troubleshooting Guide

### Tracking Service Issues

**Problem**: "Cannot connect to Redis"
```bash
# Check endpoint
redis-cli -h <REDIS_ENDPOINT> -p 6379 ping

# Verify security group allows port 6379
# Verify subnet configuration
```

**Problem**: "DynamoDB access denied"
```bash
# Verify IAM role on EC2
aws sts get-caller-identity

# Check DynamoDB table exists
aws dynamodb describe-table --table-name tracking --region us-east-1
```

**Problem**: High latency (p95 > 500ms)
```bash
# Check Redis connection (may be dropping)
sudo pm2 logs tracking-service

# Check DynamoDB CloudWatch metrics for throttling
# Verify EC2 instance size adequate for load
```

### Load Testing Issues

**Problem**: "Connection refused" from Locust
```bash
# Verify tracking service is running
curl http://tracking-ip:8080/health

# Verify network connectivity
ping tracking-ip
telnet tracking-ip 8080
```

**Problem**: "All requests failed"
```bash
# Check tracking service logs
sudo pm2 logs tracking-service

# Verify DynamoDB table has data
aws dynamodb scan --table-name tracking --max-items 5

# Test manually
curl http://localhost:8080/track/T1
```

### AWS Infrastructure Issues

**Problem**: "Table already exists" when creating DynamoDB
```bash
# Script is idempotent, safe to rerun
# To recreate, delete first:
aws dynamodb delete-table --table-name tracking
# Wait for deletion, then rerun create script
```

**Problem**: "Web ACL not found" when attaching to API Gateway
```bash
# WAF is regional - ensure same region as API Gateway
# List WAFs in region:
aws wafv2 list-web-acls --region us-east-1 --scope REGIONAL
```

## Performance Tuning

### For Higher Throughput (ASR-S4-2)

1. **Increase EC2 instance size**
   ```bash
   # From t3.small to t3.medium or larger
   # Requires redeployment
   ```

2. **Scale to multiple instances**
   ```bash
   # Modify tracking-service to run multiple instances
   # Load balance with Network Load Balancer (NLB)
   ```

3. **Optimize Redis**
   ```bash
   # Upgrade to cache.t3.small or larger
   # Enable cluster mode for horizontal scaling
   ```

4. **Database optimization**
   ```bash
   # DynamoDB: Already on-demand (auto-scales)
   # Consider Global Secondary Index (GSI) if querying on other keys
   ```

### For Lower Latency (ASR-S4-2)

1. **Place resources in same AZ**
   - EC2, Redis, DynamoDB in same availability zone
   - Reduces network latency to <1ms

2. **Enable connection pooling**
   - Already configured in tracking-service
   - Monitor AWS SDKconfiguration

3. **Tune Redis timeout**
   - Current: 60 seconds TTL
   - For frequently accessed data: increase TTL
   - For less frequent: decrease to save memory

## Monitoring and Alerts

### CloudWatch Metrics to Monitor

**DynamoDB**:
- ConsumedWriteCapacityUnits
- ConsumedReadCapacityUnits
- UserErrors
- SystemErrors

**ElastiCache Redis**:
- CPUUtilization
- EngineCPUUtilization
- NetworkBytesIn/Out
- Evictions
- ReplicationLag

**EC2**:
- CPUUtilization
- NetworkIn/Out
- DiskReadBytes/WriteBytes

### Alert Thresholds (ASR-S4-2)

```
- p95 latency > 200ms: Check Redis/DynamoDB
- Request error rate > 1%: Check service logs
- EC2 CPU > 80%: Scale up instance
- Redis evictions > 0: Increase memory or reduce TTL
```

## Security Considerations

### For Production (ASR-S4-3)

1. **Credentials Management**
   - Never commit `.env` files
   - Use IAM roles instead of access keys
   - Rotate credentials regularly

2. **Network Security**
   - Place EC2 in private subnet (no public IP)
   - Use bastion host for SSH access
   - Restrict security group ingress

3. **API Security**
   - Enable CORS only for known origins
   - Implement rate limiting (already in WAF)
   - Use HTTPS (TLS 1.2+)
   - Implement request signing (AWS SigV4)

4. **Data Protection**
   - Enable DynamoDB encryption at rest
   - Enable Redis encryption in transit
   - Use AWS Secrets Manager for sensitive config

## Support and References

- **AWS Documentation**: https://docs.aws.amazon.com/
- **Locust Documentation**: https://locust.io/
- **Node.js aws-sdk**: https://docs.aws.amazon.com/sdk-for-javascript/v2/
- **Redis CLI**: https://redis.io/commands/

## License

MIT

---

**For detailed step-by-step instructions, see:**
- `docs/runbook_latency.md` - ASR-S4-2 experiment
- `docs/runbook_security.md` - ASR-S4-3 experiment
- `docs/capturas.md` - Screenshot checklist

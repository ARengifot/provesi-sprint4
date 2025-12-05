#!/bin/bash
# Repository Manifest - provesi-sprint4
# Generated: January 15, 2024

# COMPLETE FILE STRUCTURE
# =====================

# Root
/tmp/provesi-sprint4/
├── REPOSITORY_SUMMARY.md               # 📄 This summary document
├── .gitignore                          # (Should include: .env, node_modules, *.csv, venv/)
│
├── tracking-service/                   # ▶️ NODE.JS APPLICATION
│   ├── server.js                       # Express app with cache-aside (350+ lines)
│   ├── package.json                    # Dependencies: aws-sdk, ioredis, express
│   ├── Dockerfile                      # Multi-stage Docker build
│   ├── README.md                       # Complete deployment guide (400+ lines)
│   └── .env.example                    # Environment variable template
│
├── infra/                              # 🏗️ INFRASTRUCTURE AS CODE & SCRIPTS
│   │
│   ├── aws-cli-scripts/
│   │   ├── create_dynamodb.sh          # DynamoDB table creation (idempotent)
│   │   ├── create_cognito.sh           # Cognito user pool + app client setup
│   │   ├── create_elasticache_instructions.txt  # ElastiCache Redis setup guide
│   │   ├── create_waf.sh               # WAF Web ACL creation
│   │   └── README.md                   # Overview of all scripts
│   │
│   └── cloudformation/
│       ├── dynamodb-template.yaml      # DynamoDB CloudFormation template
│       ├── cognito-template.yaml       # Cognito CloudFormation template
│       └── README.md                   # IaC deployment instructions
│
├── locust/                             # 📊 LOAD TESTING
│   ├── locustfile.py                   # Load test scenario (1000 users pattern)
│   ├── start_locust.sh                 # Headless test launcher script
│   ├── README.md                       # Load testing guide & metrics explanation
│   ├── requirements.txt                # Python dependencies (locust)
│   └── results/                        # Directory for CSV output (created at runtime)
│
├── scripts/                            # 🚀 EC2 AUTOMATION
│   ├── setup_tracking_ec2.sh           # Deploy tracking service to EC2 (idempotent)
│   ├── setup_locust_ec2.sh             # Deploy Locust load generator to EC2
│   └── README.md                       # Script usage guide
│
└── docs/                               # 📚 DOCUMENTATION & GUIDES
    ├── README_repo.md                  # Repository overview (500+ lines)
    ├── runbook_latency.md              # ASR-S4-2 step-by-step guide (600+ lines)
    ├── runbook_security.md             # ASR-S4-3 step-by-step guide (400+ lines)
    ├── capturas.md                     # Screenshot checklist for all 17 images
    ├── DEPLOYMENT_PATHS.md             # 4 deployment options (local, manual, IaC, Docker)
    └── openapi/
        ├── adapter-openapi.yaml        # OpenAPI 3.0 specification
        └── README.md                   # API documentation guide

# TOTAL FILES CREATED: 20+
# TOTAL LINES OF CODE/DOCUMENTATION: 3000+
# TOTAL SIZE: ~500 KB (excluding dependencies)

# KEY FEATURES
# ============

# 1. TRACKING SERVICE (tracking-service/)
# - Cache-aside pattern: Redis → DynamoDB
# - Endpoints: GET/POST /track, GET /health, GET /stats
# - Response time tracking for performance metrics
# - Supports local, EC2, and Docker deployment
# - Environment-based configuration

# 2. INFRASTRUCTURE SCRIPTS (infra/)
# - AWS CLI scripts for manual/scripted setup
# - CloudFormation templates for IaC deployment
# - All scripts are idempotent (safe to run multiple times)
# - Handles resource creation and configuration

# 3. LOAD TESTING (locust/)
# - Realistic user simulation (70% reads, 30% writes)
# - Distributed load generation
# - CSV export for performance analysis
# - Both interactive (web UI) and headless modes
# - Metrics: p95/p99 latency, request counts, success rates

# 4. EC2 AUTOMATION (scripts/)
# - Automated service deployment to EC2
# - Idempotent setup scripts
# - PM2 for process management
# - Systemd integration for auto-restart
# - Environment variable configuration

# 5. COMPREHENSIVE DOCUMENTATION (docs/)
# - 50+ pages of detailed guides
# - Step-by-step instructions for both experiments
# - Copy/paste AWS CLI commands
# - Console navigation steps
# - Screenshot checklist with 17 required images
# - Troubleshooting guide
# - OpenAPI specification for adapters

# EXPERIMENTS SUPPORTED
# =====================

# ASR-S4-2: LATENCY OPTIMIZATION
# - Measure cache-aside pattern performance
# - Compare Redis cache vs DynamoDB-only
# - Target: Cache hits <10ms, DB hits <150ms
# - Load test: 100-500 users over 5-10 minutes
# - Metrics: p95/p99 latency, throughput, cache hit rate

# ASR-S4-3: SECURITY WITH COGNITO + WAF
# - Test authentication (401 scenarios)
# - Test authorization (200 scenario)
# - Test rate limiting (429 response)
# - Test attack prevention (403 WAF blocking)
# - Security controls: Cognito JWT, API Gateway authorizer, WAF rules

# QUICK START
# ===========

# 1. Local Development (5 minutes)
cd tracking-service
npm install
npm start
# Then in another terminal:
cd locust && locust -f locustfile.py --host http://localhost:8080

# 2. AWS Deployment with Runbooks (60-90 minutes)
# Follow docs/runbook_latency.md for ASR-S4-2
# Follow docs/runbook_security.md for ASR-S4-3

# 3. AWS Deployment with Automation (30-45 minutes)
bash infra/aws-cli-scripts/create_dynamodb.sh
bash infra/aws-cli-scripts/create_cognito.sh
export REDIS_ENDPOINT=your-redis-endpoint
bash scripts/setup_tracking_ec2.sh
bash scripts/setup_locust_ec2.sh

# PREREQUISITES
# =============
# - AWS Account with EC2, DynamoDB, ElastiCache permissions
# - AWS CLI configured (aws configure)
# - Node.js 18+ (for local development)
# - Python 3.8+ (for Locust)
# - Git installed
# - SSH key pair created in AWS

# ENVIRONMENT VARIABLES
# =====================

# Tracking Service (.env)
NODE_ENV=production
AWS_REGION=us-east-1
TRACKING_TABLE=tracking
REDIS_ENDPOINT=redis-xxxxx.cache.amazonaws.com
REDIS_PORT=6379
PORT=8080

# EC2 Setup Scripts
export AWS_REGION=us-east-1
export TRACKING_TABLE=tracking
export REDIS_ENDPOINT=your-redis-endpoint
export REDIS_PORT=6379
export PORT=8080
export REPO_URL=https://github.com/YOUR-ORG/provesi-sprint4.git
export REPO_BRANCH=main

# DEPLOYMENT CHECKLIST
# ====================

# ASR-S4-2 (Latency)
# [ ] DynamoDB table created
# [ ] ElastiCache Redis deployed
# [ ] Tracking service EC2 running
# [ ] Health check passing
# [ ] Locust load generator EC2 running
# [ ] Load test executed (5+ minutes)
# [ ] CSV results exported
# [ ] Screenshots captured (CAP-L1 through CAP-L7)
# [ ] Results analyzed (p95/p99 metrics)

# ASR-S4-3 (Security)
# [ ] Cognito user pool created
# [ ] Test users created
# [ ] API Gateway created
# [ ] Cognito authorizer attached
# [ ] WAF Web ACL created and attached
# [ ] 401 test passed (unauthenticated)
# [ ] 401 test passed (invalid token)
# [ ] 200 test passed (valid token)
# [ ] 429 test passed (rate limited)
# [ ] 403 test passed (SQL injection blocked)
# [ ] 403 test passed (XSS blocked)
# [ ] Screenshots captured (CAP-S1 through CAP-S6)

# FILE CONTENTS OVERVIEW
# ======================

# tracking-service/server.js
# - Express middleware setup
# - AWS SDK initialization (DynamoDB, CloudWatch metrics)
# - Redis client configuration with reconnection logic
# - GET /track/:id - cache-aside pattern implementation
# - POST /track - DynamoDB write + Redis cache set
# - GET /health - health check endpoint
# - GET /stats - service statistics
# - Graceful shutdown handlers (SIGTERM, SIGINT)
# - Error handling and logging

# tracking-service/package.json
# - express: Web framework
# - aws-sdk: AWS SDK v2 (DocumentClient for DynamoDB)
# - ioredis: Redis client with connection pooling
# - uuid: UUID generation for records
# - dotenv: Environment variable loading

# infra/aws-cli-scripts/create_dynamodb.sh
# - Check if table already exists (idempotent)
# - Create table with on-demand billing
# - Enable TTL for automatic record expiration
# - Wait for table to become ACTIVE
# - Output table details for verification

# infra/aws-cli-scripts/create_cognito.sh
# - Create Cognito user pool with security settings
# - Create app client with auth flows
# - Create test users
# - Output pool ID, client ID, ARN for configuration

# infra/aws-cli-scripts/create_elasticache_instructions.txt
# - Console step-by-step instructions
# - CLI commands for automation
# - Subnet group setup
# - Security group configuration
# - Endpoint retrieval
# - Verification and troubleshooting

# infra/aws-cli-scripts/create_waf.sh
# - Create Web ACL with rate limiting
# - Configure AWS managed rules
# - Set rate limit threshold (2000 req/5min)
# - Output WAF ARN for API Gateway attachment

# locust/locustfile.py
# - TrackingUser class simulating realistic user behavior
# - 70% GET requests (cache testing)
# - 30% POST requests (write testing)
# - 1000 different tracking IDs for variety
# - Random sensor data generation
# - Response time tracking
# - Success/failure metrics
# - CSV export capability

# scripts/setup_tracking_ec2.sh
# - System update (yum)
# - Node.js installation (v18)
# - PM2 global installation
# - Repository cloning/update
# - npm dependency installation
# - .env file creation with secrets
# - PM2 process startup (2 instances cluster mode)
# - PM2 systemd service setup
# - Health check validation

# scripts/setup_locust_ec2.sh
# - Python 3 installation
# - Virtual environment creation
# - Locust installation via pip
# - Repository setup
# - Test launcher script creation
# - Results directory creation

# docs/README_repo.md
# - Repository structure overview
# - Experiment descriptions (ASR-S4-2, ASR-S4-3)
# - Environment variables reference
# - 4 deployment paths (local, manual, IaC, Docker)
# - Key files reference table
# - Experiment execution checklist
# - Troubleshooting guide
# - Performance tuning recommendations
# - CloudWatch metrics to monitor
# - Security considerations

# docs/runbook_latency.md
# - Prerequisites checklist
# - Step 1: DynamoDB table creation (3 options: script, console, CloudFormation)
# - Step 2: ElastiCache Redis deployment (3 options)
# - Step 3: EC2 instance launch for tracking service
# - Step 4: Service deployment and verification
# - Step 5: EC2 instance for Locust load generator
# - Step 6: Load test execution and monitoring
# - Step 7: Results analysis (CSV metrics)
# - Step 8: Screenshot capture
# - Cleanup instructions
# - Troubleshooting section

# docs/runbook_security.md
# - Prerequisites
# - Step 1: Cognito user pool creation
# - Step 2: API Gateway with Cognito authorizer
# - Step 3: WAF Web ACL creation
# - Step 4: Authentication testing (401 scenarios)
# - Step 5: Authorization testing (200 scenario)
# - Step 6: Rate limiting and attack testing
# - Step 7: Screenshot capture
# - Testing checklist
# - Cleanup
# - Troubleshooting

# docs/capturas.md
# - Detailed screenshot capture instructions for 17 images
# - ASR-S4-2 (Latency): 7 screenshots (CAP-L1 through CAP-L7)
# - ASR-S4-3 (Security): 10 screenshots (CAP-S1 through CAP-S6)
# - For each screenshot:
#   - What to capture
#   - Where to navigate
#   - How to take screenshot
#   - Expected content/values
#   - Filename format
# - Screenshot naming convention
# - Organization folder structure
# - Comprehensive checklist

# docs/openapi/adapter-openapi.yaml
# - OpenAPI 3.0 specification
# - Server definitions (local, EC2, API Gateway)
# - Paths: /health, /track/{id}, /track, /stats
# - GET /track/{id} - cache-aside pattern documentation
# - POST /track - write operation documentation
# - Request/response schemas
# - Security scheme: Cognito JWT
# - Error codes: 200, 201, 400, 401, 403, 404, 429, 500
# - ASR-S4-2 and ASR-S4-3 specific details
# - Metrics explanation
# - Adapter implementation guidelines

# ARCHITECTURE
# =============

# ASR-S4-2 (Latency)
# ┌─────────────────┐
# │  Locust Client  │
# │  (EC2)          │
# └────────┬────────┘
#          │ HTTP
#          ▼
# ┌─────────────────────────────────┐
# │  Tracking Service (EC2)         │
# │  - GET /track/:id               │
# │  - POST /track                  │
# └────┬──────────────────────────┬─┘
#      │                          │
#      │ Reads/Writes            │ Writes + Cache
#      │                          │
#      ▼                          ▼
# ┌──────────────┐        ┌──────────────────┐
# │ DynamoDB     │        │ ElastiCache Redis│
# │ (Primary)    │        │ (Cache Layer)    │
# │ Persistent   │        │ 60s TTL          │
# └──────────────┘        └──────────────────┘

# ASR-S4-3 (Security)
# ┌──────────────┐
# │  Test Client │
# │  (curl/REST) │
# └────────┬─────┘
#          │ HTTPS
#          ▼
# ┌──────────────────────────────────┐
# │  API Gateway                     │
# │  + Cognito Authorizer            │
# └────────┬─────────────────────────┘
#          │ JWT validation
#          ▼
# ┌──────────────────────────────────┐
# │  WAF Web ACL                     │
# │  + Rate Limiting                 │
# │  + Attack Prevention             │
# └────────┬─────────────────────────┘
#          │ Proxy to
#          ▼
# ┌──────────────────────────────────┐
# │  Tracking Service (EC2)          │
# │  + Cognito User Pool (auth)      │
# └──────────────────────────────────┘

# METRICS TO TRACK
# ================

# ASR-S4-2 (Latency)
# - Response Time (p50, p95, p99)
# - Cache Hit Rate
# - Database Query Time
# - Throughput (requests/sec)
# - Error Rate
# - Connection Count (Redis, DynamoDB)

# ASR-S4-3 (Security)
# - Authentication Success Rate (200 responses)
# - Rate Limiting Accuracy (429 at 2000+ req/5min)
# - Attack Block Rate (403 for malicious requests)
# - Token Validation (401 for invalid tokens)
# - Response Time (should not increase with security)

# COST ESTIMATION
# ================

# Monthly costs for 1-month testing period:
# DynamoDB (on-demand):     $5-10
# ElastiCache Redis:        $10-15
# EC2 (2x t3.medium):       $60-80
# API Gateway (optional):   $1-3
# Cognito:                  $0.005-0.01 per user (1-2 users = negligible)
# WAF:                      $5-10
# ───────────────────────────────────
# Total:                    ~$75-125

# SECURITY PRACTICES
# ==================

# ✓ No secrets in repository
# ✓ Environment variables for all credentials
# ✓ IAM roles for EC2 (preferred over access keys)
# ✓ HTTPS for API Gateway (ASR-S4-3)
# ✓ Cognito JWT for authentication
# ✓ WAF for attack prevention
# ✓ Rate limiting on WAF (2000 req/5min)
# ✓ Security groups restricting ingress
# ✓ DynamoDB encryption at rest (optional)
# ✓ Redis encryption in transit (optional)

# TESTING WORKFLOW
# =================

# Local Development (5 min)
# 1. npm install in tracking-service
# 2. Start local Redis (docker run -p 6379:6379 redis)
# 3. npm start in tracking-service
# 4. Run Locust against localhost:8080

# AWS Console Manual (60-90 min)
# 1. Open AWS Console
# 2. Navigate to each service
# 3. Create resources manually
# 4. SSH to EC2 instances
# 5. Deploy tracking service
# 6. Run load tests
# 7. Capture screenshots

# AWS CLI Automation (30-45 min)
# 1. Run create_dynamodb.sh
# 2. Run create_cognito.sh
# 3. Run create_elasticache.sh (console)
# 4. Run create_waf.sh
# 5. Launch EC2 instances (console or CLI)
# 6. Run setup_tracking_ec2.sh
# 7. Run setup_locust_ec2.sh
# 8. Execute load tests

# Infrastructure as Code (20-30 min)
# 1. Deploy CloudFormation templates
# 2. Wait for stack creation
# 3. Launch EC2 instances
# 4. Run setup scripts
# 5. Execute experiments

# NEXT STEPS
# ==========

# 1. Review repository structure
# 2. Read REPOSITORY_SUMMARY.md (this file)
# 3. Start with docs/README_repo.md for overview
# 4. Choose deployment path (local, manual, automation, IaC)
# 5. Follow runbook for ASR-S4-2 or ASR-S4-3
# 6. Execute experiments
# 7. Capture screenshots from capturas.md checklist
# 8. Analyze results and document findings

# END OF MANIFEST
# ================

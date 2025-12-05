# ASR-S4-2 Latency Experiment - Complete Runbook

**Step-by-step guide to deploy and execute ASR-S4-2 (Latency) experiment on AWS.**

This runbook includes every command and console navigation needed to complete the experiment. Estimated time: **60-90 minutes**.

---

## Table of Contents

1. [Prerequisites](#prerequisites)
2. [Step 1: Create DynamoDB Table](#step-1-create-dynamodb-table)
3. [Step 2: Create ElastiCache Redis Cluster](#step-2-create-elasticache-redis-cluster)
4. [Step 3: Launch Tracking Service EC2](#step-3-launch-tracking-service-ec2)
5. [Step 4: Deploy Tracking Service](#step-4-deploy-tracking-service)
6. [Step 5: Launch Locust Load Generator EC2](#step-5-launch-locust-load-generator-ec2)
7. [Step 6: Execute Load Tests](#step-6-execute-load-tests)
8. [Step 7: Analyze Results](#step-7-analyze-results)
9. [Step 8: Capture Screenshots](#step-8-capture-screenshots)

---

## Prerequisites

Before starting, ensure you have:

- [ ] AWS Account with appropriate permissions (EC2, DynamoDB, ElastiCache, IAM)
- [ ] AWS CLI configured locally: `aws configure`
- [ ] AWS Region set: `us-east-1` (or your preferred region)
- [ ] Git installed locally
- [ ] SSH key pair created in AWS EC2 Console
- [ ] Repository access: `https://github.com/YOUR-ORG/provesi-sprint4.git`

### Verify Prerequisites

```bash
# Verify AWS CLI is configured
aws sts get-caller-identity

# Check default region
aws configure get region
# Should output: us-east-1 (or your chosen region)

# Verify SSH key exists
ls -la ~/.ssh/your-key.pem
```

---

## Step 1: Create DynamoDB Table

### Option A: Using Bash Script (Fastest)

```bash
# Clone repository (if not already cloned)
git clone https://github.com/YOUR-ORG/provesi-sprint4.git
cd provesi-sprint4

# Run DynamoDB creation script
bash infra/aws-cli-scripts/create_dynamodb.sh tracking us-east-1
```

**Expected Output:**
```
[✓] Table creation request submitted.
[*] Waiting for table to be ACTIVE (this may take 1-2 minutes)...
[✓] Table is now ACTIVE.
```

**Screenshot**: `CAP-L1` - DynamoDB table created
```bash
# After script completes, take screenshot:
# Console → DynamoDB → Tables → Click 'tracking' → Show table details panel
```

### Option B: Using AWS Console (Manual)

**Navigation:**
1. Open AWS Console: https://console.aws.amazon.com
2. Search bar → Type "DynamoDB" → Click "DynamoDB"
3. Left sidebar → Click "Tables"
4. Button: "Create table"

**Configuration:**
- **Table name**: `tracking`
- **Partition key**: `id` (String)
- **Billing mode**: ✓ Pay-per-request
- **Tags**: 
  - Key: `Environment`, Value: `provesi`
  - Key: `Experiment`, Value: `ASR-S4`

**Click "Create table"** → Wait for status "Active" (1-2 minutes)

### Option C: Using CloudFormation (IaC)

```bash
aws cloudformation create-stack \
  --stack-name provesi-dynamodb-stack \
  --template-body file://infra/cloudformation/dynamodb-template.yaml \
  --parameters ParameterKey=TableName,ParameterValue=tracking \
  --region us-east-1

# Watch stack creation
aws cloudformation describe-stacks \
  --stack-name provesi-dynamodb-stack \
  --region us-east-1 \
  --query 'Stacks[0].StackStatus'
```

### Verify DynamoDB Creation

```bash
# Check table status from CLI
aws dynamodb describe-table \
  --table-name tracking \
  --region us-east-1 \
  --query 'Table.[TableName,TableStatus,BillingModeSummary.BillingMode]'

# Expected output:
# [
#     "tracking",
#     "ACTIVE",
#     "PAY_PER_REQUEST"
# ]
```

---

## Step 2: Create ElastiCache Redis Cluster

### Option A: Using Bash Script (Fastest)

The script handles subnet group and security group creation. **Requires manual security group setup:**

```bash
# This script creates WAF (not directly applicable for Redis)
# For Redis, use Option B (Console) or Option C (CLI)
```

### Option B: Using AWS Console (Recommended for First Time)

**Navigation:**
1. AWS Console → Search "ElastiCache" → Click "ElastiCache"
2. Left sidebar → "Clusters" (or "Redis" depending on version)
3. Button: "Create cluster"

**Configuration - Basic Settings:**
- **Cluster identifier**: `provesi-tracking-redis`
- **Engine**: Redis
- **Engine version**: 7.0 (or latest)
- **Node type**: `cache.t3.micro` (or `cache.t3.small` for production)
- **Number of replicas**: 0 (testing only; use 1+ for production)

**Configuration - Availability and Durability:**
- **Multi-AZ with automatic failover**: OFF (testing only)
- **Automatic backups**: OFF
- **Backup retention**: 0 days

**Configuration - Network and Security:**
- **Subnet group**: Create new
  - Name: `provesi-subnet-group`
  - VPC: Select your VPC (default VPC is fine)
  - Subnets: Select available subnets
  - Click "Create"
  
- **Security group**: Create new
  - Name: `provesi-redis-sg`
  - VPC: Same as above
  - Inbound rule: **Will configure after cluster creation**

**Click "Create"** → Wait for status "Available" (5-10 minutes)

### Option C: Using AWS CLI

```bash
# Get default VPC
DEFAULT_VPC=$(aws ec2 describe-vpcs \
  --filters Name=isDefault,Values=true \
  --query 'Vpcs[0].VpcId' \
  --output text \
  --region us-east-1)

# Get subnets in default VPC
SUBNETS=$(aws ec2 describe-subnets \
  --filters Name=vpc-id,Values=$DEFAULT_VPC \
  --query 'Subnets[*].SubnetId' \
  --output text \
  --region us-east-1)

# Create subnet group
aws elasticache create-cache-subnet-group \
  --cache-subnet-group-name provesi-subnet-group \
  --cache-subnet-group-description "Subnet group for tracking service" \
  --subnet-ids $SUBNETS \
  --region us-east-1

# Create security group
REDIS_SG=$(aws ec2 create-security-group \
  --group-name provesi-redis-sg \
  --description "Security group for Redis ElastiCache" \
  --vpc-id $DEFAULT_VPC \
  --region us-east-1 \
  --query 'GroupId' \
  --output text)

# Create Redis cluster
aws elasticache create-cache-cluster \
  --cache-cluster-id provesi-tracking-redis \
  --engine redis \
  --cache-node-type cache.t3.micro \
  --engine-version 7.0 \
  --num-cache-nodes 1 \
  --cache-subnet-group-name provesi-subnet-group \
  --security-group-ids $REDIS_SG \
  --region us-east-1

# Wait for cluster to be available
aws elasticache wait cache-cluster-available \
  --cache-cluster-id provesi-tracking-redis \
  --region us-east-1

echo "Cluster is ACTIVE"
```

### Get Redis Endpoint

```bash
# Retrieve endpoint from CLI
REDIS_ENDPOINT=$(aws elasticache describe-cache-clusters \
  --cache-cluster-id provesi-tracking-redis \
  --show-cache-node-info \
  --region us-east-1 \
  --query 'CacheClusters[0].CacheNodes[0].Endpoint.Address' \
  --output text)

echo "Redis Endpoint: $REDIS_ENDPOINT"
# Save this value for later use
```

**Screenshot**: `CAP-L2` - ElastiCache cluster active
```bash
# Console → ElastiCache → Clusters → Click 'provesi-tracking-redis'
# Screenshot showing: Endpoint, Status (Available), Node Type
```

### Configure Security Group (Allow Tracking Service)

**After ElastiCache is created:**

1. **Get Tracking Service Security Group (will create in Step 3)**
   - For now, create a placeholder rule allowing all EC2 in same VPC
   
2. **AWS Console → ElastiCache → Clusters → Select cluster**
3. **Scroll to "Security groups" section**
4. **Click the security group name** (e.g., `provesi-redis-sg`)
5. **Security Group detail page appears → Inbound rules tab**
6. **Click "Edit inbound rules"**
7. **Add rule**:
   - Type: Custom TCP
   - Port range: 6379
   - Source: Custom → 10.0.0.0/8 (your VPC CIDR) OR specific EC2 security group
   - Click "Save rules"

**Or via CLI** (after Step 3 when you have EC2 SG):

```bash
TRACKING_SG="sg-xxxxxxxx"  # From EC2 instance (see Step 3)
REDIS_SG="sg-xxxxxxxx"     # From ElastiCache

aws ec2 authorize-security-group-ingress \
  --group-id $REDIS_SG \
  --protocol tcp \
  --port 6379 \
  --source-group $TRACKING_SG \
  --region us-east-1
```

---

## Step 3: Launch Tracking Service EC2

### Step 3a: Create EC2 Instance via Console

**Navigation:**
1. AWS Console → EC2 → Instances
2. Button: "Launch instances"

**Configuration:**

| Setting | Value |
|---------|-------|
| **AMI** | Amazon Linux 2 (ami-0c55b159cbfafe1f0) |
| **Instance Type** | t3.medium (or t3.small for testing) |
| **Key Pair** | Select your existing key pair |
| **Network Settings** → VPC | Default VPC (same as Redis) |
| **Network Settings** → Subnet | Any available |
| **Network Settings** → Security Group | Create new: `provesi-tracking-sg` |
| **Storage** | 30 GB (default) |

**Security Group Configuration** (in dialog):
- **Inbound Rule 1**: SSH
  - Type: SSH
  - Protocol: TCP, Port: 22
  - Source: My IP (your current IP)
  
- **Inbound Rule 2**: HTTP
  - Type: HTTP
  - Protocol: TCP, Port: 8080
  - Source: Anywhere (0.0.0.0/0) for testing; restrict in production

**Tags:**
- Key: `Name`, Value: `tracking-service`
- Key: `Environment`, Value: `provesi`
- Key: `Experiment`, Value: `ASR-S4-2`

**Click "Launch instance"** → Wait for "Running" status

### Step 3b: Launch via CLI

```bash
# Create security group
DEFAULT_VPC=$(aws ec2 describe-vpcs \
  --filters Name=isDefault,Values=true \
  --query 'Vpcs[0].VpcId' \
  --output text \
  --region us-east-1)

TRACKING_SG=$(aws ec2 create-security-group \
  --group-name provesi-tracking-sg \
  --description "Security group for tracking service" \
  --vpc-id $DEFAULT_VPC \
  --region us-east-1 \
  --query 'GroupId' \
  --output text)

# Allow SSH
aws ec2 authorize-security-group-ingress \
  --group-id $TRACKING_SG \
  --protocol tcp \
  --port 22 \
  --cidr 0.0.0.0/0 \
  --region us-east-1

# Allow HTTP on 8080
aws ec2 authorize-security-group-ingress \
  --group-id $TRACKING_SG \
  --protocol tcp \
  --port 8080 \
  --cidr 0.0.0.0/0 \
  --region us-east-1

# Get latest Amazon Linux 2 AMI
AMI_ID=$(aws ec2 describe-images \
  --owners amazon \
  --filters Name=name,Values="amzn2-ami-hvm-*-x86_64-gp2" \
  --query 'Images | sort_by(@, &CreationDate) | [-1].ImageId' \
  --output text \
  --region us-east-1)

# Launch instance
INSTANCE_ID=$(aws ec2 run-instances \
  --image-id $AMI_ID \
  --instance-type t3.medium \
  --key-name your-key-pair-name \
  --security-group-ids $TRACKING_SG \
  --tag-specifications 'ResourceType=instance,Tags=[{Key=Name,Value=tracking-service},{Key=Environment,Value=provesi}]' \
  --region us-east-1 \
  --query 'Instances[0].InstanceId' \
  --output text)

echo "Instance created: $INSTANCE_ID"

# Wait for instance to be running
aws ec2 wait instance-running --instance-ids $INSTANCE_ID --region us-east-1

# Get public IP
PUBLIC_IP=$(aws ec2 describe-instances \
  --instance-ids $INSTANCE_ID \
  --region us-east-1 \
  --query 'Reservations[0].Instances[0].PublicIpAddress' \
  --output text)

echo "Tracking Service IP: $PUBLIC_IP"
echo "Security Group ID: $TRACKING_SG"
```

**Screenshot**: `CAP-L3` - EC2 instance launched
```bash
# Console → EC2 → Instances → Select instance → Screenshot details panel
# Show: Instance ID, Public IPv4 address, Status (running)
```

---

## Step 4: Deploy Tracking Service

### Step 4a: Connect to EC2 Instance

```bash
# Set variables
PUBLIC_IP="your-instance-ip"
KEY_PATH="~/.ssh/your-key-pair.pem"

# SSH into instance
ssh -i $KEY_PATH ec2-user@$PUBLIC_IP

# Expected connection message:
# __  _  _  _  _    _   _       _  _
# ... (Amazon Linux 2 banner)
```

**Note:** If SSH fails:
```bash
# Wait a moment for instance to fully initialize
sleep 30

# Verify instance is ready
aws ec2 describe-instances --instance-ids i-xxxxx \
  --query 'Reservations[0].Instances[0].PublicIpAddress'
```

### Step 4b: Run Deployment Script (Automated)

**From EC2 instance terminal:**

```bash
# Set environment variables
export AWS_REGION=us-east-1
export TRACKING_TABLE=tracking
export REDIS_ENDPOINT=provesi-tracking-redis.xxxxx.ng.0001.use1.cache.amazonaws.com
export REDIS_PORT=6379
export PORT=8080
export REPO_URL=https://github.com/YOUR-ORG/provesi-sprint4.git
export REPO_BRANCH=main

# Download and run setup script
curl -o setup.sh https://raw.githubusercontent.com/YOUR-ORG/provesi-sprint4/main/scripts/setup_tracking_ec2.sh
bash setup.sh
```

**Expected Output:**
```
[✓] Node.js installed
[✓] PM2 installed
[✓] Repository ready
[✓] Dependencies installed
[✓] Tracking service is running
[✓] Health check passed
```

### Step 4c: Verify Service is Running

```bash
# Health check
curl http://localhost:8080/health

# Expected response:
# {"status":"ok","service":"tracking-service","timestamp":"2024-01-15T10:30:45.123Z"}

# Check PM2 status
pm2 status

# View logs (last 50 lines)
pm2 logs tracking-service --lines 50 --nostream
```

**Screenshot**: `CAP-L4` - Tracking service running
```bash
# From EC2 terminal:
# curl http://localhost:8080/health
# Screenshot the health check response
```

### Step 4d: Test Basic Functionality

```bash
# Create a tracking record
curl -X POST http://localhost:8080/track \
  -H "Content-Type: application/json" \
  -d '{
    "id": "T1",
    "payload": {
      "sensor": "temperature",
      "value": 25.5
    }
  }'

# Expected response:
# {"success":true,"id":"T1","message":"Record created/updated successfully","responseTime":52}

# Retrieve the record
curl http://localhost:8080/track/T1

# Expected response:
# {"success":true,"source":"dynamodb","data":{...},"responseTime":45}

# Call again to test cache hit
curl http://localhost:8080/track/T1

# Expected: Much faster response (< 10ms) with source: "cache"
```

---

## Step 5: Launch Locust Load Generator EC2

### Step 5a: Create EC2 Instance (Similar to Step 3)

```bash
# From local machine, create second EC2 for Locust
DEFAULT_VPC=$(aws ec2 describe-vpcs \
  --filters Name=isDefault,Values=true \
  --query 'Vpcs[0].VpcId' \
  --output text \
  --region us-east-1)

LOCUST_SG=$(aws ec2 create-security-group \
  --group-name provesi-locust-sg \
  --description "Security group for Locust load generator" \
  --vpc-id $DEFAULT_VPC \
  --region us-east-1 \
  --query 'GroupId' \
  --output text)

# Allow SSH
aws ec2 authorize-security-group-ingress \
  --group-id $LOCUST_SG \
  --protocol tcp \
  --port 22 \
  --cidr 0.0.0.0/0 \
  --region us-east-1

# Launch Locust instance
AMI_ID=$(aws ec2 describe-images \
  --owners amazon \
  --filters Name=name,Values="amzn2-ami-hvm-*-x86_64-gp2" \
  --query 'Images | sort_by(@, &CreationDate) | [-1].ImageId' \
  --output text \
  --region us-east-1)

LOCUST_INSTANCE=$(aws ec2 run-instances \
  --image-id $AMI_ID \
  --instance-type t3.medium \
  --key-name your-key-pair-name \
  --security-group-ids $LOCUST_SG \
  --tag-specifications 'ResourceType=instance,Tags=[{Key=Name,Value=locust-generator}]' \
  --region us-east-1 \
  --query 'Instances[0].InstanceId' \
  --output text)

# Get Locust IP
LOCUST_IP=$(aws ec2 describe-instances \
  --instance-ids $LOCUST_INSTANCE \
  --region us-east-1 \
  --query 'Reservations[0].Instances[0].PublicIpAddress' \
  --output text)

echo "Locust IP: $LOCUST_IP"
```

### Step 5b: Deploy Locust Setup

```bash
# SSH to Locust instance
ssh -i ~/.ssh/your-key.pem ec2-user@$LOCUST_IP

# Set environment variables (from EC2 terminal)
export TRACKING_SERVICE_URL=http://tracking-service-ip:8080
export REPO_URL=https://github.com/YOUR-ORG/provesi-sprint4.git
export REPO_BRANCH=main

# Download and run setup script
curl -o setup.sh https://raw.githubusercontent.com/YOUR-ORG/provesi-sprint4/main/scripts/setup_locust_ec2.sh
bash setup.sh
```

**Expected Output:**
```
[✓] Python installed
[✓] Virtual environment created
[✓] Locust installed
[✓] Setup Complete!
```

---

## Step 6: Execute Load Tests

### Step 6a: Run Load Test via CLI

**From Locust EC2 instance:**

```bash
# Activate virtual environment and run load test
source /opt/locust-env/bin/activate
cd /opt/locust-testing/locust

# Run 5-minute load test with 100 users
locust \
  -f ./locustfile.py \
  --host http://tracking-service-ip:8080 \
  --users 100 \
  --spawn-rate 10 \
  --run-time 5m \
  --headless \
  --csv /opt/locust-testing/results/load_test
```

**Expected Output During Test:**
```
[00:00:00] 0 locust instances, 0 spawned, 100 total
[00:00:05] 50 locust instances, 50 spawned, 100 total
[00:00:10] 100 locust instances, 100 spawned, 100 total
...
(requests being processed)
...
[00:05:00] Interrupting locusts...
```

### Step 6b: View Live Results (Optional)

```bash
# In separate terminal, watch results in real-time
tail -f /opt/locust-testing/results/load_test_stats.csv
```

**Screenshot**: `CAP-L5` - Load test in progress
```bash
# Screenshot of Locust terminal showing requests and response times
```

---

## Step 7: Analyze Results

### Step 7a: Retrieve CSV Results

```bash
# From Locust EC2, copy results to local machine
scp -i ~/.ssh/your-key.pem \
  ec2-user@$LOCUST_IP:/opt/locust-testing/results/load_test_stats.csv \
  ./locust_results_run1.csv

# View results
cat locust_results_run1.csv
```

### Step 7b: Analyze Key Metrics

**Look for these columns in CSV:**

| Column | Meaning | Target Value |
|--------|---------|--------------|
| Type | Request type | - |
| Name | Endpoint | /track/[id] |
| # requests | Total requests | >1000 |
| 50%ile | Median latency | <50ms |
| 95%ile | 95th percentile | **<100ms** ✓ |
| 99%ile | 99th percentile | **<200ms** ✓ |
| Max | Maximum latency | <1000ms |
| Requests/s | Throughput | >100 req/s |

**Example CSV Output:**
```
Type,Name,# requests,# failures,Median response time,Average response time,Min response time,Max response time,Average Content-Length,Requests/s,95%ile response time,99%ile response time
GET,/track/[id],3500,0,10,15,2,150,287,700,25,45
POST,/track,1500,0,45,52,30,200,95,300,75,120
GET,/health,1000,0,5,6,1,50,45,200,8,12
```

**Analysis:**
- **Cache hit rate**: Look at p95 for /track/[id] - if <10ms, cache is working
- **Database performance**: p95 for POST /track shows write latency
- **Overall throughput**: Requests/s shows system capacity

### Step 7c: Create Performance Comparison

```bash
# Run second test without Redis (optional, for comparison)
# Temporarily disable Redis endpoint or stop Redis

# Run second load test
locust \
  -f ./locustfile.py \
  --host http://tracking-service-ip:8080 \
  --users 100 \
  --spawn-rate 10 \
  --run-time 5m \
  --headless \
  --csv /opt/locust-testing/results/load_test_no_cache

# Compare results
echo "=== With Redis (Cache) ===" && tail -2 load_test_run1.csv
echo "=== Without Cache ===" && tail -2 load_test_no_cache.csv
```

**Screenshot**: `CAP-L6` - CSV results in spreadsheet
```bash
# Open locust_results_run1.csv in Excel/LibreOffice
# Screenshot showing: columns, p95/p99 values highlighted
```

---

## Step 8: Capture Screenshots

Use the checklist in `docs/capturas.md` to capture all required screenshots.

**Required Screenshots for ASR-S4-2:**

| Screenshot | Location | Details |
|-----------|----------|---------|
| `CAP-L1` | DynamoDB Console | Table name, primary key, status |
| `CAP-L2` | ElastiCache Console | Redis cluster details, endpoint |
| `CAP-L3` | EC2 Console | Tracking service instance, public IP |
| `CAP-L4` | EC2 Terminal | Health check curl response |
| `CAP-L5` | Locust Terminal | Load test running, request counts |
| `CAP-L6` | CSV Spreadsheet | Load test results with p95/p99 |
| `CAP-L7` | CloudWatch Dashboard | DynamoDB & Redis metrics |

---

## Cleanup (Optional)

**After experiment is complete, delete resources to avoid charges:**

```bash
# Delete EC2 instances
aws ec2 terminate-instances --instance-ids i-tracking i-locust --region us-east-1

# Delete ElastiCache cluster
aws elasticache delete-cache-cluster --cache-cluster-id provesi-tracking-redis --region us-east-1

# Delete DynamoDB table
aws dynamodb delete-table --table-name tracking --region us-east-1

# Delete security groups
aws ec2 delete-security-group --group-id sg-tracking --region us-east-1
aws ec2 delete-security-group --group-id sg-redis --region us-east-1
aws ec2 delete-security-group --group-id sg-locust --region us-east-1
```

---

## Troubleshooting

### "Connection refused" to Tracking Service

```bash
# From Locust instance
curl http://tracking-service-ip:8080/health

# If fails:
# 1. Verify tracking service is running: ssh to tracking instance
# 2. Check security group allows port 8080
# 3. Verify public IP is correct
```

### "Cannot connect to Redis"

```bash
# From tracking instance
redis-cli -h $REDIS_ENDPOINT -p 6379 ping

# If fails:
# 1. Verify Redis cluster is "Available"
# 2. Check security group inbound rule for port 6379
# 3. Verify endpoint is correct (copy from ElastiCache console)
```

### High Latency (p95 > 200ms)

```bash
# Check tracking service logs
pm2 logs tracking-service

# Check Redis connectivity
redis-cli -h $REDIS_ENDPOINT -p 6379 INFO stats

# Check DynamoDB CloudWatch metrics
# Console → CloudWatch → Metrics → DynamoDB
```

---

## Summary

✓ DynamoDB table created  
✓ ElastiCache Redis deployed  
✓ Tracking service running on EC2  
✓ Load generator deployed on separate EC2  
✓ 5-minute load test executed  
✓ Results exported to CSV  
✓ Performance metrics analyzed  
✓ Screenshots captured  

**Next**: Proceed to ASR-S4-3 (Security) or compile results for report.

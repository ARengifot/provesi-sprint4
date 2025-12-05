# Tracking Service

**AWS Tracking Service with DynamoDB and Redis Caching** - Component for ASR-S4-2 (Latency) and ASR-S4-3 (Security) experiments.

## Overview

Node.js Express service implementing a **cache-aside pattern** for tracking data:
- **GET requests**: Try Redis first (cache hit) → Fall back to DynamoDB (cache miss) → Populate Redis with TTL 60s
- **POST requests**: Write to DynamoDB → Set Redis cache
- Logs response times for performance analysis
- Built for AWS EC2 and containerized with Docker

## Environment Variables

Configure these before running:

| Variable | Default | Description |
|----------|---------|-------------|
| `TRACKING_TABLE` | `tracking` | DynamoDB table name |
| `AWS_REGION` | `us-east-1` | AWS region for DynamoDB |
| `REDIS_ENDPOINT` | `localhost` | Redis hostname/endpoint |
| `REDIS_PORT` | `6379` | Redis port number |
| `PORT` | `8080` | HTTP server port |

**AWS Credentials**: Must be configured via:
- Environment variables: `AWS_ACCESS_KEY_ID`, `AWS_SECRET_ACCESS_KEY`
- IAM role attached to EC2 instance (recommended)
- `~/.aws/credentials` file

## Installation & Local Run

### Prerequisites
- Node.js 18+
- Redis server running locally or accessible via `REDIS_ENDPOINT`
- AWS credentials configured
- DynamoDB table created (see `infra/` scripts)

### Setup

```bash
# Install dependencies
npm install

# Create .env file with your values
cat > .env << EOF
TRACKING_TABLE=tracking
AWS_REGION=us-east-1
REDIS_ENDPOINT=localhost
REDIS_PORT=6379
PORT=8080
EOF

# Start the service
npm start
```

### Local Testing

```bash
# Health check
curl http://localhost:8080/health

# GET request (retrieve tracking record)
curl http://localhost:8080/track/T1

# POST request (create tracking record)
curl -X POST http://localhost:8080/track \
  -H "Content-Type: application/json" \
  -d '{"id":"T1","payload":{"sensor":"temp","value":25.5}}'

# Get stats
curl http://localhost:8080/stats
```

## Running on EC2

### Automated Setup
Use the setup script provided in `scripts/setup_tracking_ec2.sh`:

```bash
# Variables to customize:
export AWS_REGION=us-east-1
export TRACKING_TABLE=tracking
export REDIS_ENDPOINT=redis-endpoint.xxxxx.cache.amazonaws.com
export REDIS_PORT=6379
export TRACKING_IP=0.0.0.0
export PORT=8080

bash setup_tracking_ec2.sh
```

This script will:
1. Install Node.js and npm
2. Install PM2 for process management
3. Clone the repository
4. Install dependencies
5. Configure environment variables
6. Start the service with PM2
7. Enable PM2 as a systemd service

### Manual Setup Steps

1. **Connect to EC2 instance:**
   ```bash
   ssh -i your-key.pem ec2-user@your-instance-ip
   ```

2. **Update system and install Node.js:**
   ```bash
   sudo yum update -y
   sudo yum install -y nodejs npm
   ```

3. **Install PM2:**
   ```bash
   sudo npm install -g pm2
   ```

4. **Clone repository:**
   ```bash
   cd /opt
   sudo git clone https://github.com/YOUR-ORG/provesi-sprint4.git
   cd provesi-sprint4/tracking-service
   ```

5. **Install dependencies:**
   ```bash
   npm install --production
   ```

6. **Create environment file:**
   ```bash
   sudo tee .env > /dev/null << EOF
   TRACKING_TABLE=tracking
   AWS_REGION=us-east-1
   REDIS_ENDPOINT=redis-endpoint.xxxxx.cache.amazonaws.com
   REDIS_PORT=6379
   PORT=8080
   EOF
   ```

7. **Start with PM2:**
   ```bash
   pm2 start server.js --name "tracking-service" --instances 2
   pm2 save
   sudo pm2 startup
   ```

8. **Verify service:**
   ```bash
   curl http://localhost:8080/health
   ```

## Docker

### Build Image

```bash
docker build -t tracking-service:latest .
```

### Run Container

```bash
docker run -d \
  --name tracking-service \
  -p 8080:8080 \
  -e AWS_REGION=us-east-1 \
  -e TRACKING_TABLE=tracking \
  -e REDIS_ENDPOINT=redis-host \
  -e REDIS_PORT=6379 \
  -e PORT=8080 \
  -v ~/.aws:/home/nodejs/.aws:ro \
  tracking-service:latest
```

## API Endpoints

### `GET /health`
Health check endpoint.

**Response:**
```json
{
  "status": "ok",
  "service": "tracking-service",
  "timestamp": "2024-01-15T10:30:45.123Z"
}
```

### `GET /track/:id`
Retrieve tracking record using cache-aside pattern.

**Response (Cache Hit):**
```json
{
  "success": true,
  "source": "cache",
  "data": {
    "id": "T1",
    "payload": {"sensor": "temp", "value": 25.5},
    "timestamp": "2024-01-15T10:30:45.123Z"
  },
  "responseTime": 2
}
```

**Response (Cache Miss - DynamoDB):**
```json
{
  "success": true,
  "source": "dynamodb",
  "data": {
    "id": "T1",
    "payload": {"sensor": "temp", "value": 25.5},
    "timestamp": "2024-01-15T10:30:45.123Z"
  },
  "responseTime": 45
}
```

**Response (Not Found):**
```json
{
  "success": false,
  "error": "Record not found",
  "responseTime": 30
}
```

### `POST /track`
Create or update tracking record.

**Request:**
```json
{
  "id": "T1",
  "payload": {
    "sensor": "temperature",
    "value": 25.5
  }
}
```

**Response:**
```json
{
  "success": true,
  "id": "T1",
  "message": "Record created/updated successfully",
  "responseTime": 52
}
```

### `GET /stats`
Get service statistics.

**Response:**
```json
{
  "success": true,
  "redis_connected": true,
  "dynamodb_table": "tracking",
  "aws_region": "us-east-1",
  "timestamp": "2024-01-15T10:30:45.123Z"
}
```

## Performance Monitoring

The service logs response times in milliseconds for each request. Monitor these metrics:

- **Cache Hit Time**: < 5ms (typical Redis response)
- **Cache Miss Time**: 30-100ms (DynamoDB query + Redis set)
- **P95/P99 Latency**: Captured in Locust load testing

Check logs:
```bash
# With PM2
pm2 logs tracking-service

# Docker
docker logs tracking-service

# Direct (if running in foreground)
npm start
```

## Troubleshooting

### "Redis Connection Error"
- Verify `REDIS_ENDPOINT` and `REDIS_PORT` are correct
- Check security groups allow inbound 6379 from EC2 instance
- Verify ElastiCache cluster is running

### "DynamoDB Access Denied"
- Verify IAM role on EC2 has permissions for DynamoDB table
- Check `TRACKING_TABLE` and `AWS_REGION` match your setup
- Verify table exists: `aws dynamodb describe-table --table-name tracking`

### "Connection Timeout"
- Check VPC/Subnet configuration
- Verify security group rules
- Ensure DynamoDB table and Redis are in same VPC (or accessible)

## PM2 Configuration (Optional)

Create `ecosystem.config.js` for advanced configuration:

```javascript
module.exports = {
  apps: [{
    name: 'tracking-service',
    script: './server.js',
    instances: 2,
    exec_mode: 'cluster',
    env: {
      NODE_ENV: 'production',
      PORT: 8080,
      AWS_REGION: 'us-east-1'
    },
    error_file: './logs/err.log',
    out_file: './logs/out.log',
    log_file: './logs/combined.log'
  }]
};
```

Run with: `pm2 start ecosystem.config.js`

## License

MIT

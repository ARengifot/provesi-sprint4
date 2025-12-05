# Locust Load Testing Setup

Load testing framework for **ASR-S4-2 (Latency)** experiment using Python Locust.

## Overview

Locust is a scalable, open-source load testing tool that simulates users making requests to your application. This setup provides:

- **Distributed user simulation**: Test with hundreds of concurrent users
- **CSV export**: Capture latency metrics (p95, p99, response times)
- **Both UI and headless modes**: Interactive testing or automated CI/CD
- **Realistic request patterns**: 70% GET, 30% POST matching real-world scenarios

## Prerequisites

- Python 3.8+
- Locust: `pip install locust`
- Running tracking-service (local or AWS)
- Network access to tracking-service endpoint

## Installation

```bash
# Create virtual environment (optional but recommended)
python3 -m venv venv
source venv/bin/activate  # On Windows: venv\Scripts\activate

# Install Locust
pip install locust
```

## Usage

### Interactive Mode (Web UI)

Best for initial testing and debugging:

```bash
locust -f locustfile.py --host=http://localhost:8080
```

Then open http://localhost:8089 in browser:
1. Set **Number of users**: 50-200
2. Set **Spawn rate**: 5-20 (users per second)
3. Click **Start swarming**
4. Watch real-time metrics and response charts

### Headless Mode (Automated)

Best for automated testing and CI/CD:

```bash
# Basic run: 100 users over 5 minutes
./start_locust.sh http://localhost:8080 100 10 5m

# Custom parameters:
./start_locust.sh <HOST> <USERS> <SPAWN_RATE> <RUN_TIME>
```

Example:
```bash
./start_locust.sh http://tracking.example.com 500 25 10m
```

Parameters:
- `HOST`: Target service URL (default: http://localhost:8080)
- `USERS`: Number of concurrent users (default: 100)
- `SPAWN_RATE`: Users spawned per second (default: 10)
- `RUN_TIME`: Test duration (examples: 5m, 10m, 1h)

### Direct Locust Command

```bash
locust \
  -f ./locustfile.py \
  --host http://localhost:8080 \
  --users 200 \
  --spawn-rate 10 \
  --run-time 5m \
  --headless \
  --csv results/load_test
```

## Load Testing Scenario

The `locustfile.py` implements realistic tracking service usage:

**Request Distribution:**
- 70% GET `/track/:id` - Retrieve tracking records (tests cache)
- 20% POST `/track` - Create/update tracking records
- 10% GET `/health` - Health checks

**Data Generation:**
- 1,000 different tracking IDs (T1-T1000)
- Random sensor data (temperature, humidity, pressure)
- Geographic zones (zone_a, zone_b, zone_c, zone_d)

## CSV Results

Results are saved to `results/load_test_stats.csv` with columns:

| Column | Meaning | Target (ASR-S4-2) |
|--------|---------|-------------------|
| Type | Request type (GET, POST) | - |
| Name | Endpoint (e.g., /track/[id]) | - |
| # requests | Total requests | >1000 |
| # failures | Failed requests | 0 |
| Median | 50th percentile latency | <50ms |
| Average | Mean latency | <100ms |
| Min | Minimum latency | <10ms |
| Max | Maximum latency | <1000ms |
| 95% | 95th percentile latency | **<100ms** ← Key metric |
| 99% | 99th percentile latency | **<200ms** ← Key metric |
| 99.9% | 99.9th percentile latency | <500ms |

## Interpreting Results

### For ASR-S4-2 (Latency Experiment)

**Metric Analysis:**

1. **p95 Latency** (most important):
   - Cache hits: Should be <10ms
   - Database hits: Should be <100ms
   - If p95 > 200ms: Investigate Redis or DynamoDB issues

2. **Request Success Rate**:
   - Should be 100% (0 failures)
   - Failures indicate tracking service errors

3. **Throughput (requests/s)**:
   - Measure with Redis enabled vs disabled
   - Cache improvement should be 2-5x faster

### Performance Comparison

Run the same test twice to measure cache impact:

```bash
# Run 1: Note p95 latency
./start_locust.sh http://localhost:8080 100 10 5m

# Stop Redis temporarily (optional for comparison)
# Run 2: Note p95 latency without cache
./start_locust.sh http://localhost:8080 100 10 5m

# Compare: (latency_without_cache) / (latency_with_cache) = improvement factor
```

Expected results:
- **With Redis**: p95 ~10-30ms
- **Without Redis**: p95 ~50-150ms
- **Improvement**: 3-5x faster for repeated reads

## Common Issues

### "Connection refused"
```
Check if tracking service is running:
curl http://localhost:8080/health
```

### "Timeout" errors
```
Locust is sending too many requests too quickly:
- Reduce --spawn-rate (e.g., 5 instead of 20)
- Reduce --users (e.g., 50 instead of 200)
- Check tracking service logs for errors
```

### "All requests failed"
```
Verify endpoint is correct:
curl -v http://your-tracking-host:8080/track/T1

If 404, create a record first:
curl -X POST http://localhost:8080/track \
  -H "Content-Type: application/json" \
  -d '{"id":"T1","payload":{"test":true}}'
```

## Advanced: Load Testing on EC2

### Option 1: Run Locust on same EC2 (tracking service)

```bash
# SSH to tracking EC2
ssh -i key.pem ec2-user@tracking-ip

# Clone repo and install
cd /tmp
git clone <repo-url>
cd provesi-sprint4/locust
pip install locust

# Run load test
./start_locust.sh http://localhost:8080 200 10 5m
```

### Option 2: Run Locust on separate EC2 (external load generator)

```bash
# SSH to load generator EC2
ssh -i key.pem ec2-user@load-generator-ip

# Point to remote tracking service
./start_locust.sh http://tracking-service-ip:8080 500 20 10m
```

### Option 3: Run Locust from laptop (not recommended for production)

```bash
# Ensure tracking service is accessible from your network
./start_locust.sh http://<public-ip-or-dns>:8080 100 5 5m
```

## Production Considerations

For accurate production testing:

1. **Run from same AZ/VPC** as tracking service (reduces network latency)
2. **Use separate EC2** for Locust (don't stress test on same server)
3. **Ramp up gradually** (spawn_rate = 5-10 for smooth ramp)
4. **Run multiple iterations** (repeat test 3-5 times for consistency)
5. **Monitor tracking service** (logs, CloudWatch) during test
6. **Capture all metrics** (CSV files) for analysis and comparison

## Next Steps

1. Run `./start_locust.sh` with your tracking service
2. Examine `results/load_test_stats.csv`
3. Calculate p95/p99 latency metrics
4. Document results in ASR-S4-2 report (screenshot CSV results)
5. Compare with and without Redis for cache impact analysis

---

For more information: https://locust.io/

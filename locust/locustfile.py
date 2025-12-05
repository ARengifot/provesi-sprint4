"""
Locust Load Testing Script for Tracking Service
Simulates user load and tests both GET and POST endpoints
Generates performance metrics for ASR-S4-2 (Latency) experiment

Usage:
    # Run with web UI (interactive)
    locust -f locustfile.py --host=http://localhost:8080
    
    # Run headless (automated)
    locust -f locustfile.py \
        --host=http://localhost:8080 \
        --users 100 \
        --spawn-rate 10 \
        --run-time 5m \
        --headless \
        --csv=results/load_test
"""

import time
import random
import uuid
from locust import HttpUser, task, between
from typing import Dict, Any

# Configuration
DEFAULT_HOST = "http://localhost:8080"
TRACKING_IDS = [f"T{i}" for i in range(1, 1001)]  # 1000 different tracking IDs


class TrackingUser(HttpUser):
    """
    Simulates a user interacting with the tracking service.
    
    Attributes:
        - Randomly distributed wait time between 1-3 seconds
        - 70% GET requests, 30% POST requests (realistic pattern)
    """
    
    wait_time = between(1, 3)
    
    def on_start(self):
        """Called when user session starts"""
        self.tracking_ids = TRACKING_IDS.copy()
        random.shuffle(self.tracking_ids)
        self.request_count = 0
        print(f"[LOCUST] User {self.client.base_url} session started")
    
    @task(7)  # 70% of requests - GET operations
    def get_tracking(self):
        """
        GET /track/:id - Retrieve tracking record
        Tests cache-aside pattern performance (cache hits and misses)
        """
        tracking_id = random.choice(TRACKING_IDS)
        
        with self.client.get(
            f"/track/{tracking_id}",
            catch_response=True,
            name="/track/[id]"
        ) as response:
            self.request_count += 1
            
            if response.status_code == 200:
                try:
                    data = response.json()
                    if data.get("success"):
                        source = data.get("source", "unknown")
                        response_time = data.get("responseTime", -1)
                        
                        # Log cache performance
                        if response_time > 0:
                            if source == "cache":
                                response.success()
                            else:
                                response.success()
                    else:
                        response.failure(f"API returned success=false: {data.get('error')}")
                except ValueError:
                    response.failure("Invalid JSON response")
            elif response.status_code == 404:
                # 404 is expected for non-existent records
                response.success()
            else:
                response.failure(f"Unexpected status code: {response.status_code}")
    
    @task(3)  # 30% of requests - POST operations
    def post_tracking(self):
        """
        POST /track - Create/update tracking record
        Tests write path and cache population
        """
        tracking_id = str(uuid.uuid4())[:8]
        
        payload = {
            "id": f"T{random.randint(1, 1000)}",
            "payload": {
                "sensor_type": random.choice(["temperature", "humidity", "pressure"]),
                "value": round(random.uniform(20, 30), 2),
                "location": random.choice(["zone_a", "zone_b", "zone_c", "zone_d"]),
                "timestamp": int(time.time() * 1000)
            }
        }
        
        with self.client.post(
            "/track",
            json=payload,
            catch_response=True,
            name="/track"
        ) as response:
            self.request_count += 1
            
            if response.status_code == 201:
                try:
                    data = response.json()
                    if data.get("success"):
                        response.success()
                        response_time = data.get("responseTime", -1)
                    else:
                        response.failure(f"API returned success=false: {data.get('error')}")
                except ValueError:
                    response.failure("Invalid JSON response")
            else:
                response.failure(f"Unexpected status code: {response.status_code}")
    
    @task(1)  # 10% of requests - health checks
    def health_check(self):
        """
        GET /health - Verify service availability
        Should have very fast response time
        """
        with self.client.get(
            "/health",
            catch_response=True,
            name="/health"
        ) as response:
            if response.status_code == 200:
                response.success()
            else:
                response.failure(f"Health check failed: {response.status_code}")
    
    def on_stop(self):
        """Called when user session ends"""
        print(f"[LOCUST] User session stopped. Total requests: {self.request_count}")


# CSV Output Headers
# The generated CSV files will include:
# - Type: Request type (GET, POST, etc.)
# - Name: Endpoint name (e.g., /track/[id])
# - Request Count: Total number of requests
# - Failure Count: Number of failed requests
# - Median Response Time: 50th percentile (p50)
# - Average Response Time: Mean response time
# - Min Response Time: Minimum observed latency
# - Max Response Time: Maximum observed latency
# - 95th Percentile: p95 latency (95% of requests faster than this)
# - 99th Percentile: p99 latency (99% of requests faster than this)
# - Requests/s: Throughput

"""
═══════════════════════════════════════════════════════════════════════════
INTERPRETING LOCUST CSV RESULTS
═══════════════════════════════════════════════════════════════════════════

CSV files generated: results/load_test_stats.csv, results/load_test_stats_history.csv

Key Metrics Explained:

1. MEDIAN (p50):
   - 50% of requests are faster than this time
   - Good indicator of typical performance
   - Watch for increases as load increases

2. 95th PERCENTILE (p95):
   - 95% of requests complete within this time
   - Important SLA metric for ASR-S4-2 (Latency Experiment)
   - Target: Keep p95 < 100ms for cache hits, < 200ms for DB hits

3. 99th PERCENTILE (p99):
   - 99% of requests complete within this time
   - Indicates worst-case performance (excluding true outliers)
   - Target: Keep p99 < 500ms

4. REQUEST COUNT:
   - Total requests served during test
   - Verify load generator is actually hitting the service

5. FAILURE COUNT:
   - Failed requests indicate issues
   - Zero failures expected in normal operation
   - Non-zero indicates errors in tracking service or load params

6. REQUESTS/S (RPS):
   - Requests per second throughput
   - Compare before/after caching to measure Redis impact
   - For ASR-S4-2: measure cache hit vs miss performance difference

7. AVERAGE vs MEDIAN:
   - If average >> median: has high-latency outliers
   - Compare when running same test multiple times
   - Cache hits should have low variation; DB hits will have higher variance

Performance Analysis for ASR-S4-2 (Latency):
─────────────────────────────────────────────
- Run 1 (cold cache): p95 ~50-100ms, cache miss rate high
- Run 2 (warm cache): p95 ~5-20ms, cache hit rate high
- Performance improvement should be 5-10x for cache-enabled reads

If p95 increases over time:
  ✗ Redis connection issues (check endpoint)
  ✗ DynamoDB throttling (shouldn't happen with on-demand)
  ✗ Network latency increase (check EC2/DB/Redis placement)

═══════════════════════════════════════════════════════════════════════════
"""

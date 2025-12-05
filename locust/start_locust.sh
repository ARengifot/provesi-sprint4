#!/bin/bash

################################################################################
# Locust Load Testing Script Launcher
# Runs headless load testing and exports results to CSV
# Usage: ./start_locust.sh [HOST] [USERS] [SPAWN_RATE] [RUN_TIME]
################################################################################

set -e

# Configuration with defaults
HOST="${1:-http://localhost:8080}"
USERS="${2:-100}"
SPAWN_RATE="${3:-10}"
RUN_TIME="${4:-5m}"
RESULTS_DIR="./results"

echo "═══════════════════════════════════════════════════════════════"
echo "Locust Load Testing - Tracking Service"
echo "═══════════════════════════════════════════════════════════════"
echo "Target Host:   $HOST"
echo "Users:         $USERS"
echo "Spawn Rate:    $SPAWN_RATE users/sec"
echo "Duration:      $RUN_TIME"
echo "Results Dir:   $RESULTS_DIR"
echo ""

# Create results directory
mkdir -p "$RESULTS_DIR"

# Verify locust is installed
if ! command -v locust &> /dev/null; then
  echo "[!] ERROR: Locust is not installed."
  echo "    Install with: pip install locust"
  exit 1
fi

# Verify locustfile exists
if [ ! -f "./locustfile.py" ]; then
  echo "[!] ERROR: locustfile.py not found in current directory"
  exit 1
fi

echo "[*] Starting Locust load test..."
echo ""

# Run Locust in headless mode with CSV output
locust \
  -f ./locustfile.py \
  --host "$HOST" \
  --users "$USERS" \
  --spawn-rate "$SPAWN_RATE" \
  --run-time "$RUN_TIME" \
  --headless \
  --csv "$RESULTS_DIR/load_test" \
  --csv-prefix "" \
  --stop-timeout 60

echo ""
echo "═══════════════════════════════════════════════════════════════"
echo "Load Test Complete!"
echo "═══════════════════════════════════════════════════════════════"
echo ""

# Display results summary
if [ -f "$RESULTS_DIR/load_test_stats.csv" ]; then
  echo "[✓] Results saved to: $RESULTS_DIR/"
  echo ""
  echo "CSV Files Generated:"
  ls -lh "$RESULTS_DIR"/load_test*.csv 2>/dev/null || true
  echo ""
  
  # Extract and display key metrics
  echo "Performance Summary (from stats CSV):"
  echo "────────────────────────────────────────────────────────────────"
  
  # Parse and display CSV data (simplified for quick viewing)
  if command -v column &> /dev/null; then
    # If column command exists, format as table
    tail -20 "$RESULTS_DIR/load_test_stats.csv" | column -t -s',' || cat "$RESULTS_DIR/load_test_stats.csv"
  else
    # Otherwise just show raw CSV
    cat "$RESULTS_DIR/load_test_stats.csv"
  fi
  
  echo ""
  echo "Detailed Analysis:"
  echo "────────────────────────────────────────────────────────────────"
  echo ""
  echo "1. CACHE PERFORMANCE (ASR-S4-2):"
  echo "   Look at /track/[id] endpoint:"
  echo "   - p95 latency (should be <100ms)"
  echo "   - p99 latency (should be <200ms)"
  echo "   - Request count (verify sufficient load)"
  echo ""
  echo "2. WRITE PERFORMANCE (POST /track):"
  echo "   Look at /track endpoint:"
  echo "   - Response time should be consistent"
  echo "   - Watch for database latency spikes"
  echo ""
  echo "3. THROUGHPUT (requests/s):"
  echo "   - Extract from Requests/s column"
  echo "   - Compare before/after Redis to measure cache impact"
  echo ""
  
else
  echo "[!] WARNING: Results CSV not found"
  echo "    Check Locust output above for errors"
fi

echo ""
echo "Next Steps:"
echo "1. Open results/load_test_stats.csv in spreadsheet application"
echo "2. Create latency trend chart (p95/p99 over time)"
echo "3. Compare with/without Redis enabled for ASR-S4-2"
echo ""

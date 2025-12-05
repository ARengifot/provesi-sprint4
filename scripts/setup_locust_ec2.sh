#!/bin/bash

################################################################################
# EC2 Setup Script for Locust Load Testing
# Installs Python, Locust, and prepares load testing environment
# Idempotent: Safe to run multiple times
#
# Usage: bash setup_locust_ec2.sh
#
# Environment Variables (set before running):
#   - TRACKING_SERVICE_URL: URL to tracking service (e.g., http://tracking-ip:8080)
#   - REPO_URL: Git repository URL (required)
#   - REPO_BRANCH: Git branch (default: main)
################################################################################

set -e

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

# Configuration from environment variables
TRACKING_SERVICE_URL="${TRACKING_SERVICE_URL:-http://localhost:8080}"
REPO_URL="${REPO_URL:-https://github.com/YOUR-ORG/provesi-sprint4.git}"
REPO_BRANCH="${REPO_BRANCH:-main}"
APP_DIR="/opt/locust-testing"
VENV_DIR="/opt/locust-env"
RESULTS_DIR="$APP_DIR/results"

# Print functions
log_info() { echo -e "${BLUE}[ℹ]${NC} $1"; }
log_success() { echo -e "${GREEN}[✓]${NC} $1"; }
log_warn() { echo -e "${YELLOW}[!]${NC} $1"; }
log_error() { echo -e "${RED}[✗]${NC} $1"; }

echo ""
echo -e "${BLUE}╔════════════════════════════════════════════════════════════╗${NC}"
echo -e "${BLUE}║  Locust Load Testing EC2 Setup                             ║${NC}"
echo -e "${BLUE}╚════════════════════════════════════════════════════════════╝${NC}"
echo ""

# Display configuration
log_info "Configuration:"
echo "  TRACKING_SERVICE_URL: $TRACKING_SERVICE_URL"
echo "  REPO_URL:             $REPO_URL"
echo "  REPO_BRANCH:          $REPO_BRANCH"
echo "  APP_DIR:              $APP_DIR"
echo "  VENV_DIR:             $VENV_DIR"
echo "  RESULTS_DIR:          $RESULTS_DIR"
echo ""

# Step 1: Update system
log_info "Step 1/6: Updating system packages..."
if sudo yum update -y &>/dev/null; then
  log_success "System packages updated"
else
  log_error "Failed to update packages"
  exit 1
fi

# Step 2: Install Python and development tools
log_info "Step 2/6: Installing Python and dependencies..."
if command -v python3 &>/dev/null; then
  PYTHON_VERSION=$(python3 --version)
  log_success "Python already installed: $PYTHON_VERSION"
else
  log_info "Installing Python 3 and development tools..."
  sudo yum install -y python3 python3-devel python3-pip &>/dev/null
  log_success "Python installed: $(python3 --version)"
fi

# Verify pip
if ! command -v pip3 &>/dev/null; then
  log_error "pip3 not found"
  exit 1
fi
log_success "pip3 available"

# Step 3: Create virtual environment
log_info "Step 3/6: Setting up Python virtual environment..."
if [ -d "$VENV_DIR" ]; then
  log_warn "Virtual environment already exists, using existing"
else
  log_info "Creating virtual environment at $VENV_DIR..."
  python3 -m venv "$VENV_DIR"
  log_success "Virtual environment created"
fi

# Activate virtual environment
source "$VENV_DIR/bin/activate"
log_success "Virtual environment activated"

# Step 4: Install Locust
log_info "Step 4/6: Installing Locust..."
if python3 -m pip list 2>/dev/null | grep -q locust; then
  LOCUST_VERSION=$(locust --version 2>/dev/null || echo "unknown")
  log_success "Locust already installed: $LOCUST_VERSION"
else
  log_info "Installing Locust via pip..."
  pip install --upgrade pip setuptools wheel &>/dev/null
  pip install locust &>/dev/null
  log_success "Locust installed: $(locust --version)"
fi

# Step 5: Clone repository
log_info "Step 5/6: Setting up repository..."
if [ -d "$APP_DIR" ]; then
  log_warn "Directory $APP_DIR already exists, pulling latest..."
  cd "$APP_DIR"
  git fetch origin &>/dev/null || log_warn "Git fetch failed"
  git checkout "$REPO_BRANCH" &>/dev/null || log_warn "Git checkout failed"
else
  log_info "Cloning repository to $APP_DIR..."
  sudo mkdir -p "$APP_DIR"
  sudo git clone -b "$REPO_BRANCH" "$REPO_URL" "$APP_DIR" 2>&1 | grep -E "(Cloning|done)" || true
  cd "$APP_DIR"
fi

# Navigate to locust directory
if [ ! -d "locust" ]; then
  log_error "locust directory not found in repository"
  exit 1
fi

cd locust
log_success "Repository ready at: $APP_DIR/locust"

# Create results directory
mkdir -p "$RESULTS_DIR"
log_success "Results directory created: $RESULTS_DIR"

# Step 6: Create run script
log_info "Step 6/6: Creating load test launcher script..."

RUN_SCRIPT="$APP_DIR/run_load_test.sh"
sudo tee "$RUN_SCRIPT" > /dev/null << 'SCRIPT_EOF'
#!/bin/bash
# Load test launcher - run with parameters

set -e

# Source virtual environment
VENV_DIR="/opt/locust-env"
source "$VENV_DIR/bin/activate"

# Parameters from command line
HOST="${1:-http://localhost:8080}"
USERS="${2:-100}"
SPAWN_RATE="${3:-10}"
RUN_TIME="${4:-5m}"

echo "Starting Locust load test..."
echo "  Host: $HOST"
echo "  Users: $USERS"
echo "  Spawn rate: $SPAWN_RATE/s"
echo "  Duration: $RUN_TIME"
echo ""

cd /opt/locust-testing/locust

# Run Locust headless with CSV output
locust \
  -f ./locustfile.py \
  --host "$HOST" \
  --users "$USERS" \
  --spawn-rate "$SPAWN_RATE" \
  --run-time "$RUN_TIME" \
  --headless \
  --csv /opt/locust-testing/results/load_test \
  --stop-timeout 60

echo ""
echo "Load test complete. Results saved to /opt/locust-testing/results/"
SCRIPT_EOF

sudo chmod +x "$RUN_SCRIPT"
log_success "Run script created: $RUN_SCRIPT"

# Create convenience symlink
echo ""
echo -e "${GREEN}╔════════════════════════════════════════════════════════════╗${NC}"
echo -e "${GREEN}║  Setup Complete!                                           ║${NC}"
echo -e "${GREEN}╚════════════════════════════════════════════════════════════╝${NC}"
echo ""

echo "Locust Environment Ready:"
echo "  Virtual Env:  $VENV_DIR"
echo "  App Dir:      $APP_DIR/locust"
echo "  Results Dir:  $RESULTS_DIR"
echo "  Run Script:   $RUN_SCRIPT"
echo ""

echo "Quick Start:"
echo "  1. SSH to this instance"
echo "  2. Run load test:"
echo "     bash $RUN_SCRIPT http://tracking-ip:8080 100 10 5m"
echo ""
echo "  3. Check results:"
echo "     cat $RESULTS_DIR/load_test_stats.csv"
echo ""

echo "Advanced Usage:"
echo "  # Custom load test"
echo "  bash $RUN_SCRIPT <TARGET_URL> <USERS> <SPAWN_RATE> <DURATION>"
echo ""
echo "  # Examples:"
echo "  bash $RUN_SCRIPT http://tracking-ip:8080 50 5 2m"
echo "  bash $RUN_SCRIPT http://localhost:8080 200 20 10m"
echo ""

echo "Monitoring:"
echo "  # Watch load test in real-time (web UI)"
echo "  source /opt/locust-env/bin/activate"
echo "  cd /opt/locust-testing/locust"
echo "  locust -f locustfile.py --host http://tracking-ip:8080"
echo "  # Then open http://localhost:8089 in browser"
echo ""

echo "Troubleshooting:"
echo "  • Verify tracking service is accessible: curl http://tracking-ip:8080/health"
echo "  • Check Locust version: source /opt/locust-env/bin/activate && locust --version"
echo "  • View results: tail $RESULTS_DIR/load_test_stats.csv"
echo ""

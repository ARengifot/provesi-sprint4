#!/bin/bash

################################################################################
# EC2 Setup Script for Tracking Service
# Installs Node.js, npm, PM2, and starts the tracking-service
# Idempotent: Safe to run multiple times
# 
# Usage: bash setup_tracking_ec2.sh
# 
# Environment Variables (set before running):
#   - AWS_REGION: AWS region (default: us-east-1)
#   - TRACKING_TABLE: DynamoDB table name (default: tracking)
#   - REDIS_ENDPOINT: Redis endpoint (required)
#   - REDIS_PORT: Redis port (default: 6379)
#   - TRACKING_IP: Bind IP address (default: 0.0.0.0)
#   - PORT: HTTP server port (default: 8080)
#   - REPO_URL: Git repository URL (required)
#   - REPO_BRANCH: Git branch (default: main)
################################################################################

set -e

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Configuration from environment variables
AWS_REGION="${AWS_REGION:-us-east-1}"
TRACKING_TABLE="${TRACKING_TABLE:-tracking}"
REDIS_ENDPOINT="${REDIS_ENDPOINT:-}"
REDIS_PORT="${REDIS_PORT:-6379}"
TRACKING_IP="${TRACKING_IP:-0.0.0.0}"
PORT="${PORT:-8080}"
REPO_URL="${REPO_URL:-https://github.com/YOUR-ORG/provesi-sprint4.git}"
REPO_BRANCH="${REPO_BRANCH:-main}"
APP_DIR="/opt/tracking-service"
NODE_ENV="production"

# Print functions
log_info() { echo -e "${BLUE}[ℹ]${NC} $1"; }
log_success() { echo -e "${GREEN}[✓]${NC} $1"; }
log_warn() { echo -e "${YELLOW}[!]${NC} $1"; }
log_error() { echo -e "${RED}[✗]${NC} $1"; }

echo ""
echo -e "${BLUE}╔════════════════════════════════════════════════════════════╗${NC}"
echo -e "${BLUE}║  Tracking Service EC2 Setup                               ║${NC}"
echo -e "${BLUE}╚════════════════════════════════════════════════════════════╝${NC}"
echo ""

# Validation
if [ -z "$REDIS_ENDPOINT" ]; then
  log_error "REDIS_ENDPOINT environment variable is required"
  exit 1
fi

# Display configuration
log_info "Configuration:"
echo "  AWS_REGION:       $AWS_REGION"
echo "  TRACKING_TABLE:   $TRACKING_TABLE"
echo "  REDIS_ENDPOINT:   $REDIS_ENDPOINT"
echo "  REDIS_PORT:       $REDIS_PORT"
echo "  PORT:             $PORT"
echo "  REPO_URL:         $REPO_URL"
echo "  REPO_BRANCH:      $REPO_BRANCH"
echo "  APP_DIR:          $APP_DIR"
echo ""

# Step 1: Update system
log_info "Step 1/7: Updating system packages..."
if sudo yum update -y &>/dev/null; then
  log_success "System packages updated"
else
  log_error "Failed to update packages"
  exit 1
fi

# Step 2: Install Node.js (idempotent)
log_info "Step 2/7: Checking Node.js installation..."
if command -v node &>/dev/null; then
  NODE_VERSION=$(node --version)
  log_success "Node.js already installed: $NODE_VERSION"
else
  log_info "Installing Node.js v18..."
  curl -sL https://rpm.nodesource.com/setup_18.x | sudo bash - &>/dev/null
  sudo yum install -y nodejs &>/dev/null
  log_success "Node.js installed: $(node --version)"
fi

# Verify npm
if ! command -v npm &>/dev/null; then
  log_error "npm not found after Node.js installation"
  exit 1
fi
log_success "npm available: $(npm --version)"

# Step 3: Install PM2 (idempotent)
log_info "Step 3/7: Checking PM2 installation..."
if sudo npm list -g pm2 &>/dev/null; then
  PM2_VERSION=$(sudo pm2 --version)
  log_success "PM2 already installed: $PM2_VERSION"
else
  log_info "Installing PM2 globally..."
  sudo npm install -g pm2 &>/dev/null
  log_success "PM2 installed: $(sudo pm2 --version)"
fi

# Step 4: Clone or update repository
log_info "Step 4/7: Setting up repository..."
if [ -d "$APP_DIR" ]; then
  log_warn "Directory $APP_DIR already exists, pulling latest changes..."
  cd "$APP_DIR"
  sudo git fetch origin &>/dev/null || log_warn "Git fetch failed"
  sudo git checkout "$REPO_BRANCH" &>/dev/null || log_warn "Git checkout failed"
else
  log_info "Cloning repository to $APP_DIR..."
  sudo mkdir -p "$APP_DIR"
  sudo git clone -b "$REPO_BRANCH" "$REPO_URL" "$APP_DIR" 2>&1 | grep -E "(Cloning|done)" || true
  cd "$APP_DIR"
fi

# Navigate to tracking-service directory
if [ ! -d "tracking-service" ]; then
  log_error "tracking-service directory not found in repository"
  exit 1
fi

cd tracking-service
log_success "Repository ready at: $APP_DIR/tracking-service"

# Step 5: Install dependencies
log_info "Step 5/7: Installing npm dependencies..."
sudo npm install --production 2>&1 | tail -3 || log_warn "npm install warnings (non-critical)"
if [ -d "node_modules" ]; then
  log_success "Dependencies installed"
else
  log_error "node_modules directory not created"
  exit 1
fi

# Step 6: Configure environment variables
log_info "Step 6/7: Configuring environment variables..."
ENV_FILE="$(pwd)/.env"

# Create/update .env file with proper permissions
sudo tee "$ENV_FILE" > /dev/null << EOF
# Tracking Service Environment Variables
NODE_ENV=$NODE_ENV
AWS_REGION=$AWS_REGION
TRACKING_TABLE=$TRACKING_TABLE
REDIS_ENDPOINT=$REDIS_ENDPOINT
REDIS_PORT=$REDIS_PORT
PORT=$PORT
EOF

sudo chown nobody:nobody "$ENV_FILE"
sudo chmod 600 "$ENV_FILE"
log_success "Environment file created: $ENV_FILE"

# Display env vars (without sensitive values)
log_info "Environment variables configured:"
grep -E "^[A-Z_]+" "$ENV_FILE" | sed 's/=.*/= ✓/' || true

# Step 7: Start service with PM2
log_info "Step 7/7: Starting tracking service with PM2..."

# Stop existing instance if running
sudo pm2 delete tracking-service 2>/dev/null || true

# Start with PM2 (2 instances for better performance)
sudo pm2 start server.js \
  --name "tracking-service" \
  --instances 2 \
  --exec-mode cluster \
  --env-file "$ENV_FILE" \
  2>&1 | grep -E "(online|started|error)" || true

# Save PM2 configuration
sudo pm2 save &>/dev/null

# Setup PM2 as systemd service (run on reboot)
if [ ! -f "/etc/systemd/system/pm2.service" ]; then
  log_info "Setting up PM2 as systemd service..."
  sudo pm2 startup systemd -u root --hp /root &>/dev/null
  log_success "PM2 systemd service enabled"
fi

# Wait for service to start
sleep 2

# Step 8: Verify service is running
log_info "Verifying service startup..."
if sudo pm2 list | grep -q "tracking-service.*online"; then
  log_success "Tracking service is running"
  
  # Try health check
  if curl -s http://localhost:$PORT/health | grep -q "ok"; then
    log_success "Health check passed: http://localhost:$PORT/health"
  else
    log_warn "Health check unreachable (may need IAM/network config)"
  fi
else
  log_error "Tracking service failed to start"
  log_info "Check logs with: sudo pm2 logs tracking-service"
  exit 1
fi

echo ""
echo -e "${GREEN}╔════════════════════════════════════════════════════════════╗${NC}"
echo -e "${GREEN}║  Setup Complete!                                           ║${NC}"
echo -e "${GREEN}╚════════════════════════════════════════════════════════════╝${NC}"
echo ""

echo "Service Information:"
echo "  Status:      $(sudo pm2 status tracking-service | grep -oP 'online' || echo 'running')"
echo "  Endpoint:    http://localhost:$PORT"
echo "  Health:      http://localhost:$PORT/health"
echo "  Logs:        sudo pm2 logs tracking-service"
echo "  Restart:     sudo pm2 restart tracking-service"
echo "  Stop:        sudo pm2 stop tracking-service"
echo ""

echo "Next Steps:"
echo "  1. Verify connectivity to DynamoDB table: $TRACKING_TABLE"
echo "  2. Verify Redis endpoint: $REDIS_ENDPOINT:$REDIS_PORT"
echo "  3. Test GET endpoint: curl http://localhost:$PORT/track/T1"
echo "  4. Test POST endpoint with sample data"
echo "  5. Monitor logs: sudo pm2 logs tracking-service -f"
echo ""

echo "Environment configured:"
echo "  AWS_REGION=$AWS_REGION"
echo "  REDIS_ENDPOINT=$REDIS_ENDPOINT"
echo "  REDIS_PORT=$REDIS_PORT"
echo "  PORT=$PORT"
echo ""

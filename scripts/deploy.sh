#!/bin/bash
# scripts/deploy.sh
# Runs ON EC2 – triggered by GitHub Actions via SSH

set -e   # stop on any error

APP_DIR="/var/www/my-node-app"
DEPLOY_DIR="/home/$(whoami)/deployments"
TIMESTAMP=$(date +%Y%m%d_%H%M%S)

echo "=============================="
echo "[DEPLOY] Starting: $TIMESTAMP"
echo "=============================="

# 1. Create app directory if it doesn't exist
mkdir -p $APP_DIR

# 2. Backup current version
if [ -d "$APP_DIR/current" ]; then
  echo "[DEPLOY] Backing up current version..."
  cp -r $APP_DIR/current $APP_DIR/backup_$TIMESTAMP
fi

# 3. Extract new deployment
echo "[DEPLOY] Extracting new files..."
mkdir -p $APP_DIR/current
tar -xzf $DEPLOY_DIR/deployment.tar.gz -C $APP_DIR/current

# 4. Install production dependencies only
echo "[DEPLOY] Installing dependencies..."
cd $APP_DIR/current
npm install --omit=dev

# 5. Restart with PM2
echo "[DEPLOY] Restarting app..."
pm2 delete my-node-app 2>/dev/null || true
pm2 start ecosystem.config.js --env production
pm2 save

# 6. Keep only last 3 backups
echo "[DEPLOY] Cleaning old backups..."
cd $APP_DIR
ls -dt backup_* 2>/dev/null | tail -n +4 | xargs rm -rf

echo "[DEPLOY] ✅ Deployment complete! App is live."

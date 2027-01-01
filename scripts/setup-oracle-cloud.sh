#!/usr/bin/env bash
# setup-oracle-cloud.sh
# Oracle Cloud IaaS (OCI) bootstrap for career-ops 24/7 deployment.
#
# Run on a fresh Ubuntu 22.04/24.04 instance (OCI Always Free ARM or AMD).
# Assumes you have SSH access as the ubuntu user.
#
# Usage:
#   chmod +x setup-oracle-cloud.sh
#   sudo ./setup-oracle-cloud.sh [--repo-url URL] [--data-dir /path]
#
set -euo pipefail

REPO_URL="${REPO_URL:-https://github.com/AmitKr9958/A_carreerops.git}"
DATA_DIR="${DATA_DIR:-/home/ubuntu/careerops-data}"
INSTALL_DIR="${INSTALL_DIR:-/home/ubuntu/careerops}"
NODE_MAJOR="22"

while [[ $# -gt 0 ]]; do
  case "$1" in
    --repo-url) REPO_URL="$2"; shift 2 ;;
    --data-dir) DATA_DIR="$2"; shift 2 ;;
    --install-dir) INSTALL_DIR="$2"; shift 2 ;;
    *) echo "Unknown arg: $1"; exit 1 ;;
  esac
done

log() { echo "[careerops-setup] $*"; }

log "Updating system packages..."
sudo apt-get update -y
sudo apt-get upgrade -y

log "Installing base dependencies..."
sudo apt-get install -y git curl build-essential python3

log "Installing Node.js ${NODE_MAJOR}..."
curl -fsSL "https://deb.nodesource.com/setup_${NODE_MAJOR}.x" | sudo -E bash -
sudo apt-get install -y nodejs

log "Node version: $(node --version), npm: $(npm --version)"

log "Creating data directory at ${DATA_DIR}..."
mkdir -p "${DATA_DIR}"
sudo chown -R ubuntu:ubuntu "${DATA_DIR}"

log "Cloning career-ops repo..."
if [[ -d "${INSTALL_DIR}/.git" ]]; then
  log "Repo already exists, pulling latest..."
  cd "${INSTALL_DIR}"
  git pull --ff-only
else
  git clone "${REPO_URL}" "${INSTALL_DIR}"
fi
sudo chown -R ubuntu:ubuntu "${INSTALL_DIR}"

cd "${INSTALL_DIR}"

log "Installing root dependencies..."
npm ci --production=false

log "Installing web dependencies..."
npm --prefix web ci

log "Setting up data root..."
# Create the .career-ops-data marker so career-ops resolves the data root.
mkdir -p "${DATA_DIR}/data"
echo "${DATA_DIR}" > "${INSTALL_DIR}/.career-ops-data"
# Also set env var in profile
cat >> /home/ubuntu/.bashrc <<EOF

# career-ops data root
export CAREER_OPS_DATA_DIR="${DATA_DIR}"
EOF

log "Setting up environment file..."
if [[ ! -f "${INSTALL_DIR}/.env" ]]; then
  cp "${INSTALL_DIR}/.env.example" "${INSTALL_DIR}/.env"
  echo "Created .env from template. Please edit ${INSTALL_DIR}/.env to add your API keys."
fi

log "Setting up systemd service for career-ops dashboard..."
sudo tee /etc/systemd/system/careerops-dashboard.service > /dev/null <<EOF
[Unit]
Description=Career-ops Web Dashboard
After=network.target

[Service]
Type=simple
User=ubuntu
WorkingDirectory=${INSTALL_DIR}
Environment="CAREER_OPS_DATA_DIR=${DATA_DIR}"
Environment="CAREER_OPS_WEB_ALLOWED_HOSTS=0.0.0.0"
ExecStart=/usr/bin/node ${INSTALL_DIR}/scripts/ui-server.mjs --port 3000 --host 0.0.0.0
Restart=always
RestartSec=10

[Install]
WantedBy=multi-user.target
EOF

sudo systemctl daemon-reload
sudo systemctl enable careerops-dashboard.service

log "Setting up cron jobs for automated job scanning..."
NODE_BIN="$(command -v node)"

# Daily scan wrapper (portal + ATS light scan)
cat > "${INSTALL_DIR}/scripts/scan-cron.sh" <<EOF
#!/usr/bin/env bash
set -euo pipefail
cd ${INSTALL_DIR}
export CAREER_OPS_DATA_DIR=${DATA_DIR}
export CAREER_OPS_ROOT=${INSTALL_DIR}
${NODE_BIN} scan.mjs >> ${DATA_DIR}/scan.log 2>&1
EOF
chmod +x "${INSTALL_DIR}/scripts/scan-cron.sh"

# Weekly full ATS scan wrapper (Sundays 02:00 IST = Sat 20:30 UTC)
cat > "${INSTALL_DIR}/scripts/scan-full-cron.sh" <<EOF
#!/usr/bin/env bash
set -euo pipefail
cd ${INSTALL_DIR}
export CAREER_OPS_DATA_DIR=${DATA_DIR}
export CAREER_OPS_ROOT=${INSTALL_DIR}
${NODE_BIN} scan-ats-full.mjs >> ${DATA_DIR}/scan-full.log 2>&1
EOF
chmod +x "${INSTALL_DIR}/scripts/scan-full-cron.sh"

# Log rotation
sudo tee /etc/logrotate.d/careerops > /dev/null <<EOF
${DATA_DIR}/*.log {
  weekly
  rotate 4
  compress
  missingok
  notifempty
}
EOF

# Cron entries: daily 6 AM IST (00:30 UTC), weekly full scan Sun 2 AM IST (Sat 20:30 UTC)
(crontab -l 2>/dev/null | grep -v 'scan-cron.sh\|scan-full-cron.sh' || true
 echo "30 0 * * * ${INSTALL_DIR}/scripts/scan-cron.sh"
 echo "30 20 * * 6 ${INSTALL_DIR}/scripts/scan-full-cron.sh"
) | crontab -

log "Cron installed: daily scan 6 AM IST, weekly full scan Sun 2 AM IST"

log "Installing Chromium for Playwright..."
cd "${INSTALL_DIR}"
npx playwright install chromium || true

log ""
log "Setup complete!"
log "Next steps:"
log "  1. Edit ${INSTALL_DIR}/.env to add API keys"
log "  2. Start dashboard: sudo systemctl start careerops-dashboard"
log "  3. Open port 3000 in OCI security list (Console -> Networking -> Security Lists)"
log "  4. Set up cv.md and config/profile.yml in ${DATA_DIR}"
log "  5. Verify cron: crontab -l"
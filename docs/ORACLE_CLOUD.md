# Running career-ops on Oracle Cloud IaaS (24/7)

Oracle Cloud's Always Free tier provides a perpetual ARM or AMD VM that can run career-ops unattended. This doc covers provisioning, deployment, and keeping scans running on a schedule.

## 1. Provision the VM

1. Sign in to Oracle Cloud Console -> Compute -> Instances -> Create Instance.
2. Shape: `VM.Standard.A1.Flex` (ARM, Always Free) with 2 OCPUs / 12 GB RAM, or `VM.Standard.E2.1.Micro` (AMD, Always Free).
3. Image: Ubuntu 22.04 (or 24.04) aarch64 (ARM) or x86_64.
4. Add your SSH public key. Note the public IP.
5. Security list: open TCP 3000 (dashboard) and 22 (SSH).

## 2. Bootstrap

SSH in and run the provided script:

```bash
git clone https://github.com/AmitKr9958/A_carreerops.git
cd A_carreerops
chmod +x scripts/setup-oracle-cloud.sh
sudo ./scripts/setup-oracle-cloud.sh
```

Optional flags: `--repo-url`, `--data-dir`, `--install-dir`.

The script installs Node 22, clones the repo, runs `npm ci`, creates a systemd dashboard service, installs cron entries, and sets up log rotation.

## 3. Personalize data

The data root defaults to `/home/ubuntu/careerops-data`. Populate it:

```bash
export CAREER_OPS_DATA_DIR=/home/ubuntu/careerops-data
cd /home/ubuntu/careerops
cp -r data/templates /home/ubuntu/careerops-data/ 2>/dev/null || true
# Add your cv.md, config/profile.yml, portals.yml (copy from the repo or your backup)
```

Edit `/home/ubuntu/careerops/.env` to add API keys (OpenAI/Anthropic/OpenRouter depending on your runner).

## 4. Start the dashboard

```bash
sudo systemctl start careerops-dashboard
sudo systemctl status careerops-dashboard
```

Open `http://<VM_PUBLIC_IP>:3000`.

## 5. Verify cron

```bash
crontab -l
tail -f /home/ubuntu/careerops-data/scan.log
```

Default schedule: daily portal scan at 06:00 IST, full ATS scan Sundays 02:00 IST.

## 6. Update

```bash
cd /home/ubuntu/careerops
git pull --ff-only
npm ci
npm --prefix web ci
sudo systemctl restart careerops-dashboard
```

## Troubleshooting

- Node not found in cron: the script captures `$(command -v node)` at install time; re-run the script after upgrading Node.
- Playwright browsers missing: run `npx playwright install chromium` inside the install dir.
- Dashboard unreachable: check OCI security list allows TCP 3000 and `CAREER_OPS_WEB_ALLOWED_HOSTS=0.0.0.0`.
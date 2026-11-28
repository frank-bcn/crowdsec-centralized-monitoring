#!/usr/bin/env bash
set -euo pipefail

echo "=== CrowdSec & Bouncer Status ==="
systemctl is-active crowdsec || true
systemctl is-active crowdsec-firewall-bouncer || true

echo "=== Registered Bouncers ==="
cscli bouncers list || true

echo "=== Active Decisions ==="
cscli decisions list --origin crowdsec || true

echo "=== ipset & iptables ==="
ipset list -n 2>/dev/null | grep -i crowdsec || true
iptables -L INPUT -n --line-numbers 2>/dev/null | grep -i crowdsec || true

echo "=== Remote Auth Logs ==="
ls -la /var/log/remote/ 2>/dev/null || echo "No /var/log/remote directory"

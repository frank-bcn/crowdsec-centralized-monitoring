#!/usr/bin/env bash
set -euo pipefail

: "${TELEGRAM_BOT_TOKEN:?TELEGRAM_BOT_TOKEN fehlt}"
: "${TELEGRAM_CHAT_ID:?TELEGRAM_CHAT_ID fehlt}"

NOW_FMT="$(date '+%Y-%m-%d - %H:%M')"
TODAY_DATE="$(date '+%Y-%m-%d')"

SSH_OK="$(journalctl -u ssh --since "${TODAY_DATE} 00:00:00" --no-pager 2>/dev/null | grep -cE "Accepted " || true)"
SSH_FAIL="$(journalctl -u ssh --since "${TODAY_DATE} 00:00:00" --no-pager 2>/dev/null | grep -cE "Failed password|Invalid user" || true)"

SUDO_CMD="$(journalctl --since "${TODAY_DATE} 00:00:00" --no-pager 2>/dev/null | grep -c "sudo:.*COMMAND=" || true)"
SUDO_FAIL="$(journalctl --since "${TODAY_DATE} 00:00:00" --no-pager 2>/dev/null | grep -cE "sudo:.*authentication failure|incorrect password" || true)"

UFW_BLOCK="$(journalctl -k --since "${TODAY_DATE} 00:00:00" --no-pager 2>/dev/null | grep -E "UFW BLOCK" | grep -vE "DST=224\.|DST=239\.|DST=255\.255\.255\.255" | wc -l || true)"

CS_ALERTS="0"
if command -v cscli >/dev/null 2>&1; then
  CS_ALERTS="$(sudo cscli alerts list --since 24h -o json 2>/dev/null | grep -c '"scenario"' || true)"
fi

AUTH_KEYS_CHG="$(find /home /root -name "authorized_keys" -mtime -1 2>/dev/null | wc -l || true)"
CRON_CHG="$(find /etc/cron* /var/spool/cron -mtime -1 2>/dev/null | wc -l || true)"
NEW_USERS="$(awk -F: '$3 >= 1000 && $1 != "nobody" {print $1}' /etc/passwd | wc -l || true)"
SYSTEMD_CHG="$(find /etc/systemd/system -type f -mtime -1 2>/dev/null | wc -l || true)"
SUID_CHG="$(find /usr/bin /usr/sbin /bin /sbin \( -perm -4000 -o -perm -2000 \) -mtime -1 2>/dev/null | wc -l || true)"

REPORT="Daily Security Report (${NOW_FMT})

SSH-Loginversuche
- Geklappt: ${SSH_OK}
- Gescheitert: ${SSH_FAIL}

Privilegien (sudo)
- Befehle ausgefuehrt: ${SUDO_CMD}
- Fehlgeschlagene Versuche: ${SUDO_FAIL}

Firewall & CrowdSec
- UFW-Blocks (ohne Multicast): ${UFW_BLOCK}
- CrowdSec-Alerts (24h): ${CS_ALERTS}

Angreifer-Spuren (heute)
- SSH-Keys / authorized_keys: ${AUTH_KEYS_CHG}
- Cron-Aenderungen: ${CRON_CHG}
- Benutzer (>=1000): ${NEW_USERS}
- Systemd-Units (heute): ${SYSTEMD_CHG} | SUID/SGID (24h): ${SUID_CHG}"

printf '%s\n\n' "$REPORT"
curl -sS -X POST "https://api.telegram.org/bot${TELEGRAM_BOT_TOKEN}/sendMessage" \
  -d "chat_id=${TELEGRAM_CHAT_ID}" \
  --data-urlencode "text=${REPORT}" >/dev/null

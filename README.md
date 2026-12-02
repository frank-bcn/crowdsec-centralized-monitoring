# Zentralisierte Sicherheitsüberwachung & Automatisches Blockieren – Projekt 02

Aufbauend auf **Projekt 01 (KVM Hardening)** liegt der Fokus dieses Praxisprojekts auf der zentralen Sammlung von Authentifizierungs-Logs, der automatisierten Abwehr mit **CrowdSec**, dem Whitelisting von LAN- und VPN-Netzen sowie den praktischen Möglichkeiten und Grenzen von Scan-Erkennung und Alarmierung.

---

## 🎯 Projektübersicht

Ziel von Projekt 02 ist der Schritt von der isolierten Einzelhost-Härtung hin zu einer zentralisierten Erkennungs- und Abwehrstruktur für eine selbstgehostete KVM-/VM-Umgebung – ohne auf jedem einzelnen Zielknoten oder Endgerät einen vollständigen Agenten installieren zu müssen.

Das Projekt umfasst:
- Zentrale Weiterleitung von `auth.log`- / SSH-Logs über `rsyslog` an eine dedizierte Collector-VM
- Auswertung von CrowdSec-Szenarien und automatisches Blockieren über `crowdsec-firewall-bouncer-iptables` (`ipset` + `iptables`)
- Whitelisting lokaler LAN- und Overlay-VPN-Netze zur Vermeidung von Fehlalarmen oder Aussperrungen
- Analyse von tieferer Scan-Erkennung, Benachrichtigungen (z. B. Telegram) sowie den architektonischen Grenzen auf Host-, Router- und Endgeräte-Ebene

---

## 🖥️ Umgebung

| Komponente | Technologie |
| :--- | :--- |
| **Hypervisor-Host** | KVM / QEMU / `libvirt` auf Ubuntu Server 24.04 LTS |
| **Virtuelle Maschinen** | Collector-VM (CrowdSec), VPN-VM, App-/Service-VMs |
| **Log-Aggregation** | `rsyslog` (Remote-Weiterleitung über `UDP/514`) |
| **Erkennung & Abwehr** | CrowdSec + `crowdsec-firewall-bouncer-iptables` (`ipset` / `iptables`) |
| **Host-Firewall** | `UFW` |
| **Versionsverwaltung** | Git / GitHub |

---

## 🔐 Umgesetzte Arbeiten

- **Zentrale Log-Weiterleitung (`rsyslog`):** Weiterleitung von SSH-/Authentifizierungs-Logs vom KVM-Host und den VMs an eine zentrale Collector-VM (`UDP/514`) und Ablage nach Quell-IP unter `/var/log/remote/<SOURCE_IP>/auth.log`.
- **Firewall-Bouncer aktiviert:** Installation und Verifikation von `crowdsec-firewall-bouncer-iptables` (`ipset`-Liste + `CROWDSEC_CHAIN` in `iptables INPUT`), um bösartige IPs automatisch zu verwerfen.
- **LAN- & VPN-Whitelisting:** Prüfung der Standard-Whitelists für private IPv4-Bereiche (`crowdsecurity/whitelists`) sowie Ergänzung einer eigenen lokalen Whitelist-Datei für das Overlay-VPN-Subnetz (`<VPN_SUBNET>`).
- **Port- & Dienstprüfung:** Kontrolle lauschender Sockets (`ss -tulpn`), der `UFW`-Regeln sowie der Systemressourcen (`uptime`, `df -h`).
- **Analyse von Scan-Erkennung & Alarmierung:** Untersuchung, wie tiefere Scan-Erkennung und Telegram-Alerts funktionieren, warum ein Host-Bouncer immer nur den eigenen Netzwerk-Stack schützt und welche Besonderheiten bei Mobilgeräten (Tablets/Smartphones) im Heimnetz gelten.

---

## 🛠️ Verwendete Tools

- Ubuntu Server 24.04 LTS
- `rsyslog`
- CrowdSec (`cscli`, Parser, Szenarien, Whitelists)
- `crowdsec-firewall-bouncer-iptables`, `ipset`, `iptables`, `UFW`
- `ss`, `systemctl`, `journalctl`
- ShellCheck
- Git & GitHub / GitHub Actions

---

## 📚 Erkenntnisse & Lernergebnisse

- Wie eine zentrale Log-Sammlung die Überwachung über mehrere VMs und Hosts hinweg vereinfacht.
- Der Unterschied zwischen reiner **Erkennung** von Angriffen in CrowdSec und der aktiven **Durchsetzung** von Sperren über einen Firewall-Bouncer.
- Warum Firewall-Bouncer an den jeweiligen Host bzw. dessen Netzwerk-Stack gebunden sind, sofern sie nicht zusätzlich auf weiteren Hosts oder einer geeigneten zentralen Firewall/Router-Ebene eingesetzt werden.
- Wie eigene Whitelists über separate lokale YAML-Dateien gepflegt werden, damit sie bei Hub-Updates erhalten bleiben.
- Praktische Abwägungen bei Benachrichtigungen (Vermeidung von Scan-Rauschen, Fokus auf relevante Muster) sowie bei der Überwachung mobiler Endgeräte (DNS-/Netzwerk-Sichtbarkeit vs. verschlüsselter Traffic und MAC-Randomisierung).

---

## 📂 Repository-Struktur

```text
crowdsec-centralized-monitoring/
├── .github/
│   └── workflows/
│       └── shellcheck.yml
├── .gitignore
├── 10-remote-auth.conf.example
├── 60-forward-auth.conf.example
├── crowdsec-check.sh
├── local-vpn-whitelist.yaml.example
└── README.md

---

## Täglicher Security-Report & Log-Rotation

- **Ablauf:** Tägliche Ausführung um `10:00 Uhr` (`Europe/Berlin`) über `/etc/cron.d/daily-security-report` (ohne doppelte Jobs).
- **Datenschutz:** Auswertung ohne PII, IPs oder Router-Daten mit Ausgabe in `/var/log/daily-security-report.log` und `logrotate` (`su root adm`, wöchentlich, `rotate 8`, `notifempty`).

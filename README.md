# Wazuh PoC - Block a Malicious IP (Commands)

## Description
  This project involves the deployment of a Wazuh SIEM server to monitor and protect a web application hosted on an Apache server. A Wazuh agent will be installed on the Apache server to collect logs, detect anomalies, and forward security events to the SIEM. As part of the proof of concept (POC), the setup will be tested by simulating malicious activity from a specific IP address. The system will be validated by demonstrating automatic detection and blocking of the malicious IP, showcasing Wazuh’s intrusion detection and prevention capabilities.

This repository contains a single `commands.bash` file that collects the exact shell commands needed to perform the Wazuh Proof-of-Concept described in the Wazuh documentation: **Blocking a known malicious actor (IP reputation + Active Response)**. The commands are grouped by role/host so you can copy & paste them into the appropriate machine's terminal.

Source: Wazuh Documentation — Blocking a known malicious actor (IP reputation + Active Response). :contentReference[oaicite:3]{index=3}

## Files
- `commands.txt` — copy/paste command list for:
  - Ubuntu web server (install Apache, configure Wazuh agent log collection)
  - Wazuh server (download reputation feed, convert to CDB, add rule, add active response)
  - Attacker host (curl test to trigger / validate the block)

## Quick usage
1. Edit `commands.txt` and replace the placeholders:
   - `<ATTACKER_IP>` — the IP address to mark as malicious (attacker).
   - `<UBUNTU_WEB_IP>` — the Ubuntu web server IP (victim).
2. On each host, copy & paste only the section relevant to that host.
3. Verify services and logs:
   - Apache: `sudo systemctl status apache2`
   - Wazuh agent: `sudo systemctl status wazuh-agent`
   - Wazuh manager: `sudo systemctl status wazuh-manager`
   - Alerts: `sudo tail -n 200 /var/ossec/logs/alerts/alerts.log`

## Important notes
- These commands assume Wazuh manager and agent are already installed and the agent is enrolled. If you need full installation steps, use Wazuh’s install guides (not included here). :contentReference[oaicite:4]{index=4}
- Backups of edited files are created automatically by the commands (`*.bak.<timestamp>`). Review backups before rolling back.
- Active Response behavior depends on the configured `command` (example uses `firewall-drop`) and `timeout` (example uses `60` seconds). Confirm the correct active-response script exists on your manager/agents.
- The IP reputation list and conversion script are downloaded from public sources (FireHOL / Wazuh resources). Validate sources per your security policy. :contentReference[oaicite:5]{index=5}

## Reference
- Wazuh Documentation — Blocking a known malicious actor (IP reputation + Active Response). :contentReference[oaicite:6]{index=6}

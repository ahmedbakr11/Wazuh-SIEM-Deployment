# =========================
# Wazuh PoC - Commands file
# Hosts: WAZUH_SERVER, UBUNTU_WEB, ATTACKER
# Edit the placeholder IPs and run commands on the appropriate host.
# Backup files before editing and run as root (use sudo where needed).
# Source: Wazuh docs - Blocking a known malicious actor (IP reputation + Active Response). :contentReference[oaicite:1]{index=1}
# =========================

# -------------------------
# UBUNTU_WEB (Ubuntu web server with Wazuh agent)
# -------------------------
# Update package index and install Apache
sudo apt update
sudo DEBIAN_FRONTEND=noninteractive apt install -y apache2

# (Optional) If UFW is present, allow Apache
if command -v ufw >/dev/null 2>&1; then
  sudo ufw allow 'Apache'
fi

# Enable and start Apache
sudo systemctl enable --now apache2
sudo systemctl status --no-pager apache2

# Quick test (replace <UBUNTU_WEB_IP> with the web server IP if running remotely)
curl -I http://127.0.0.1
# or
curl -I http://<UBUNTU_WEB_IP>

# Backup agent configuration and add a localfile entry for Apache access log
sudo cp -a /var/ossec/etc/ossec.conf /var/ossec/etc/ossec.conf.bak.$(date +%s)

# Append the localfile entry (safe append) — use sudo tee to ensure permissions
cat <<'XML' | sudo tee -a /var/ossec/etc/ossec.conf >/dev/null
  <localfile>
    <log_format>syslog</log_format>
    <location>/var/log/apache2/access.log</location>
  </localfile>
XML

# Restart the Wazuh agent to apply changes
sudo systemctl restart wazuh-agent
sudo systemctl status --no-pager wazuh-agent

# -------------------------
# WAZUH_SERVER (Wazuh manager / server)
# -------------------------
# Create lists dir if needed
sudo mkdir -p /var/ossec/etc/lists
cd /var/ossec/etc/lists

# Download AlienVault reputation ipset list (FireHOL source used in the doc)
sudo wget -O /var/ossec/etc/lists/alienvault_reputation.ipset \
  https://iplists.firehol.org/files/alienvault_reputation.ipset

# Append your attacker IP to the list (replace <ATTACKER_IP>)
echo "<ATTACKER_IP>" | sudo tee -a /var/ossec/etc/lists/alienvault_reputation.ipset

# Download the conversion script (Wazuh-provided path used in the doc)
sudo wget -O /tmp/iplist-to-cdblist.py https://wazuh.com/resources/iplist-to-cdblist.py

# Convert the ipset to CDB list (creates files with prefix /var/ossec/etc/lists/blacklist-alienvault*)
# Prefer Wazuh embedded python if present, otherwise use system python3
if [ -x /var/ossec/framework/python/bin/python3 ]; then
  sudo /var/ossec/framework/python/bin/python3 /tmp/iplist-to-cdblist.py \
    /var/ossec/etc/lists/alienvault_reputation.ipset /var/ossec/etc/lists/blacklist-alienvault
else
  sudo python3 /tmp/iplist-to-cdblist.py \
    /var/ossec/etc/lists/alienvault_reputation.ipset /var/ossec/etc/lists/blacklist-alienvault
fi

# Backup local_rules.xml and append custom rule group (rule id 100100)
sudo cp -a /var/ossec/etc/rules/local_rules.xml /var/ossec/etc/rules/local_rules.xml.bak.$(date +%s)

cat <<'XML' | sudo tee -a /var/ossec/etc/rules/local_rules.xml >/dev/null
<group name="attack,">
  <rule id="100100" level="10">
    <if_group>web|attack|attacks</if_group>
    <list field="srcip" lookup="address_match_key">etc/lists/blacklist-alienvault</list>
    <description>IP address found in AlienVault reputation database.</description>
  </rule>
</group>
XML

# Backup ossec.conf and ensure the new CDB list is referenced in <ruleset>
sudo cp -a /var/ossec/etc/ossec.conf /var/ossec/etc/ossec.conf.bak.$(date +%s)

# If a <ruleset> block exists, add a <list> entry inside it; if not, append a minimal ruleset
# This one-liner appends the list if not already present.
grep -q 'etc/lists/blacklist-alienvault' /var/ossec/etc/ossec.conf || sudo sed -i '/<ruleset>/a\    <list>etc/lists/blacklist-alienvault</list>' /var/ossec/etc/ossec.conf

# Add Active Response configuration for rule id 100100 using firewall-drop
# (append only if not present)
grep -q '<command>firewall-drop</command>' /var/ossec/etc/ossec.conf || cat <<'XML' | sudo tee -a /var/ossec/etc/ossec.conf >/dev/null
  <active-response>
    <disabled>no</disabled>
    <command>firewall-drop</command>
    <location>local</location>
    <rules_id>100100</rules_id>
    <timeout>60</timeout>
  </active-response>
XML

# Restart Wazuh manager to load updated lists, rules and active response
sudo systemctl restart wazuh-manager
sudo systemctl status --no-pager wazuh-manager

# -------------------------
# ATTACKER (emulate traffic from attacker host)
# -------------------------
# From the attacker machine run a request to the webserver. Replace <UBUNTU_WEB_IP>.
curl -v http://<UBUNTU_WEB_IP>/

# Repeat the curl within the Active Response timeout window (default 60s) to verify it gets dropped:
# e.g., run the following repeatedly and observe failures after the first call when active response triggers
for i in 1 2 3 4 5; do curl -sS -m 5 http://<UBUNTU_WEB_IP>/ || echo "request $i failed"; sleep 2; done

# -------------------------
# OPTIONAL: Check alerts in Wazuh manager (CLI) - sample commands
# # View recent alerts (manager alerts.log)
sudo tail -n 200 /var/ossec/logs/alerts/alerts.log

# # Search alerts for rule id 100100
sudo grep -R "100100" /var/ossec/logs/alerts/alerts.log || true

# -------------------------
# NOTES / SAFETY
# - Replace <ATTACKER_IP> and <UBUNTU_WEB_IP> with real IP addresses before copying commands.
# - The commands append config entries; backups are created with timestamps.
# - The conversion script and IP list are downloaded from public sources referenced in the Wazuh guide. Verify integrity if required.
# - For Windows endpoints or other OS-specific active-response scripts see the Wazuh doc. :contentReference[oaicite:2]{index=2}
# =========================

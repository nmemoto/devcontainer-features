#!/bin/bash

set -e

source dev-container-features-test-lib

echo -e "Testing firewall feature build phase only...\n"

# Test that all required files were created during build
check "firewall-setup script exists" test -f /usr/local/bin/firewall-setup
check "firewall-setup script is executable" test -x /usr/local/bin/firewall-setup

check "firewall management script exists" test -f /usr/local/bin/firewall
check "firewall management script is executable" test -x /usr/local/bin/firewall

check "DNS refresh script exists" test -f /usr/local/bin/firewall-dns-refresh
check "DNS refresh script is executable" test -x /usr/local/bin/firewall-dns-refresh

check "auto-setup script exists" test -f /usr/local/bin/firewall-auto-setup
check "auto-setup script is executable" test -x /usr/local/bin/firewall-auto-setup

check "firewall configuration exists" test -f /etc/firewall.conf
check "cron job file exists" test -f /etc/cron.d/firewall-dns-refresh
check "DNS refresh log file exists" test -f /var/log/firewall-dns-refresh.log

# Test configuration content
check "configuration has allowed domains" grep -q "ALLOWED_DOMAINS=" /etc/firewall.conf
check "cron job has correct schedule" grep -q "0 \*/6 \* \* \*" /etc/cron.d/firewall-dns-refresh

# Test required packages
check "iptables package installed" command -v iptables
check "ipset package installed" command -v ipset  
check "dig package installed" command -v dig
check "curl package installed" command -v curl

# Test script syntax
check "firewall-setup has valid bash syntax" bash -n /usr/local/bin/firewall-setup
check "firewall has valid bash syntax" bash -n /usr/local/bin/firewall
check "firewall-dns-refresh has valid bash syntax" bash -n /usr/local/bin/firewall-dns-refresh
check "firewall-auto-setup has valid bash syntax" bash -n /usr/local/bin/firewall-auto-setup

echo -e "\n✅ Build phase tests completed successfully!"
echo "Note: Runtime iptables tests require 'privileged: true' in devcontainer.json"
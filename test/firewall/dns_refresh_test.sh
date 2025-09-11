#!/bin/bash

set -e

source dev-container-features-test-lib

# The 'check' command comes from the dev-container-features-test-lib. Syntax is...
# check <LABEL> <cmd>

echo -e "Testing DNS refresh functionality...\n"

# Ensure firewall is properly set up before testing DNS refresh
check "firewall setup script available" which firewall-setup
check "running firewall setup" sudo firewall-setup >/dev/null 2>&1

check "DNS refresh script exists" test -f /usr/local/bin/firewall-dns-refresh
check "DNS refresh script is executable" test -x /usr/local/bin/firewall-dns-refresh

echo -e "\n🔄 Testing firewall management script"

check "firewall command exists" test -f /usr/local/bin/firewall
check "firewall command is executable" test -x /usr/local/bin/firewall
check "firewall refresh command works" firewall refresh

echo -e "\n🔄 Testing DNS refresh execution"

# Get initial ipset count
initial_count=$(ipset list allowed_ips | grep "Number of entries" | grep -o '[0-9]\+' || echo "0")
echo "Initial ipset entries: $initial_count"

# Run DNS refresh manually
check "DNS refresh runs without error" /usr/local/bin/firewall-dns-refresh

echo -e "\n🔄 Testing ipset updates after refresh"

# Check that ipset still contains entries after refresh
check "ipset still has entries after refresh" bash -c 'ipset list allowed_ips | grep -q "Number of entries: [1-9]"'

# Show current ipset status
echo "Current ipset status:"
ipset list allowed_ips | head -10

echo -e "\n🔄 Testing cron job installation"

# Check if cron job exists
check "DNS refresh cron job exists" test -f /etc/cron.d/firewall-dns-refresh

# Check cron job syntax
check "cron job has valid syntax" bash -c 'grep -q firewall-dns-refresh /etc/cron.d/firewall-dns-refresh'

# Check log file creation
check "DNS refresh log file exists" test -f /var/log/firewall-dns-refresh.log

echo -e "\n🔄 Testing firewall logs command"

check "firewall logs command works" firewall logs

echo -e "\n✅ DNS refresh functionality tests completed!"
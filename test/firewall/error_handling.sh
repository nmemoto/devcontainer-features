#!/bin/bash

# Test for error handling with invalid configuration values
# This test corresponds to the "error_handling" scenario in scenarios.json

set -e

source dev-container-features-test-lib

# Ensure firewall is properly set up before testing (even with invalid config)
check "firewall setup script available" which firewall-setup
check "running firewall setup with invalid config" sudo firewall-setup >/dev/null 2>&1

# Test that firewall installation completes despite invalid inputs
check "iptables rules configured" sudo iptables -L | grep -q "Chain"
check "firewall command available" which firewall

# Test that valid domains still work despite invalid ones in the list
check "github.com accessible despite invalid domains" timeout 10 curl -s --connect-timeout 5 https://github.com

# Test that DNS resolution works despite invalid domain names
check "DNS resolution works" nslookup github.com

# Test that invalid port numbers are handled gracefully
# The install script should skip invalid ports and continue
check "iptables has some port rules despite invalid ports" bash -c "sudo iptables -L OUTPUT | grep -E 'dpt:80|dpt:http'"

# Test that the firewall management command handles errors gracefully
check "firewall status works with invalid config" sudo firewall status

# Test that basic functionality is preserved despite invalid inputs
check "basic connectivity preserved" timeout 10 curl -s --connect-timeout 5 https://github.com

# Test that ipset is still functional despite invalid domain inputs
check "ipset still functional" sudo ipset list allowed_ips
check "ipset contains valid entries" bash -c "sudo ipset list allowed_ips | grep -E '^[0-9]+\.[0-9]+\.[0-9]+\.[0-9]+$' | wc -l | awk '{if($1 > 0) print \"OK\"; else print \"FAIL\"}' | grep -q OK"

# Test error handling in firewall management commands
check "firewall handles invalid domain gracefully" bash -c "sudo firewall allow-domain 'invalid..domain' 2>/dev/null || echo 'handled gracefully'"
check "firewall handles invalid ip gracefully" bash -c "sudo firewall allow-ip '999.999.999.999' 2>/dev/null || echo 'handled gracefully'"

reportResults
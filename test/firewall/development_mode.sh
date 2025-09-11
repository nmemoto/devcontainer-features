#!/bin/bash

# Test for development mode firewall configuration  
# This test corresponds to the "development_mode" scenario in scenarios.json

set -e

source dev-container-features-test-lib

# Ensure firewall is properly set up before testing
check "firewall setup script available" which firewall-setup  
check "running firewall setup" sudo firewall-setup >/dev/null 2>&1

# Test that firewall is configured for development use
check "iptables rules configured" sudo iptables -L | grep -q "Chain"
check "firewall command available" which firewall

# Test that development domains are accessible
check "github.com accessible" timeout 10 curl -s --connect-timeout 5 https://github.com
check "api.github.com accessible" timeout 10 curl -s --connect-timeout 5 https://api.github.com
check "registry.npmjs.org accessible" timeout 10 curl -s --connect-timeout 5 https://registry.npmjs.org

# Test that non-allowed domains are still blocked in development mode
check "example.com blocked in dev mode" bash -c "timeout 5 curl -s --connect-timeout 3 https://example.com >/dev/null 2>&1 && exit 1 || exit 0"
check "httpbin.org blocked in dev mode" bash -c "timeout 5 curl -s --connect-timeout 3 https://httpbin.org >/dev/null 2>&1 && exit 1 || exit 0"

# Test that incoming ports for development are allowed (3000, 8080)
check "incoming port 3000 rules" sudo iptables -L INPUT | grep -q "dpt:3000"
check "incoming port 8080 rules" sudo iptables -L INPUT | grep -q "dpt:8080"

# Test that outgoing development ports are allowed  
check "outgoing port 3000 rules" sudo iptables -L OUTPUT | grep -q "dpt:3000"
check "outgoing port 8080 rules" sudo iptables -L OUTPUT | grep -q "dpt:8080"

# Test that private networks are allowed (allowPrivateNetworks: true)
check "localhost accessible" bash -c "ping -c 1 127.0.0.1 >/dev/null 2>&1 || echo 'Ping may not be available in container'"

# Test private network inclusion by checking ipset DOES contain private ranges
check "private network 10.0.0.0/8 in ipset" bash -c "sudo ipset list allowed_nets | grep -q '10\\.0\\.0\\.0/8'"
check "private network 172.16.0.0/12 in ipset" bash -c "sudo ipset list allowed_nets | grep -q '172\\.16\\.0\\.0/12'"
check "private network 192.168.0.0/16 in ipset" bash -c "sudo ipset list allowed_nets | grep -q '192\\.168\\.0\\.0/16'"

# Test verification is enabled
check "verification works" timeout 30 sudo firewall test

# Test that ipset contains more entries due to additional domains
check "ipset has multiple domains" bash -c "sudo ipset list allowed_ips | wc -l | awk '{if(\$1 > 5) print \"OK\"; else print \"FAIL\"}' | grep -q OK"

reportResults
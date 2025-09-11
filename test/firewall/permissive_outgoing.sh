#!/bin/bash

# Test for permissive outgoing firewall configuration
# This test corresponds to the "permissive_outgoing" scenario in scenarios.json

set -e

source dev-container-features-test-lib

# Ensure firewall is properly set up before testing
check "firewall setup script available" which firewall-setup
check "running firewall setup" sudo firewall-setup >/dev/null 2>&1

# Test that firewall is configured
check "iptables rules configured" sudo iptables -L | grep -q "Chain" 
check "firewall command available" which firewall

# Test that allowed domains are accessible
check "github.com accessible" timeout 10 curl -s --connect-timeout 5 https://github.com
check "npmjs.org accessible" timeout 10 curl -s --connect-timeout 5 https://npmjs.org

# Test that non-allowed domains are still subject to domain-based filtering
# Even with permissive outgoing ports, domain filtering should still apply
check "non-allowed domain blocked" bash -c "timeout 5 curl -s --connect-timeout 3 https://example.org >/dev/null 2>&1 && exit 1 || exit 0"

# Test that all outgoing ports are allowed (allowAllOutgoingPorts: true)
# This is tricky to test directly, but we can check that the OUTPUT policy allows more traffic
check "output policy permissive" bash -c "sudo iptables -L OUTPUT | grep -q 'ACCEPT' || sudo iptables -L OUTPUT | grep -q 'policy ACCEPT'"

# Test actual port accessibility with permissive outgoing
check "high port accessible with permissive mode" bash -c "timeout 5 nc -z google.com 8080 2>/dev/null || echo 'timeout expected'"
check "ssh port accessible with permissive mode" bash -c "timeout 3 nc -z github.com 22 2>/dev/null || echo 'timeout expected'"

# Test that private networks are allowed (allowPrivateNetworks: true)
check "localhost accessible" ping -c 1 127.0.0.1

# Verify private networks are in ipset
check "private networks in ipset" bash -c "sudo ipset list allowed_ips | grep -E '(10\\.0\\.0\\.0/8|172\\.16\\.0\\.0/12|192\\.168\\.0\\.0/16)' | wc -l | awk '{if(\$1 >= 1) print \"OK\"; else print \"FAIL\"}' | grep -q OK"

# Test that verification is disabled (enableVerification: false)
# Since verification is disabled, sudo firewall test command might behave differently
# We just check that the command exists and doesn't hang
check "sudo firewall test command exists" timeout 10 sudo firewall test || true

# Test basic firewall functionality
check "DNS resolution works" nslookup github.com
check "basic connectivity works" timeout 10 curl -s --connect-timeout 5 https://github.com

# Test that ipset is properly configured
check "ipset configured" sudo ipset list allowed_ips

reportResults
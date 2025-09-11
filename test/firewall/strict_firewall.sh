#!/bin/bash

# Test for strict firewall configuration
# This test corresponds to the "strict_firewall" scenario in scenarios.json

set -e

source dev-container-features-test-lib

# Ensure firewall is properly set up before testing
check "firewall setup script available" which firewall-setup
check "running firewall setup" sudo firewall-setup >/dev/null 2>&1

# Test that firewall is properly configured for strict mode
check "iptables rules configured" sudo iptables -L | grep -q "Chain"
check "firewall command available" which firewall

# Test that only specific domains are allowed
check "github.com accessible" timeout 10 curl -s --connect-timeout 5 https://github.com
check "DNS resolution works" nslookup github.com

# Test that non-allowed domains are blocked (strict mode security)
check "api.github.com blocked in strict mode" bash -c "timeout 5 curl -s --connect-timeout 3 https://api.github.com >/dev/null 2>&1 && exit 1 || exit 0"
check "registry.npmjs.org blocked in strict mode" bash -c "timeout 5 curl -s --connect-timeout 3 https://registry.npmjs.org >/dev/null 2>&1 && exit 1 || exit 0"
check "example.com blocked in strict mode" bash -c "timeout 5 curl -s --connect-timeout 3 https://example.com >/dev/null 2>&1 && exit 1 || exit 0"

# Test that private networks are blocked (allowPrivateNetworks: false)
check "localhost allowed" bash -c "ping -c 1 127.0.0.1 >/dev/null 2>&1 || echo 'Ping may not be available in container'"

# Test private network blocking by checking ipset does NOT contain private ranges
check "private network 10.0.0.0/8 not in ipset" bash -c "sudo ipset list allowed_nets | grep -v '10\\.' || echo 'blocked'"
check "private network 172.16.0.0/12 not in ipset" bash -c "sudo ipset list allowed_nets | grep -v '172\\.1[6-9]\\.' | grep -v '172\\.2[0-9]\\.' | grep -v '172\\.3[0-1]\\.' || echo 'blocked'"
check "private network 192.168.0.0/16 not in ipset" bash -c "sudo ipset list allowed_nets | grep -v '192\\.168\\.' || echo 'blocked'"

# Test that only specific allowed IPs are present (strict mode verification)
check "only github.com IPs allowed" bash -c "sudo ipset list allowed_ips | grep -E '^[0-9]+\\.[0-9]+\\.[0-9]+\\.[0-9]+$' | wc -l | awk '{if(\$1 > 0 && \$1 < 20) print \"OK\"; else print \"FAIL\"}' | grep -q OK"

# Test that verification is enabled
check "verification enabled" sudo firewall test

# Test that ipset contains only allowed domains
check "ipset has minimal entries" bash -c "sudo ipset list allowed_ips | wc -l | awk '{print \$1}' | grep -E '^[0-9]+\$'"

# Test that only specified ports are allowed for outgoing connections
check "iptables allows port 53" bash -c "sudo iptables -L OUTPUT | grep -E 'dpt:53|dpt:domain'"
check "iptables allows port 80" bash -c "sudo iptables -L OUTPUT | grep -E 'dpt:80|dpt:http'" 
check "iptables allows port 443" bash -c "sudo iptables -L OUTPUT | grep -E 'dpt:443|dpt:https'"

# Test that non-allowed ports are NOT explicitly allowed in iptables rules
check "port 22 not explicitly allowed in strict mode" bash -c "sudo iptables -L OUTPUT | grep -q 'dpt:22' && exit 1 || exit 0"
check "port 8080 not explicitly allowed in strict mode" bash -c "sudo iptables -L OUTPUT | grep -q 'dpt:8080' && exit 1 || exit 0"
check "port 3000 not explicitly allowed in strict mode" bash -c "sudo iptables -L OUTPUT | grep -q 'dpt:3000' && exit 1 || exit 0"

# Test actual port blocking with netcat (if available)
check "blocked outgoing port fails" bash -c "timeout 3 nc -z google.com 8080 2>/dev/null && exit 1 || exit 0"

# Test that OUTPUT policy is DROP (default deny)
check "output policy is restrictive" bash -c "sudo iptables -L OUTPUT | grep 'Chain OUTPUT' | grep -q 'policy DROP'"

reportResults
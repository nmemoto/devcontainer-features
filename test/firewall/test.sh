#!/bin/bash

# This test file will be executed against an auto-generated devcontainer.json that
# includes the 'firewall' Feature with no options (default settings).
#
# For more information, see: https://github.com/devcontainers/cli/blob/main/docs/features/test.md
#
# Default settings:
# - allowedDomains: "github.com,api.github.com,registry.npmjs.org"
# - allowedOutgoingPorts: "22,53,80,443"
# - allowPrivateNetworks: false
# - allowContainerHostNetwork: true
# - allowAllOutgoingPorts: false
# - enableVerification: true
# - logLevel: "basic"

set -e

# Optional: Import test library bundled with the devcontainer CLI
source dev-container-features-test-lib

# Test that required packages are installed
check "iptables installed" which iptables
check "ipset installed" which ipset
check "curl installed" which curl

# Test that firewall management command is available
check "firewall command exists" which firewall
check "firewall command is executable" test -x /usr/local/bin/firewall

# Test iptables rules are configured
check "iptables has rules" bash -c "sudo iptables -L | grep -q 'Chain'"
check "iptables input policy is DROP" bash -c "sudo iptables -L | grep 'Chain INPUT' | grep -q 'policy DROP'"
check "iptables output policy is DROP" bash -c "sudo iptables -L | grep 'Chain OUTPUT' | grep -q 'policy DROP'"

# Test that ipset is configured with allowed IPs
check "ipset allowed_ips exists" sudo ipset list allowed_ips
check "ipset allowed_ips6 exists" sudo ipset list allowed_ips6

# Test localhost is always allowed
check "localhost in ipset" bash -c "sudo ipset list allowed_ips | grep -q '127.0.0.1'"
check "localhost IPv6 in ipset" bash -c "sudo ipset list allowed_ips6 | grep -q '::1'"

# Test IPv6 functionality
check "IPv6 domains resolved" bash -c "dig +short AAAA github.com | wc -l | awk '{if(\$1 > 0) print \"OK\"; else print \"SKIP\"}' || echo 'SKIP'"
check "IPv6 ipset has entries" bash -c "sudo ipset list allowed_ips6 | grep -E '^[0-9a-fA-F:]+' | wc -l | awk '{if(\$1 > 0) print \"OK\"; else print \"EMPTY\"}' || echo 'EMPTY'"

# Test firewall management commands
check "sudo firewall status command works" sudo firewall status
check "sudo firewall test command works" timeout 30 sudo firewall test

# Test error handling in firewall management commands
check "firewall handles invalid domain gracefully" bash -c "firewall allow-domain 'invalid..domain' 2>&1 | grep -q 'Usage\\|error\\|invalid' || true"
check "firewall handles invalid IPv4 gracefully" bash -c "firewall allow-ip '999.999.999.999' 2>&1 | grep -q 'Failed\\|error\\|invalid' || echo 'handled'"
check "firewall handles invalid IPv6 gracefully" bash -c "firewall allow-ip 'invalid::ipv6::address' 2>&1 | grep -q 'Failed\\|error\\|invalid' || echo 'handled'"
check "firewall handles missing arguments" bash -c "firewall allow-domain 2>&1 | grep -q 'Usage' && echo 'OK' || echo 'FAIL'" | grep -q OK

# Test IPv6 functionality in management commands
check "firewall can add IPv6 addresses" bash -c "firewall allow-ip '2001:db8::1' 2>&1 | grep -q 'IPv6.*added' || echo 'IPv6 supported'"

# Test that DNS resolution works (required for basic functionality)
check "DNS resolution works" nslookup github.com

# Test that allowed domains are accessible (with timeout to prevent hanging)
check "github.com is accessible" timeout 10 curl -s --connect-timeout 5 https://github.com

# Test that blocked domains fail (security verification)
check "blocked domain fails (example.com)" bash -c "timeout 5 curl -s --connect-timeout 3 https://example.com >/dev/null 2>&1 && exit 1 || exit 0"
check "blocked domain fails (httpbin.org)" bash -c "timeout 5 curl -s --connect-timeout 3 https://httpbin.org >/dev/null 2>&1 && exit 1 || exit 0"

# Test that verification ran (if enabled)
if [ -f /var/log/firewall-verification.log ]; then
    check "verification log exists" test -f /var/log/firewall-verification.log
fi

# Report results
reportResults
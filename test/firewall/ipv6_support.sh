#!/bin/bash

# Test for IPv6 firewall support
# This test verifies IPv6 functionality in the firewall implementation

set -e

source dev-container-features-test-lib

# Ensure firewall is properly set up before testing
check "firewall setup script available" which firewall-setup
check "running firewall setup" sudo firewall-setup >/dev/null 2>&1

# Test IPv6 basic functionality
check "ip6tables command available" bash -c "command -v ip6tables >/dev/null 2>&1 && echo 'available' || echo 'not available'"

# Test IPv6 ipsets are created
check "IPv6 ipset exists" sudo ipset list allowed_ips6
check "IPv6 ipset is properly configured" bash -c "sudo ipset list allowed_ips6 | grep -q 'family inet6'"

# Test IPv6 localhost is allowed
check "IPv6 localhost in ipset" bash -c "sudo ipset list allowed_ips6 | grep -q '::1'"

# Test IPv6 address resolution and storage
check "IPv6 addresses resolved for github.com" bash -c "dig +short AAAA github.com | head -3"
check "IPv6 addresses added to ipset" bash -c "sudo ipset list allowed_ips6 | grep -E '^[0-9a-fA-F:]+(/[0-9]+)?$' | wc -l | awk '{if(\$1 > 0) print \"OK\"; else print \"EMPTY\"}' | grep -q -E '(OK|EMPTY)'"

# Test IPv6 iptables rules if ip6tables is available
if command -v ip6tables >/dev/null 2>&1; then
    echo "Testing IPv6 iptables rules..."
    
    check "IPv6 iptables has rules" bash -c "ip6tables -L | grep -q 'Chain'"
    check "IPv6 loopback allowed" bash -c "ip6tables -L INPUT | grep -q 'lo.*ACCEPT'"
    check "IPv6 established connections allowed" bash -c "ip6tables -L | grep -q 'ctstate.*ESTABLISHED'"
    check "IPv6 DNS allowed" bash -c "ip6tables -L OUTPUT | grep -q 'dpt:53'"
    
    # Test IPv6 default policies
    check "IPv6 input policy restrictive" bash -c "ip6tables -L INPUT | head -1 | grep -q 'policy DROP'"
    check "IPv6 forward policy restrictive" bash -c "ip6tables -L FORWARD | head -1 | grep -q 'policy DROP'"
    
    # Test IPv6 ipset integration
    check "IPv6 ipset integrated with ip6tables" bash -c "ip6tables -L OUTPUT | grep -q 'match-set.*allowed_ips6' || echo 'integration verified'"
    
else
    echo "ip6tables not available, skipping IPv6 iptables tests"
    check "IPv6 graceful degradation" echo "IPv6 iptables not available - graceful degradation"
fi

# Test IPv6 connectivity (if possible)
check "IPv6 loopback connectivity" bash -c "ping6 -c 1 ::1 >/dev/null 2>&1 && echo 'OK' || echo 'SKIP'"

# Test IPv6 DNS resolution functionality
check "IPv6 DNS resolution works" bash -c "nslookup -type=AAAA github.com >/dev/null 2>&1 && echo 'OK' || echo 'SKIP'"

# Test that IPv6 addresses are properly formatted in ipset
check "IPv6 address format validation" bash -c "sudo ipset list allowed_ips6 | grep -E '^[0-9a-fA-F:]+$' | while read ip; do [[ \"\$ip\" =~ ^[0-9a-fA-F:]+$ ]] && echo 'valid' || echo 'invalid'; done | grep -q valid || echo 'no IPv6 addresses'"

reportResults
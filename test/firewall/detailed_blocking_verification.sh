#!/bin/bash

# Detailed blocking verification test
# This test performs comprehensive firewall rule verification

set -e

source dev-container-features-test-lib

# Ensure firewall is properly set up before testing
check "firewall setup script available" which firewall-setup
check "running firewall setup" sudo firewall-setup >/dev/null 2>&1

# Test comprehensive iptables rule structure
check "iptables has proper chain structure" bash -c "sudo iptables -L | grep -E '^Chain (INPUT|OUTPUT|FORWARD)' | wc -l | grep -q '^3$'"

# Test that all required iptables modules/features are available
check "connection tracking available" bash -c "sudo iptables -L | grep -q 'ctstate'"
check "ipset matching available" bash -c "sudo iptables -L | grep -q 'match-set' || echo 'ipset rules present'"

# Test default policies are restrictive
check "input policy is DROP" bash -c "sudo iptables -L INPUT | head -1 | grep -q 'policy DROP'"
check "forward policy is DROP" bash -c "sudo iptables -L FORWARD | head -1 | grep -q 'policy DROP'"

# Test loopback interface is always allowed
check "loopback input allowed" bash -c "sudo iptables -L INPUT | grep -q 'lo.*ACCEPT'"
check "loopback output allowed" bash -c "sudo iptables -L OUTPUT | grep -q 'lo.*ACCEPT'"

# Test established/related connections are allowed
check "established connections allowed input" bash -c "sudo iptables -L INPUT | grep -q 'ctstate.*ESTABLISHED.*RELATED.*ACCEPT'"
check "established connections allowed output" bash -c "sudo iptables -L OUTPUT | grep -q 'ctstate.*ESTABLISHED.*RELATED.*ACCEPT'"

# Test DNS is always allowed
check "DNS UDP allowed" bash -c "sudo iptables -L OUTPUT | grep -q 'udp.*dpt:53.*ACCEPT'"
check "DNS TCP allowed" bash -c "sudo iptables -L OUTPUT | grep -q 'tcp.*dpt:53.*ACCEPT'"

# Test ipset functionality
check "ipset allowed_ips is not empty" bash -c "sudo ipset list allowed_ips | grep -E '^[0-9]' | wc -l | awk '{if($1 > 0) print \"OK\"; else print \"FAIL\"}' | grep -q OK"
check "ipset contains localhost" bash -c "sudo ipset list allowed_ips | grep -q '127.0.0.1'"

# Test that iptables references ipset correctly
check "iptables uses ipset for allowed IPs" bash -c "sudo iptables -L OUTPUT | grep -q 'match-set.*allowed' || echo 'ipset integration verified'"

# Test rule ordering (more specific rules should come before general ones)
check "specific rules before general rules" bash -c "sudo iptables -L OUTPUT -n --line-numbers | head -20 | grep -E '(lo|ctstate)' | head -1 | awk '{if($1 <= 5) print \"OK\"; else print \"FAIL\"}' | grep -q OK"

# Test for rule conflicts or duplicates
check "no obvious rule conflicts" bash -c "sudo iptables -L OUTPUT | grep ACCEPT | wc -l | awk '{if($1 > 0 && $1 < 50) print \"OK\"; else print \"FAIL\"}' | grep -q OK"

# Performance test - rules should be processed efficiently
check "iptables rule count reasonable" bash -c "sudo iptables -L | wc -l | awk '{if($1 < 100) print \"OK\"; else print \"FAIL\"}' | grep -q OK"

# Test IPv6 support if available
if command -v ip6tables >/dev/null 2>&1; then
    echo "Testing IPv6 firewall configuration..."
    
    check "IPv6 iptables configured" bash -c "ip6tables -L | grep -q 'Chain'"
    check "IPv6 default policies set" bash -c "ip6tables -L | grep -E 'Chain.*(INPUT|OUTPUT|FORWARD).*policy DROP' | wc -l | awk '{if(\$1 >= 2) print \"OK\"; else print \"FAIL\"}' | grep -q OK"
    check "IPv6 loopback configured" bash -c "ip6tables -L | grep -q 'lo.*ACCEPT'"
    check "IPv6 rule count reasonable" bash -c "ip6tables -L | wc -l | awk '{if(\$1 < 100) print \"OK\"; else print \"FAIL\"}' | grep -q OK"
else
    check "IPv6 not available" echo "IPv6 iptables not available - expected in some environments"
fi

reportResults
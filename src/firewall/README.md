# Firewall (firewall)

Configure detailed firewall settings with iptables and ipset. Provides fine-grained control over network access with default-deny policies, allowlist-based filtering, and automatic DNS refresh capabilities.

**⚠️ Security Notice**: This firewall implements strict network access controls with security-first design. All access is denied by default - you must explicitly configure allowed domains and ports.

## Quick Start

```json
{
    "image": "mcr.microsoft.com/devcontainers/base:ubuntu",
    "privileged": true,
    "features": {
        "ghcr.io/nmemoto/devcontainer-features/firewall:1": {
            "allowedDomains": "github.com,api.github.com,registry.npmjs.org",
            "allowedOutgoingPorts": "22,53,80,443",
            "allowedIncomingPorts": "3000"
        }
    }
}
```

**⚠️ Privilege Requirements**: This feature requires `privileged: true` or `capAdd: ["NET_ADMIN"]` to modify iptables rules. The feature will automatically detect and configure the firewall when privileges are available.

## How It Works

- **Auto-Setup**: Automatically configures firewall on container creation when privileges are available
- **Default Policy**: DROP (deny all) for INPUT/OUTPUT/FORWARD - security-first approach
- **Domain Resolution**: Resolves `allowedDomains` to IPv4/IPv6 addresses and stores in ipset
- **DNS Refresh**: Automatically updates domain IPs every 6 hours to handle dynamic addresses
- **Port Filtering**: Only explicitly specified ports are allowed for inbound/outbound traffic
- **Always Allowed**: Localhost (127.0.0.1/::1), DNS (port 53), established connections

## Configuration Options

| Option | Type | Default | Description |
|--------|------|---------|-------------|
| `allowedDomains` | string | `github.com,api.github.com,registry.npmjs.org` | Exact domain names to resolve (IPv4/IPv6) and allow. No wildcards. |
| `allowPrivateNetworks` | boolean | `false` | Add private IP ranges (10.0.0.0/8, 172.16.0.0/12, 192.168.0.0/16) to allowed set. |
| `allowContainerHostNetwork` | boolean | `true` | Allow bidirectional traffic to/from container host gateway. **Required for container operations**. |
| `allowedIncomingPorts` | string | `""` | TCP ports (1-65535) for incoming connections. **Empty = block all incoming (recommended for security)**. |
| `allowedOutgoingPorts` | string | `"22,53,80,443"` | TCP/UDP ports for outgoing connections. DNS (53) always allowed. |
| `allowAllOutgoingPorts` | boolean | `false` | Allow all outgoing ports (overrides `allowedOutgoingPorts`). Domain filtering still applies. |
| `enableVerification` | boolean | `true` | Test connectivity after setup to verify configuration works. |
| `verificationTestDomains` | string | `"example.com,httpbin.org"` | Domains that **should be blocked** to verify firewall works correctly. |

## DNS Refresh Feature

The firewall automatically refreshes domain IP addresses to handle dynamic DNS changes:

- **Automatic**: Runs every 6 hours via cron job
- **Manual**: Use `firewall refresh` command
- **Logging**: All refresh activities logged to `/var/log/firewall-dns-refresh.log`
- **Robust**: Continues working if individual domain resolution fails

## Security Profiles

### Strict Production (Recommended)
```json
{
    "allowedDomains": "api.production.com,secure.service.com",
    "allowedIncomingPorts": "",
    "allowedOutgoingPorts": "53,80,443",
    "allowPrivateNetworks": false,
    "allowAllOutgoingPorts": false,
    "enableVerification": true
}
```

### Development (Balanced)
```json
{
    "allowedDomains": "github.com,api.github.com,registry.npmjs.org,cdn.jsdelivr.net",
    "allowedIncomingPorts": "3000,8080",
    "allowedOutgoingPorts": "22,53,80,443,3000,8080,9000",
    "allowPrivateNetworks": true,
    "enableVerification": true
}
```

### Permissive (Testing Only)
```json
{
    "allowedDomains": "github.com,npmjs.org",
    "allowAllOutgoingPorts": true,
    "allowPrivateNetworks": true,
    "enableVerification": false
}
```

## Management Commands

After installation, use the `firewall` command to manage the firewall:

```bash
# View current firewall status and rules
firewall status

# Test connectivity (DNS resolution, allowed domains, blocked domains)
firewall test

# Manually refresh domain IP addresses
firewall refresh

# View DNS refresh logs
firewall logs

# Allow a new domain (adds both IPv4 and IPv6 addresses)
firewall allow-domain example.com

# Allow specific IP addresses
firewall allow-ip 192.168.1.100        # IPv4
firewall allow-ip 2001:db8::1           # IPv6
```

## IPv6 Support

- **Automatic**: Resolves both A and AAAA records for all domains
- **ip6tables**: Configured automatically when IPv6 is available
- **Dual Stack**: IPv4 and IPv6 rules applied simultaneously
- **Graceful Degradation**: Works without IPv6 if not available

## Installation Behavior

The firewall feature automatically detects container privileges and behaves accordingly:

### With Privileges (`privileged: true` or `capAdd: ["NET_ADMIN"]`)
- ✅ Automatically configures firewall during container creation
- ✅ DNS refresh cron job enabled
- ✅ All management commands available
- ✅ Verification tests run automatically (if enabled)

### Without Privileges
- ⚠️ Shows clear instructions on how to enable privileges
- ⚠️ Firewall scripts installed but not activated
- ⚠️ Manual configuration required after adding privileges

## System Requirements & Limitations

### Requirements
- **Container Privileges**: `privileged: true` or `capAdd: ["NET_ADMIN"]` for automatic setup
- **Linux Kernel**: iptables, ipset, connection tracking support
- **Packages**: `iptables`, `ipset`, `dnsutils`, `curl` (auto-installed during build)

### Limitations
- **No Wildcards**: Domain patterns like `*.github.com` not supported - specify exact domains
- **Port Ranges**: Only individual ports (1-65535), no ranges like `8000-9000`
- **DNS Dependencies**: Domains must be resolvable at configuration time
- **Security-First**: Empty `allowedIncomingPorts` blocks ALL incoming connections by design

### Error Handling
- **Invalid Ports**: Silently skipped with warning (e.g., `-1`, `99999`)
- **Invalid Domains**: Skipped with warning (e.g., `invalid..domain`)
- **DNS Failures**: Individual domains skipped, setup continues
- **Permission Errors**: Clear error messages with remediation steps

## Troubleshooting

### Auto-Setup Issues

**Firewall not configuring automatically**
```bash
# Check if privileges are available
firewall-auto-setup

# Verify container configuration
docker inspect your-container | grep -i "privileged\|capAdd"
```

### DNS Refresh Issues

**Domains not updating after IP changes**
```bash
# Check DNS refresh logs
firewall logs

# Force manual refresh
firewall refresh

# Verify cron job
cat /etc/cron.d/firewall-dns-refresh
```

### Connectivity Issues

**Container can't access expected services**
```bash
# Check firewall status
firewall status

# Test connectivity
firewall test

# Verify domain resolution
nslookup your-domain.com

# Check if domain IPs are in allowed set
ipset list allowed_ips | grep $(dig +short your-domain.com)
```

**Development server not accessible**
- Add development ports to `allowedIncomingPorts`: `"3000,8080"`
- Or temporarily use permissive outgoing: `"allowAllOutgoingPorts": true`

### Debug Commands

```bash
# View detailed iptables rules
iptables -L -n -v --line-numbers

# Check IPv6 rules (if available)
ip6tables -L -n -v

# Inspect ipset contents
ipset list allowed_ips        # IPv4 addresses
ipset list allowed_ips6       # IPv6 addresses
ipset list allowed_nets       # IPv4 networks
ipset list allowed_nets6      # IPv6 networks

# Monitor DNS refresh activity
tail -f /var/log/firewall-dns-refresh.log

# Test specific domain connectivity
curl -I --connect-timeout 5 https://your-domain.com
```

### Emergency Recovery

If firewall blocks essential services:

```bash
# Method 1: Reset all iptables rules (emergency only)
sudo iptables -P INPUT ACCEPT
sudo iptables -P OUTPUT ACCEPT
sudo iptables -P FORWARD ACCEPT
sudo iptables -F

# Method 2: Restart container (recommended)
# Rebuild your devcontainer with updated configuration

# Method 3: Reconfigure firewall
sudo firewall-setup  # Re-run setup with current config
```

### Security Considerations

- **Default Deny**: All incoming connections blocked by default - this is intentional
- **Explicit Configuration**: You must explicitly allow each domain and port
- **Regular Updates**: DNS refresh ensures dynamic IPs don't break connectivity
- **Verification**: Built-in tests confirm both allowed and blocked access work correctly

---

_This firewall prioritizes security over convenience. All network access is denied by default and must be explicitly configured._
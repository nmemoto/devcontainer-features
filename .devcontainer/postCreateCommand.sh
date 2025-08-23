#!/usr/bin/env bash
set -euo pipefail

# postCreate: Download and run Claude's init-firewall script
# You can override the URL via CLAUDE_INIT_FIREWALL_URL if needed.
URL=${CLAUDE_INIT_FIREWALL_URL:-https://raw.githubusercontent.com/anthropics/claude-code/main/.devcontainer/init-firewall.sh}

export DEBIAN_FRONTEND=noninteractive
echo "[postCreate] Ensuring curl is installed via apt"
if ! command -v curl >/dev/null 2>&1; then
	if command -v apt-get >/dev/null 2>&1; then
		apt-get update
		apt-get install -y curl ca-certificates
	else
		echo "[postCreate] Warning: apt-get not found; cannot install curl automatically." >&2
	fi
fi

echo "[postCreate] Downloading init-firewall.sh from: $URL"

tmpfile="$(mktemp)"
cleanup() {
	rm -f "$tmpfile" || true;
}
trap cleanup EXIT

if ! command -v curl >/dev/null 2>&1; then
	echo "[postCreate] Error: curl is not available." >&2
	exit 1
fi
curl -fsSL "$URL" -o "$tmpfile"
chmod +x "$tmpfile"

echo "[postCreate] Executing init-firewall.sh"
bash "$tmpfile"

echo "[postCreate] init-firewall.sh completed"


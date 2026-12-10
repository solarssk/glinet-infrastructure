#!/bin/sh
# Explicit destructive opt-in; opkg remove alone retains private state for recovery.
set -eu
[ "${1:-}" = --delete-secrets-and-cache ] || { echo 'Usage: glinfra-purge --delete-secrets-and-cache (after opkg remove)' >&2; exit 1; }
if opkg status glinet-infrastructure | grep -q '^Status:.* installed$'; then
 echo 'Remove glinet-infrastructure first so its managed SSH key and firewall include are cleaned up.' >&2
 exit 1
fi
rm -rf /etc/glinfra
rm -f /etc/config/glinfra

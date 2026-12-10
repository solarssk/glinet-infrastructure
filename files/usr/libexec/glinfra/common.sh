#!/bin/sh
# shellcheck shell=ash
# shellcheck disable=SC2034
get() {
 local option="$1"
 /usr/libexec/glinfra/config "$option"
}
load_config() {
 /usr/libexec/glinfra/config validate >/dev/null || return 1
 enabled=$(get enabled); device=$(get device); management_ip=$(get management_ip)
 metrics_enabled=$(get metrics_enabled); metrics_port=$(get metrics_port)
 mcp_enabled=$(get mcp_enabled); mcp_port=$(get mcp_port)
}
address() { ip -4 addr show dev "$device" | awk '/inet / {split($2,a,"/");print a[1];exit}'; }
# Only IPv4 literals from validated UCI/kernel reach the command arguments.

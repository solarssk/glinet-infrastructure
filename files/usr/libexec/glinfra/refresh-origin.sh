#!/bin/sh
set -eu
# shellcheck source=files/usr/libexec/glinfra/common.sh
. /usr/libexec/glinfra/common.sh
N=GLINFRA_DNAT
G=GLINFRA_GUARD
T=GLINFRA_TRANSITION
# Fixed jump specifications let uninstall remove rules even after UCI was edited.
cleanup() {
 for ipt in iptables ip6tables; do
  command -v "$ipt" >/dev/null || continue
  while "$ipt" -w 5 -C INPUT -j "$T" 2>/dev/null; do "$ipt" -w 5 -D INPUT -j "$T"; done
  "$ipt" -w 5 -F "$T" 2>/dev/null || :
  "$ipt" -w 5 -X "$T" 2>/dev/null || :
  while "$ipt" -w 5 -C INPUT -j "$G" 2>/dev/null; do "$ipt" -w 5 -D INPUT -j "$G"; done
  "$ipt" -w 5 -F "$G" 2>/dev/null || :
  "$ipt" -w 5 -X "$G" 2>/dev/null || :
 done
 while iptables -w 5 -t nat -C PREROUTING -j "$N" 2>/dev/null; do iptables -w 5 -t nat -D PREROUTING -j "$N"; done
 iptables -w 5 -t nat -F "$N" 2>/dev/null || :
 iptables -w 5 -t nat -X "$N" 2>/dev/null || :
}
exec 9>/var/lock/glinfra-origin.lock
flock -x 9
[ "${1:-}" != remove ] || { cleanup; exit 0; }
load_config
[ "$enabled" = 1 ] || { cleanup; exit 0; }
[ ! -x /sbin/fw4 ] || exit 1
# Serialize hotplug, init and firewall reload. Kernel releases flock on process exit.
ports=''
[ "$metrics_enabled" != 1 ] || ports="$metrics_port"
[ "$mcp_enabled" != 1 ] || ports="${ports:+$ports,}$mcp_port"
[ -n "$ports" ] || { cleanup; exit 0; }
for ipt in iptables ip6tables; do
 "$ipt" -w 5 -S "$G" >/dev/null 2>&1 || "$ipt" -w 5 -N "$G"
 # First insert a temporary drop in INPUT while changing this package's chain.
 "$ipt" -w 5 -S "$T" >/dev/null 2>&1 || "$ipt" -w 5 -N "$T"
 "$ipt" -w 5 -F "$T"
 "$ipt" -w 5 -A "$T" -p tcp -m multiport --dports "$ports" -m comment --comment Block-ippt-IP-glinfra-transition -j DROP
 "$ipt" -w 5 -C INPUT -j "$T" 2>/dev/null || "$ipt" -w 5 -I INPUT 1 -j "$T"
 "$ipt" -w 5 -F "$G"
 if [ "$ipt" = iptables ]; then
  "$ipt" -w 5 -A "$G" -i "$device" -j RETURN
  "$ipt" -w 5 -A "$G" -i lo -j RETURN
 fi
 "$ipt" -w 5 -A "$G" -p tcp -m multiport --dports "$ports" -m comment --comment Block-ippt-IP-glinfra -j DROP
 "$ipt" -w 5 -C INPUT -j "$G" 2>/dev/null || "$ipt" -w 5 -I INPUT 1 -j "$G"
 "$ipt" -w 5 -D INPUT -j "$T"
 "$ipt" -w 5 -F "$T"
 "$ipt" -w 5 -X "$T"
 done
A=$(address)
iptables -w 5 -t nat -S "$N" >/dev/null 2>&1 || iptables -w 5 -t nat -N "$N"
# Replace only our own target. Vendor chains and routes are never flushed.
iptables -w 5 -t nat -F "$N"
if [ -n "$A" ] && [ -n "$management_ip" ] && [ "$A" != "$management_ip" ]; then
 iptables -w 5 -t nat -A "$N" -i "$device" -d "$management_ip/32" -p tcp -m multiport --dports "$ports" -j DNAT --to-destination "$A"
fi
iptables -w 5 -t nat -C PREROUTING -j "$N" 2>/dev/null || iptables -w 5 -t nat -I PREROUTING 1 -j "$N"
if [ "${1:-}" = reconcile ] && [ -n "$A" ]; then
 for P in $(printf '%s' "$ports" | tr ',' ' '); do
  if ! netstat -lnt | awk -v a="$A:$P" '$4==a && $6=="LISTEN" {ok=1} END {exit !ok}'; then
   flock -u 9
   /etc/init.d/glinfra restart
   break
  fi
 done
fi

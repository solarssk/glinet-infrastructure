#!/bin/sh
# Disposable container only. Never run on a router.
set -eu
[ -d /work/.git ] && [ -n "${TEST_ARCH:-}" ] || exit 1
mkdir -p /var/lock /var/run
/sbin/ubusd &
sleep 1
/sbin/procd &
sleep 1
sed -i -e s,http:,https:,g -e s,downloads.openwrt.org,archive.openwrt.org,g /etc/opkg/distfeeds.conf
mkdir -p "/work/build/opkg-cache-$TEST_ARCH"
opkg() { command opkg --cache "/work/build/opkg-cache-$TEST_ARCH" "$@"; }
if [ "$TEST_ARCH" = aarch64_cortex-a53_neon-vfpv4 ]; then
 printf 'arch all 1\narch noarch 1\narch aarch64_cortex-a53 10\narch %s 200\n' "$TEST_ARCH" > /etc/opkg/glinfra-test-arch.conf
fi
opkg update
version=$(cat /work/VERSION)-1
opkg install /work/dist/glinet-infrastructure_${version}_all.ipk "/work/dist/glinet-infrastructure-mcp_${version}_${TEST_ARCH}.ipk" /work/dist/luci-app-glinfra_${version}_all.ipk
LUA_PATH='/work/files/usr/lib/lua/?.lua;;' lua /work/tests/config.lua
lua -e 'local c=require("luci.cbi");local m=c.load("glinfra");assert(m[1].title=="Infrastructure")'
glinfra validate
printf '{"action":"status"}' | REQUEST_METHOD=POST CONTENT_TYPE=application/json CONTENT_LENGTH=19 HTTP_X_GL_ADMIN_TOKEN=aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa LUA_INIT=@/work/tests/mock-gl-session.lua lua /work/native/www/cgi-bin/glinfra > /tmp/cgi-response
grep 'Status: 200 OK' /tmp/cgi-response
grep '"mcp_enabled":"0"' /tmp/cgi-response
glinfra status | grep '"mcp_enabled":"0"'
printf '%s\n' 'existing-unrelated-key' >> /etc/dropbear/authorized_keys
glinfra provision
glinfra provision
[ "$(grep -c glinfra-managed /etc/dropbear/authorized_keys)" = 1 ]
[ "$(stat -c %a /etc/glinfra/token)" = 600 ]
[ "$(stat -c %a /etc/glinfra/id_ed25519)" = 600 ]
# Local-only credentials in a disposable namespace. Exercise real Fleet protocol auth.
mkdir -p /var/run/glinfra
printf 'hosts:\n  - name: router\n    addr: 127.0.0.1\n    user: root\n    port: 22\n    tags: [router]\n' > /var/run/glinfra/inventory.yaml
SSH_FLEET_TRANSPORT=http SSH_FLEET_ADDR=127.0.0.1:18000 SSH_FLEET_INVENTORY_PATH=/var/run/glinfra/inventory.yaml SSH_FLEET_KEY_PATH=/etc/glinfra/id_ed25519 SSH_FLEET_AUTH_TOKEN=test-lab-token /usr/bin/mcp-ssh-fleet >/tmp/fleet.log 2>&1 &
fleet_pid=$!
sleep 2
[ "$(curl -s -o /tmp/auth-response -w '%{http_code}' http://127.0.0.1:18000/mcp)" = 401 ]
[ "$(curl -s -o /tmp/auth-response -w '%{http_code}' -H 'X-MCP-AUTH: wrong' http://127.0.0.1:18000/mcp)" = 401 ]
code=$(curl -s -D /tmp/mcp-headers -o /tmp/auth-response -w '%{http_code}' -H 'X-MCP-AUTH: test-lab-token' -H 'Content-Type: application/json' -H 'Accept: application/json, text/event-stream' --data '{"jsonrpc":"2.0","id":1,"method":"initialize","params":{"protocolVersion":"2025-03-26","capabilities":{},"clientInfo":{"name":"glinfra-test","version":"1"}}}' http://127.0.0.1:18000/mcp)
[ "$code" = 200 ]
grep serverInfo /tmp/auth-response
sid=$(awk 'tolower($1)=="mcp-session-id:" {gsub("\r","",$2);print $2}' /tmp/mcp-headers)
dropbearkey -t rsa -s 2048 -f /tmp/lab-hostkey >/dev/null
/usr/sbin/dropbear -F -E -s -r /tmp/lab-hostkey -p 127.0.0.1:22 >/tmp/dropbear.log 2>&1 &
ssh_pid=$!
sleep 1
curl --fail -s -o /dev/null -H 'X-MCP-AUTH: test-lab-token' -H "Mcp-Session-Id: $sid" -H 'Content-Type: application/json' -H 'Accept: application/json, text/event-stream' --data '{"jsonrpc":"2.0","method":"notifications/initialized"}' http://127.0.0.1:18000/mcp
curl --fail -s -H 'X-MCP-AUTH: test-lab-token' -H "Mcp-Session-Id: $sid" -H 'Content-Type: application/json' -H 'Accept: application/json, text/event-stream' --data '{"jsonrpc":"2.0","id":2,"method":"tools/call","params":{"name":"ssh_exec","arguments":{"host":"router","command":"printf glinfra-lab-ok"}}}' http://127.0.0.1:18000/mcp | grep glinfra-lab-ok
kill "$ssh_pid" "$fleet_pid"
# Real UCI + procd + IPv4/IPv6 rules in this container's network namespace.
uci set glinfra.main.enabled=1
uci set glinfra.main.device=eth0
uci set glinfra.main.metrics_enabled=1
uci set glinfra.main.mcp_host=null
uci set glinfra.main.management_ip=192.0.2.1
uci commit glinfra
/etc/init.d/glinfra start
/usr/libexec/glinfra/health
grep -Fxq '  - name: "null"' /var/run/glinfra/inventory.yaml
uci set glinfra.main.mcp_host=edge-router
uci commit glinfra
/etc/init.d/glinfra restart
/usr/libexec/glinfra/health
grep -Fxq '  - name: "edge-router"' /var/run/glinfra/inventory.yaml
/usr/libexec/glinfra/refresh-origin.sh reconcile
/usr/libexec/glinfra/refresh-origin.sh reconcile
[ "$(iptables -S INPUT | grep -c -- '-j GLINFRA_GUARD')" = 1 ]
[ "$(ip6tables -S INPUT | grep -c -- '-j GLINFRA_GUARD')" = 1 ]
A=$(ip -4 addr show dev eth0 | awk '/inet / {split($2,a,"/");print a[1];exit}')
# The disposable namespace deliberately exercises the exporter HTTP origin.
curl --fail --proto '=http' --proto-default http "$A:9100/metrics" -o /tmp/glinfra-metrics
if grep -q glinet_modem_signal_query_success /tmp/glinfra-metrics; then exit 1; fi
grep -q node_ /tmp/glinfra-metrics
# Transactional invalid apply must not change committed config.
glinfra status | jsonfilter -e '@.config' | glinfra apply
before=$(sha256sum /etc/config/glinfra)
if printf '{"mcp_enabled":"1"}' | glinfra apply; then exit 1;fi
[ "$before" = "$(sha256sum /etc/config/glinfra)" ]
# A valid but nonexistent LAN device fails health and restores committed configuration.
lua -e 'local u=require("uci").cursor();local j=require("luci.jsonc");local c=require("glinfra.config").load();c.device="missing-lan";print(j.stringify(c))' > /tmp/invalid-device.json
if glinfra apply < /tmp/invalid-device.json; then exit 1;fi
[ "$before" = "$(sha256sum /etc/config/glinfra)" ]
/usr/libexec/glinfra/health
# Sign a fixture manifest, verify selected packages and reject tampered bytes.
usign -G -s /tmp/lab-sign.key -p /tmp/lab-sign.pub -c test-only
usign -S -s /tmp/lab-sign.key -m /work/dist/SHA256SUMS -x /tmp/lab-manifest.sig
usign -V -p /tmp/lab-sign.pub -m /work/dist/SHA256SUMS -x /tmp/lab-manifest.sig
/usr/libexec/glinfra/verify-manifest /work/dist "$TEST_ARCH" luci > /tmp/selected-packages
mkdir -p /tmp/tampered
cp /work/dist/SHA256SUMS /tmp/tampered/
for file in $(cat /tmp/selected-packages);do cp "/work/dist/$file" /tmp/tampered/;done
printf tampered >> "/tmp/tampered/$(head -n1 /tmp/selected-packages)"
if /usr/libexec/glinfra/verify-manifest /tmp/tampered "$TEST_ARCH" luci;then exit 1;fi
# Real signed update sequence, cached downgrade, and private-state preservation.
cp /tmp/lab-sign.pub /etc/glinfra/release.pub
token_before=$(sha256sum /etc/glinfra/token)
# Simulate a pre-0.1.1 installation with a locally generated host name and no UCI option.
uci delete glinfra.main.mcp_host
uci commit glinfra
sed -i 's/name: "edge-router"/name: edge-router/' /var/run/glinfra/inventory.yaml
for offset in 1 2;do
 fixture=/work/build/fixtures/$offset/dist
 usign -S -s /tmp/lab-sign.key -m "$fixture/SHA256SUMS" -x /tmp/fixture.sig
 # The signed release is copied off the read-only source tree into a local download dir.
 mkdir -p "/tmp/release-$offset"
 cp "$fixture/"*.ipk "$fixture/SHA256SUMS" "/tmp/release-$offset/"
 cp /tmp/fixture.sig "/tmp/release-$offset/SHA256SUMS.sig"
 glinfra-update install "/tmp/release-$offset" "$TEST_ARCH" luci
 [ "$(uci get glinfra.main.mcp_host)" = edge-router ]
 grep -Fxq '  - name: "edge-router"' /var/run/glinfra/inventory.yaml
done
expected=$(lua -e "local a,b,c=string.match('$(cat /work/VERSION)', '(%d+)%.(%d+)%.(%d+)');print(a..'.'..b..'.'..(tonumber(c)+2)..'-1')")
[ "$(cat /usr/share/glinfra/version)" = "$expected" ]
glinfra-update rollback
[ "$(uci get glinfra.main.mcp_host)" = edge-router ]
grep -Fxq '  - name: "edge-router"' /var/run/glinfra/inventory.yaml
expected=$(lua -e "local a,b,c=string.match('$(cat /work/VERSION)', '(%d+)%.(%d+)%.(%d+)');print(a..'.'..b..'.'..(tonumber(c)+1)..'-1')")
[ "$(cat /usr/share/glinfra/version)" = "$expected" ]
[ "$token_before" = "$(sha256sum /etc/glinfra/token)" ]
[ "$(grep -c glinfra-managed /etc/dropbear/authorized_keys)" = 1 ]
/usr/libexec/glinfra/health
# A signed but unhealthy update must fail and automatically restore the good release.
fixture=/work/build/fixtures/3/dist
usign -S -s /tmp/lab-sign.key -m "$fixture/SHA256SUMS" -x /tmp/fixture.sig
mkdir /tmp/release-broken
cp "$fixture/"*.ipk "$fixture/SHA256SUMS" /tmp/release-broken/
cp /tmp/fixture.sig /tmp/release-broken/SHA256SUMS.sig
if glinfra-update install /tmp/release-broken "$TEST_ARCH" luci;then exit 1;fi
[ "$(cat /usr/share/glinfra/version)" = "$expected" ]
[ "$token_before" = "$(sha256sum /etc/glinfra/token)" ]
/usr/libexec/glinfra/health
# Exporter stops, own rules and managed key removed; unrelated key survives uninstall.
/etc/init.d/glinfra stop
opkg remove luci-app-glinfra glinet-infrastructure-mcp glinet-infrastructure
[ "$(cat /etc/dropbear/authorized_keys)" = existing-unrelated-key ]
! uci -q get firewall.glinfra
! iptables -S GLINFRA_GUARD
[ -s /etc/glinfra/token ]
sh /work/tools/purge-router-state.sh --delete-secrets-and-cache
[ ! -d /etc/glinfra ]
echo 'OpenWrt installation, auth, UCI/procd, firewall, exporter and uninstall passed'

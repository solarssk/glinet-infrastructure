# Compatibility

Compatibility has three separate dimensions: CPU/package ABI, OpenWrt backend, and GL.iNet UI runtime. A successful Go cross-build alone proves none of the other two.

| Target | Build/test policy | Physical router acceptance |
|---|---|---|
| `aarch64_cortex-a53` / Linux ARM64 | CI builds static Fleet and installs/tests IPKs in official OpenWrt 21.02.7 armvirt/64 rootfs | Pending |
| `x86_64` / Linux AMD64 | CI builds static Fleet and installs/tests IPKs in official OpenWrt 21.02.7 x86/64 rootfs | Pending |
| `aarch64_cortex-a53_neon-vfpv4` / Linux ARM64 | Container package-label and lifecycle test | Install, exporter and MCP confirmed on GL-X2000 4.7.19 |
| Other ARM64 package ABIs, ARMv7, MIPS, RISC-V | Not published; updater rejects them | Unsupported |

The backend is intentionally **fw3 / iptables only**. It requires IPv4 and IPv6 iptables support, comment/multiport/DNAT matches, procd, UCI, Lua 5.1, ubus and opkg. Enabling services fails if either guard cannot be installed. There is no IPv6 listener; IPv6 service ports are blocked. Existing firewall policy still decides which LAN clients can connect. No ACCEPT, route, FORWARD or vendor rule is added or removed.

The source scripts were previously accepted on a GL-X2000 running vendor 4.7.19 / OpenWrt 19.07-SNAPSHOT/QSDK. That is provenance for the original scripts, **not acceptance of these new packages**. The production router has not been changed. Exact GL-X2000 opkg ABI, feed dependency availability, generated key compatibility and all package lifecycle operations still need a lab-device check.

## GL-X2000 hardware results

Version 0.1.3 installed on a physical GL-X2000 running GL.iNet 4.7.19,
OpenWrt 19.07-SNAPSHOT/QSDK and Linux 5.4.213. Its opkg architecture
was `aarch64_cortex-a53_neon-vfpv4`. After refreshing the signed vendor
indexes, opkg resolved JSON-C Lua, stat and the firewall dependencies.
The missing OpenSSH keygen package was the blocker in 0.1.2. Version 0.1.3
uses OpenSSL for new Ed25519 keys.

The router verified the release manifest signature and all three selected IPKs.
The core, native UI and MCP packages installed. On separate test ports the
new exporter returned 636 node samples, MCP returned 401 without a token,
and authorized MCP executed a benign command via the local SSH server.
The native web server served the exact installed gzip view with HTTP 200.
The CGI rejected an unauthenticated POST with HTTP 401. The installed Lua
collector recorded seven samples in a one-shot test against the live modem
UBUS service, with its enable flags set only in the Lua test process.
Configuration rollback restored the default disabled values.

After testing, the temporary listeners and SSH credentials were removed.
The original authorized-key file matched its pre-test checksum and existing
management services returned their expected HTTP statuses. Authenticated
browser configuration, LuCI on this firmware, passthrough address changes,
reboot and production migration are separate acceptance checks.

## Native Applications page

The implementation uses `/usr/share/oui/menu.d/glinfra.json` and `/www/views/gl-sdk4-ui-glinfra.common.js.gz`. It adds an Applications child rather than patching the vendor SPA. The view is evaluated as a Vue component and sends explicit admin-session headers to a plugin-owned CGI.

We independently downloaded official **GL-MT3000 4.8.1**, verified firmware SHA-256 `ee038ee0f399c1454cc660dd47811b44697f5304e0f61af145c7dca6817d0e5c`, extracted its menu and SPA, and confirmed the Applications parent, view URL/eval loader and RPC runtime. Its decompressed app bundle hashes to `0409574b320a74de904a690df723134fc07471cddf5d622691ebbaa403116705`.

The session contract follows the [SDK4 plugin-kit backend documentation](https://github.com/go-wombat/gl-sdk4-plugin-kit/blob/570ac6596c12a507b41969002acf455e2206c271/docs/backend-auth.md): `gl-session.session` must return a current username with `aclgroup: root`. Cookie presence, client IP and page visibility do not authorize a CGI request. Our authorization tests stub ubus; a real login/logout cycle remains part of hardware acceptance.

Installation checks the OUI directories and `gl-session` method. Those checks are necessary, not a firmware certification. Unknown SDK4 versions may fail or use different contracts. In particular, do not assume 4.7.19 supports the modern session/loader contract. Install the LuCI package when the native UI gate fails. Firmware upgrades can remove third-party packages; recheck compatibility and reinstall verified packages, rather than automatically restoring executable overlays.

## LuCI

The fallback uses the Lua CBI API and `luci-compat`; installation is tested against OpenWrt 21.02.7. Its form routes configuration through the same validator and apply/rollback backend. Modern LuCI releases without this compatibility layer are outside the current support matrix.

## Hardware acceptance still required

On a spare device: install, admin login/logout, configure both UIs, enable services, verify authenticated MCP execution and unauthenticated 401, scrape metrics, exercise modem absent/present, test WAN/guest rejection in IPv4 and IPv6, change the passthrough address, reload firewall, reboot, upgrade, roll back and uninstall. Keep independent access before network tests. A user must explicitly authorize production acceptance separately.

The OpenWrt SSH execution fixture uses an RSA server host key with a generated Ed25519 client key. An Ed25519 server host key caused the legacy Dropbear 2020.81 process to crash during handshake in the ARM64 Docker laboratory, so that server-key combination is not certified. No router host keys are changed by this package.

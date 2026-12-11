# Tests and evidence

The results below distinguish CI and physical firmware tests.

## Local checks

- ARM64 and AMD64 SSH Fleet binaries built from the pinned v0.1.3 commit using Go 1.27.5 with CGO disabled and vendored dependencies.
- 30 configuration cases: safe defaults, acknowledgement requirement, boolean/type checks, invalid/duplicate ports, device/IPv4 validation and command-expression rejection.
- Native form settings serialization fuzzed with 500 generated cases in the Coverage workflow.
- Native view evaluated as the SDK4 component loader expects; render tree and explicit-header POST transport checked in Node.
- The native CGI status request also runs against the real backend in OpenWrt with only the GL session lookup substituted; the LuCI CBI model is loaded by the real LuCI library. Native CGI authorization cases cover absent/malformed/cookie-only credentials, expired session, non-root session, wrong method, content type, size and unsupported action. ubus is stubbed for these tests; this is not a real firmware login/logout test.
- Collector tests cover disabled mode, no modem data and filtered/sanitized signal labels.
- Shell firewall-model tests execute the actual refresh script against stateful command doubles: idempotence, address change, missing address, IPv6 guard, preservation of unrelated rules and repeatable cleanup. These establish rule intent; kernel packet delivery needs separate tests.
- Package tests inspect structure, ownership, defaults, absence of credentials and SHA-256 entries. ShellCheck and language syntax checks run in CI.

## OpenWrt integration

The integration script imports checksum-pinned official OpenWrt 21.02.7 root filesystems into disposable containers, with native ARM64 and x86-64 CI runners. It uses real opkg, UCI, Lua 5.1, procd, ubus, iptables/ip6tables and exporter processes. It checks installation, default-disabled MCP, repeatable credential provisioning, permissions, Fleet's unauthorized/wrong-token responses and authenticated MCP initialization and localhost SSH command execution against Dropbear with an RSA server host key, managed exporter startup, firewall reconciliation and uninstall preserving unrelated SSH keys. Signed synthetic release fixtures exercise real package upgrades, explicit downgrade rollback, configuration rollback after failed health, tampered payload rejection, and automatic recovery from a signed unhealthy package.

Container networking is isolated. The kernel is supplied by Docker/the CI host, **not the original OpenWrt kernel**. A container pass therefore does not prove a vendor kernel's netfilter module set, modem, passthrough hook timing, boot order or firmware compatibility. See GitHub Actions for the current matrix results. Do not describe a pending CI target as tested until its job passes.

## Native firmware artifacts

An official MT3000 4.8.1 image was independently hashed and inspected for menu and SPA loader contracts; hashes are recorded in [compatibility](compatibility.md). No vendor binary is redistributed. Static artifact verification is distinct from rendering and using the plugin on a physical device.

## GL-X2000 hardware acceptance for 0.1.0

Tested on 2026-12-10 with GL.iNet firmware 4.7.19, OpenWrt 19.07-SNAPSHOT/QSDK and the `aarch64_cortex-a53_neon-vfpv4` opkg target. The test used the IPKs from the [successful main CI build](https://github.com/solarssk/glinet-mcp-metrics/actions/runs/48635772196), verified against the GitHub artifact SHA-256. These were CI artifacts for acceptance, before release signing.

| Check | Result |
|---|---|
| Install and restore the previous package set | The core, native UI and MCP binary installed as `0.1.0-1` in a controlled downgrade from experimental builds. Restoring the device snapshot recovered the previous packages, UCI settings and authorized SSH keys. |
| Native admin panel | An authenticated administrator opened **Applications → Infrastructure** and saved metrics port `19100` while services were disabled. The value survived a page reload. **Restore previous** returned the field to `9100`, also confirmed after reload. |
| Managed metrics | A temporary listener on `19100` returned 636 `node_*` samples. Configuration rollback stopped that listener. The existing exporter continued to return 634 samples. |
| Native web server | The served view and stylesheet matched the installed files. A status POST without an admin session returned HTTP 401. |

After testing, the three `0.1.0-1` packages were left installed with the original settings restored and SSH MCP disabled. The package installation, configuration rollback and snapshot restore exercised here are separate from a real signed-release update.

## GL-X2000 hardware acceptance for 0.1.1

On 2026-12-11, RT02 (GL-X2000, GL.iNet firmware 4.7.19,
`aarch64_cortex-a53_neon-vfpv4`) was upgraded from 0.1.0 to the
[signed public 0.1.1 release](https://github.com/solarssk/glinet-mcp-metrics/releases/tag/v0.1.1).
The router verified the release signature and package hashes. The core, native
panel and SSH MCP packages all reported `0.1.1-1` after installation.

| Check | Result |
|---|---|
| MCP target name | The upgrade preserved `rt02-dc01` in UCI and in the active SSH Fleet inventory. |
| Official MCP client | The connected infrastructure client reconnected after the service restart and successfully performed a read-only command using `rt02-dc01`. |
| Prometheus and Grafana | The Grafana Prometheus datasource returned a scrape taken after the update. The target was UP, reported 642 samples, and the modem signal query returned success. The metrics endpoint also responded from the management LAN. |
| Recovery | A protected backup and an automatic rollback timer were prepared before applying the update. The timer was disarmed after acceptance. The router was left on 0.1.1 and package rollback was not exercised in this run. |

## Hardware checks still open

The final 0.1.0 build has no hardware result for signed release-to-release upgrade and cached package rollback, LuCI, full logout/session expiry, modem collection, authenticated MCP commands, WAN/guest reachability, a passthrough address change, cold boot, or uninstall. Some of these are covered by the container matrix or were observed with an earlier experimental build. See [compatibility](compatibility.md) for that evidence.

GitHub Actions measures JavaScript statements and branches in the native UI and sends the LCOV report to SonarQube. Lua, shell, Python and router integration results are separate checks. The UI percentage does not represent their coverage.

The native view uses a stylesheet scoped to its own root element. It reads the
SDK4 theme variables for cards, inputs, text, borders, and action colors. To
review a firmware change, check the layout in the default and dark themes and
verify the controls with a keyboard and a narrow viewport.

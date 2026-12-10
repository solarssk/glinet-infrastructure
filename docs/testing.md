# Tests and evidence

Date: 2026-12-10. No production-router changes were made.

## Local checks

- ARM64 and AMD64 SSH Fleet binaries built from the pinned v0.1.3 commit using Go 1.26.12 with CGO disabled and vendored dependencies.
- 30 configuration cases: safe defaults, acknowledgement requirement, boolean/type checks, invalid/duplicate ports, device/IPv4 validation and command-expression rejection.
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

## Not yet accepted

Physical router install/configure/upgrade/rollback/uninstall; actual modem signals from this package; packet-level rejection from WAN and guest networks; changing LTE passthrough address on hardware; cold boot/reboot; live SDK4 login/logout/CSRF behavior; browser layout on router firmware. Production deployment requires a separate explicit acceptance request and a recovery path.

GitHub Actions measures JavaScript statements and branches in the native UI and sends the LCOV report to SonarQube. Lua, shell, Python and router integration results are separate checks. The UI percentage does not represent their coverage.

The native view uses a stylesheet scoped to its own root element. It reads the
SDK4 theme variables for cards, inputs, text, borders, and action colors. To
review a firmware change, check the layout in the default and dark themes and
verify the controls with a keyboard and a narrow viewport.

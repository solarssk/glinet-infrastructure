# GL.iNet Infrastructure

[![CI](https://github.com/solarssk/openwrt-glinet-prometheus-ssh-mcp/actions/workflows/ci.yml/badge.svg)](https://github.com/solarssk/openwrt-glinet-prometheus-ssh-mcp/actions/workflows/ci.yml)
[![Release](https://img.shields.io/github/v/release/solarssk/openwrt-glinet-prometheus-ssh-mcp?include_prereleases)](https://github.com/solarssk/openwrt-glinet-prometheus-ssh-mcp/releases)
[![License](https://img.shields.io/github/license/solarssk/openwrt-glinet-prometheus-ssh-mcp)](LICENSE)

[![OpenSSF Scorecard](https://api.securityscorecards.dev/projects/github.com/solarssk/openwrt-glinet-prometheus-ssh-mcp/badge)](https://securityscorecards.dev/viewer/?uri=github.com/solarssk/openwrt-glinet-prometheus-ssh-mcp)

Run **Prometheus metrics and an optional SSH MCP server** on a GL.iNet router, with configuration in its **Applications → Infrastructure** page. A separate LuCI interface and the same UCI backend work without the GL.iNet panel.

This project is for people who want to manage their own routers and collect cellular signal metrics. It also handles a GL.iNet passthrough edge case: the router's LAN address can change while its logical management address stays the same. The package refreshes its own forwarding rules and restarts listeners on the new address.

**Status: experimental, v0.1.4.** Read the [compatibility matrix](docs/compatibility.md) before installation. Package installation and protocol tests run in disposable OpenWrt systems; installation, exporter and MCP were also tested on a physical GL-X2000 running 4.7.19. It is not a GL.iNet product or an officially supported extension.

## What you get

| Package | Purpose |
|---|---|
| `glinet-infrastructure` | UCI configuration, procd services, LAN-only IPv4 listeners, IPv6 guards, passthrough refresh, signal collector, diagnostics and verified updater |
| `glinet-infrastructure-mcp` | Pinned, statically built SSH Fleet binary for one supported CPU architecture |
| `gl-sdk4-ui-glinfra` | Native Applications entry and authenticated configuration page for compatible SDK4 firmware |
| `luci-app-glinfra` | LuCI → Services → Infrastructure; useful when the native panel is unavailable |

**MCP and managed metrics are off by default.** Installation does not grant SSH access or generate credentials. Explicit provisioning creates one local Ed25519 key and a random MCP token. The inventory contains only the router itself. No site addresses, cloud account, tunnel or external monitoring stack are included.

MCP is powerful: a client with the token can execute commands as **root**. Enable it only on a trusted management network and put remote access behind an authenticated HTTPS gateway. The origin uses HTTP and the upstream SSH client uses in-memory TOFU. See [security and access](docs/security.md).

## Install

1. Check `opkg print-architecture` and the [firmware limitations](docs/compatibility.md). This release supports `aarch64_cortex-a53`, `aarch64_cortex-a53_neon-vfpv4` and `x86_64` package targets with fw3/iptables. fw4/nftables and other architectures are rejected.
2. Download the packages, `SHA256SUMS` and `SHA256SUMS.sig` from [Releases](https://github.com/solarssk/openwrt-glinet-prometheus-ssh-mcp/releases). Verify the signature and checksums as shown in the [installation guide](docs/installation.md).
3. Install the backend and the matching MCP package; choose the native UI, LuCI, or both. Refresh the router panel. The upstream exporter dependency may enable its own loopback-only service; this package leaves that service's configuration alone.
4. Open **Applications → Infrastructure**, or **LuCI → Services → Infrastructure**. Select the management LAN device, then enable only the services you need. A logical management IPv4 is optional; leave it empty on ordinary routed LANs.
5. For MCP, click **Provision MCP credentials**, acknowledge root access, and enable MCP. The token stays in `/etc/glinfra/token`; read it locally to configure your gateway. It is never returned by the UI. Provisioning is repeatable without duplicate authorized keys.

There is no automatic production deployment. On an existing manually configured router, plan a migration first: do not run two exporters on the same address/port or duplicate a cellular collector. Do not mix upstream OpenWrt kernel packages into vendor firmware feeds.

## Configure, update and remove

Both web interfaces use the same validated backend. Applying settings keeps a previous configuration and restores it if managed listener health fails. UCI is also available for automation:

```sh
glinfra status
glinfra validate
# Send the COMPLETE desired configuration as JSON; see the configuration reference.
glinfra apply < desired-config.json
glinfra rollback-config
```

[Configuration reference](docs/configuration.md) · [Signed updates and rollback](docs/updates.md) · [Uninstall](docs/installation.md#uninstall)

Updates are explicit, versioned GitHub Releases. The router verifies an Ed25519/usign signature using a bundled public key, then verifies each selected IPK before installation. A previously verified package set is kept for rollback. There is no `curl | sh`, floating binary download, or unattended auto-upgrade.

## Build and contribute

Requirements: Go 1.26.12, Python 3, Lua 5.1, Node.js, ShellCheck and Docker. Go dependencies are taken from the pinned upstream vendor tree.

```sh
tools/build-fleet.sh arm64
python3 tools/build.py --arch aarch64_cortex-a53
tools/test.sh
tools/openwrt-test.sh aarch64_cortex-a53
```

Use `amd64` / `x86_64` for the other target. IPKs are deterministic archives in `dist/`. CI builds and tests all three package targets on native runners. A version tag triggers signing and publication only after all matrix jobs pass. [Test evidence and limitations](docs/testing.md) explain what these checks establish.

[Architecture](docs/architecture.md) · [Source provenance](docs/provenance.md) · [Changelog](CHANGELOG.md) · [Security policy](SECURITY.md)

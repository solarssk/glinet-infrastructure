# GL.iNet MCP and Metrics

[![CI](https://github.com/solarssk/glinet-mcp-metrics/actions/workflows/ci.yml/badge.svg)](https://github.com/solarssk/glinet-mcp-metrics/actions/workflows/ci.yml)
[![SonarQube](https://github.com/solarssk/glinet-mcp-metrics/actions/workflows/sonarqube.yml/badge.svg)](https://github.com/solarssk/glinet-mcp-metrics/actions/workflows/sonarqube.yml)
[![OpenSSF Scorecard](https://api.securityscorecards.dev/projects/github.com/solarssk/glinet-mcp-metrics/badge)](https://securityscorecards.dev/viewer/?uri=github.com/solarssk/glinet-mcp-metrics)

Expose Prometheus metrics from your router, including cellular signal metrics on compatible GL.iNet models. Optionally connect an MCP client for SSH administration. Configure both in **Applications → Infrastructure** in the GL.iNet admin panel, or use **Services → Infrastructure** in LuCI.

## Get started

**The first public release, 0.1.0, is in preparation.** Check [Releases](https://github.com/solarssk/glinet-mcp-metrics/releases) for signed IPKs and the [compatibility matrix](docs/compatibility.md) for tested firmware. The package requires OpenWrt with opkg and fw3/iptables.

1. SSH to your router and run `opkg print-architecture`. Check the package target and firmware against the compatibility matrix.
2. On your computer, download the release assets and verify the signed manifest. Copy the core IPK and the packages you want to the router.
3. Install the selected IPKs with `opkg`. Open **Infrastructure**, select your management LAN device, and enable the services you want. Both services start disabled.

[Follow the installation guide for exact commands, package selection, and first-run checks.](docs/installation.md)

| If you want… | Install |
|---|---|
| Prometheus metrics | `glinet-infrastructure` |
| The GL.iNet Applications page | Add `gl-sdk4-ui-glinfra` |
| The LuCI page | Add `luci-app-glinfra` |
| SSH MCP | Add `glinet-infrastructure-mcp` matching your router's opkg architecture |

SSH MCP can execute commands as **root**. Enable it only on a trusted management network and use an authenticated HTTPS gateway for remote access. [Security and access](docs/security.md)

## Operate and maintain

- [Configuration and UCI](docs/configuration.md)
- [Signed updates and rollback](docs/updates.md)
- [Remove the packages and optionally purge local state](docs/installation.md#uninstall)

## Build and contribute

Requirements include Go 1.26.12, Python 3, Lua 5.1, Node.js, ShellCheck and Docker. Go dependencies come from a pinned vendor tree.

```sh
tools/build-fleet.sh arm64
python3 tools/build.py --arch aarch64_cortex-a53
tools/test.sh
tools/openwrt-test.sh aarch64_cortex-a53
```

For x86-64, use `amd64` for the Fleet build and `x86_64` for the IPK. Packages are written to `dist/`. The [test matrix](docs/testing.md) records what CI and the hardware tests cover.

[Architecture](docs/architecture.md) · [Source provenance](docs/provenance.md) · [Changelog](CHANGELOG.md) · [License](LICENSE) · [Security policy](SECURITY.md)

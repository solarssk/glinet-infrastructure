# GL.iNet MCP and Metrics

[![CI](https://github.com/solarssk/glinet-mcp-metrics/actions/workflows/ci.yml/badge.svg)](https://github.com/solarssk/glinet-mcp-metrics/actions/workflows/ci.yml)
[![SonarQube](https://github.com/solarssk/glinet-mcp-metrics/actions/workflows/sonarqube.yml/badge.svg)](https://github.com/solarssk/glinet-mcp-metrics/actions/workflows/sonarqube.yml)
[![OpenSSF Scorecard](https://api.securityscorecards.dev/projects/github.com/solarssk/glinet-mcp-metrics/badge)](https://securityscorecards.dev/viewer/?uri=github.com/solarssk/glinet-mcp-metrics)

Expose Prometheus metrics from your router, including cellular signal metrics on compatible GL.iNet models. Optionally connect an MCP client for SSH administration. Configure both in **Applications → Infrastructure** in the GL.iNet admin panel, or use **Services → Infrastructure** in LuCI.

## Get started

1. [Check compatibility](docs/compatibility.md) for your router's opkg architecture and firmware. The backend requires opkg and fw3/iptables.
2. [Download, verify and install](docs/installation.md) the signed IPKs from GitHub Releases. Start with the core package and choose a panel for your firmware.
3. [Enable and test Prometheus](docs/installation.md#4-enable-and-test-prometheus) from your management network.
4. [Set up SSH MCP](docs/installation.md#5-optional-set-up-ssh-mcp) if you need remote administration. SSH MCP can run commands as **root**. Enable it only on a trusted management network.

## Operate your router

| I want to… | Guide |
|---|---|
| Change the management LAN, ports or modem collection | [Configuration and UCI](docs/configuration.md) |
| Install a newer release or recover a previous one | [Signed updates and rollback](docs/updates.md) |
| Remove the packages or delete retained credentials | [Uninstall](docs/installation.md#uninstall) |
| Understand access and credential handling | [Security and access](docs/security.md) |
| See which tests ran on actual hardware | [Tests and evidence](docs/testing.md) |

## Build and contribute

Requirements include Go 1.27.5, Python 3, Lua 5.1, Node.js, ShellCheck and Docker. Go dependencies come from a pinned vendor tree.

```sh
tools/build-fleet.sh arm64
python3 tools/build.py --arch aarch64_cortex-a53
tools/test.sh
tools/openwrt-test.sh aarch64_cortex-a53
```

For x86-64, use `amd64` for the Fleet build and `x86_64` for the IPK. Packages are written to `dist/`. The [test matrix](docs/testing.md) records what CI and the hardware tests cover.

[Architecture](docs/architecture.md) · [Source provenance](docs/provenance.md) · [Changelog](CHANGELOG.md) · [License](LICENSE) · [Security policy](SECURITY.md)

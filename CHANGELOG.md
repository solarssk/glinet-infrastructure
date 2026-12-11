# Changelog

## 0.1.1

- Build SSH Fleet with Go 1.27.5 to address GO-2026-7038.
- Configure the local MCP inventory host name in the GL.iNet panel, LuCI or UCI. Upgrades can retain a valid name from the previous generated inventory.

## 0.1.0

- Expose Prometheus router metrics and optional cellular signal metrics on the management LAN.
- Configure services in the GL.iNet Applications panel, LuCI, or UCI. SSH MCP requires explicit enablement, credentials, and acknowledgment of root command execution.
- Package the backend, UI extensions, and optional SSH MCP binary as OpenWrt IPKs. See the [firmware compatibility matrix](docs/compatibility.md) for available targets.
- Verify release signatures and package hashes before updates. Support configuration rollback, package rollback, and removal of package-owned resources.

# Changelog

## 0.1.0

- Expose Prometheus router metrics and optional cellular signal metrics on the management LAN.
- Configure services in the GL.iNet Applications panel, LuCI, or UCI. SSH MCP requires explicit enablement, credentials, and acknowledgment of root command execution.
- Package the backend, UI extensions, and optional SSH MCP binary as OpenWrt IPKs. See the [firmware compatibility matrix](docs/compatibility.md) for available targets.
- Verify release signatures and package hashes before updates. Support configuration rollback, package rollback, and removal of package-owned resources.

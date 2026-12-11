Version 0.1.1 adds a configurable MCP host name in the GL.iNet panel, LuCI and UCI. Upgrading can preserve a valid name from the previous generated localhost inventory. See the [migration and rollback notes](https://github.com/solarssk/glinet-mcp-metrics/blob/main/docs/updates.md#mcp-host-names-when-upgrading-from-010).

GL.iNet MCP and Metrics exposes Prometheus metrics on a router and adds optional SSH administration through MCP. Configure it under **Applications → Infrastructure** on compatible GL.iNet firmware or **Services → Infrastructure** in LuCI. Both services start disabled.

Before installing, check your firmware and opkg architecture, then verify the signed manifest and IPKs. The installation guide explains which packages to choose and how to verify the running services.

- [Installation and first-run checks](https://github.com/solarssk/glinet-mcp-metrics/blob/main/docs/installation.md)
- [Firmware compatibility](https://github.com/solarssk/glinet-mcp-metrics/blob/main/docs/compatibility.md)
- [Updates and rollback](https://github.com/solarssk/glinet-mcp-metrics/blob/main/docs/updates.md)

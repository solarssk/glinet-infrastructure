# Configuration

`/etc/config/glinfra`, section `main`, is the only service configuration. All switches default to `0`. The management address is empty; device defaults to `br-lan`. Ports default to metrics `9100`, MCP `8000`, local SSH `22`. The MCP inventory host defaults to `router`.

| Option | Meaning |
|---|---|
| `enabled` | Master service switch |
| `device` | Kernel device of the trusted management LAN, max 15 characters; no shell expressions |
| `management_ip` | Optional logical management IPv4, used for LAN-only DNAT to the current device address; not assigned to an interface |
| `metrics_enabled` | Start the Lua exporter on the current management-device IPv4 |
| `metrics_port` | Unique TCP port, 1024–65535 |
| `radio_enabled` | Enable the `modem.signal.get_signals` collector; requires metrics |
| `mcp_enabled` | Start SSH Fleet; requires provisioned credentials and explicit root acknowledgement |
| `mcp_host` | Name clients use to select the local SSH target. Start with an ASCII letter or digit and use at most 63 letters, digits, hyphens or underscores. |
| `mcp_port` | Unique TCP port, 1024–65535 |
| `mcp_ack_root` | Acknowledge arbitrary root commands through MCP |
| `ssh_port` | Local Dropbear/OpenSSH port, 1–65535; this package does not change the SSH daemon |

Example complete JSON for a metrics-only router, using the conventional `br-lan` device:

```json
{
  "enabled": "1",
  "device": "br-lan",
  "management_ip": "",
  "metrics_enabled": "1",
  "metrics_port": "9100",
  "radio_enabled": "0",
  "mcp_enabled": "0",
  "mcp_port": "8000",
  "mcp_host": "router",
  "mcp_ack_root": "0",
  "ssh_port": "22"
}
```

`glinfra apply` rejects unknown keys, non-string values, invalid ports/devices/addresses, conflicting ports and unacknowledged MCP. Omitted values revert to safe defaults, so pass the complete desired state. Pending UCI changes are rejected. Web forms send the full configuration.

Direct `uci set` + `uci commit glinfra` + `/etc/init.d/glinfra reload` is available for advanced use. It bypasses the transactional configuration snapshot; validate first and use `glinfra apply` when rollback matters. procd still validates before starting.

`glinfra status` reports sanitized board/firmware, modem availability, passthrough state, version and configuration. It does not report credentials. The inventory is generated in RAM with one localhost root entry using the configured name and SSH port. Set **MCP host name** in Infrastructure or change `glinfra.main.mcp_host` through UCI. Arbitrary remote inventories and arbitrary executable paths are deliberately not accepted.

## Apply settings over SSH

Save the complete JSON example above as `metrics.json` on the router. Adjust the device and port to your management LAN, then run:

```sh
glinfra apply < metrics.json
glinfra status
```

Use [the first-run metrics check](installation.md#4-enable-and-test-prometheus) to verify reachability. If you need to undo the change, run `glinfra rollback-config`.

## Cellular metrics

`glinet_modem_signal_query_success` distinguishes a missing/failed modem query from a successful signal response. Available fields include RSRP, RSSI, RSRQ, SINR, strength, timestamp and network type. Slot/type labels are constrained. No modem is reported as failure/absence, never as a fabricated zero signal. Use the timestamp to monitor freshness.

If another collector already emits `glinet_modem_*`, leave `radio_enabled=0` until the duplicate collector has been handled as part of an explicit migration. The package does not overwrite that collector or the stock exporter's service configuration.

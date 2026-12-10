# Install on a GL.iNet or OpenWrt router

Use a spare router for the first installation and keep independent administrator access. Download a versioned package set from [GitHub Releases](https://github.com/solarssk/glinet-mcp-metrics/releases).

## 1. Check your router

SSH to the router and run:

```sh
opkg print-architecture
```

Match an architecture listed by opkg to the [firmware compatibility matrix](compatibility.md). The published targets are `aarch64_cortex-a53`, `aarch64_cortex-a53_neon-vfpv4` and `x86_64`. The backend requires fw3/iptables. Install dependencies from the firmware's own feeds. If opkg cannot resolve a dependency, stop and check firmware compatibility.

## 2. Verify the packages on your computer

Download all six IPKs, `SHA256SUMS` and `SHA256SUMS.sig` from the same release into an empty directory. You will copy only the packages for your router in the next step. Put `release.pub` from an independently trusted checkout of this repository in that directory. Run both commands there with `usign` and GNU `sha256sum` available:

```sh
usign -V -p release.pub -m SHA256SUMS -x SHA256SUMS.sig &&
sha256sum -c SHA256SUMS
```

On macOS, use `shasum -a 256 -c SHA256SUMS` in place of `sha256sum -c SHA256SUMS`. Continue only if both checks pass. Use `usign -F -p release.pub` to print the public key fingerprint.

## 3. Copy and install the IPKs

Copy the core IPK and your selected optional IPKs to a dedicated directory on the router, such as `/tmp/glinfra-install`. Use one version across all packages.

| Package filename starts with | When to copy it |
|---|---|
| `glinet-infrastructure_` | Always. This provides the backend and metrics. |
| `gl-sdk4-ui-glinfra_` | For **Applications → Infrastructure** on compatible GL.iNet firmware. |
| `luci-app-glinfra_` | For **Services → Infrastructure** on LuCI with `luci-compat`. Both UI packages can coexist. |
| `glinet-infrastructure-mcp_` | For SSH MCP. Copy only the IPK whose architecture matches step 1. |

Commit or revert pending firewall UCI edits first. On the router, run:

```sh
cd /tmp/glinfra-install &&
opkg update &&
opkg install ./*.ipk
```

The native UI checks for the vendor OUI directories and `gl-session`. If that package refuses to install, use the LuCI IPK on supported firmware. Refresh the admin page to load the menu entry.

## 4. Configure and verify

- **Management LAN:** Select the device that serves your management network. Leave **Logical IPv4** empty unless an upstream device already routes that management address. Turn on **Enable services** when ready.
- **Prometheus:** Enable it, choose the metrics port (default `9100`), and optionally enable **Collect modem signals** when a supported modem is available.
- **SSH MCP:** If you installed the optional binary and need SSH MCP, use **Set up credentials**, review the root-access warning, acknowledge it, and enable SSH MCP. The client token is stored on the router at `/etc/glinfra/token`. See [security and access](security.md) before connecting a client.
- **Apply:** Click **Apply settings**. Check status with `glinfra status` on the router. For metrics, open `http://ROUTER_LAN_IP:9100/metrics` from the management LAN, replacing the address and port with your settings.

For later changes, see [configuration](configuration.md) and [signed updates and rollback](updates.md). The verified updater currently selects the matching MCP binary as part of the release set, even if you omitted it at first installation.

## 5. Connect your monitoring or MCP client

For Prometheus, add the router as a target on your Prometheus server. Replace `router.lan` and the port with the address and port reachable from that server.

```yaml
scrape_configs:
  - job_name: glinet
    static_configs:
      - targets: ["router.lan:9100"]
```

Check that the target is **UP**. Enable **Collect modem signals** only if you want cellular metrics and have a compatible modem.

For SSH MCP, configure a client that supports Streamable HTTP and custom headers. For example, use `http://router.lan:8000/mcp`, replacing `router.lan` with the router’s management address and `8000` with the configured MCP port. Set the `X-MCP-AUTH` header from the token stored on the router in `/etc/glinfra/token`. Keep that value in the client's secret store. For remote use, point the client at your authenticated HTTPS gateway and keep access to the HTTP origin restricted to the management network.

## Existing installations

Do not install over a manually configured service without planning the port and collector migration. This package does not disable pre-existing exporters, replace SSH configuration, remove old custom firewall chains or import production credentials. Identical `glinet_modem_*` collectors can cause duplicate metrics; leave radio collection off until the old custom collector is retired explicitly.

## Uninstall

Disable the master switch first, then remove the optional UI(s), binary and backend:

```sh
opkg remove gl-sdk4-ui-glinfra luci-app-glinfra glinet-infrastructure-mcp
opkg remove glinet-infrastructure
```

The backend's removal script stops its instances, removes its own firewall include/jumps/chains, disables autostart and removes only the exact authorized-key line it managed. It preserves unrelated SSH keys, firewall rules and dependent system packages. opkg may retain modified configuration. Secrets and cached releases stay under `/etc/glinfra` for deliberate recovery.

For complete removal, copy `tools/purge-router-state.sh` to the router **before** uninstalling, inspect it, then run:

```sh
sh ./purge-router-state.sh --delete-secrets-and-cache
```

The script refuses to purge while the backend is still installed. This deletes the package's configuration, token, SSH key and rollback cache. It does not remove shared dependencies or change a gateway registration; revoke that registration separately if you created one.

# Install on a GL.iNet or OpenWrt router

Use a spare router for the first installation and keep independent administrator access. Download a versioned package set from [GitHub Releases](https://github.com/solarssk/glinet-mcp-metrics/releases).

## 1. Check your router

SSH to the router and run:

```sh
cat /etc/openwrt_release
opkg print-architecture
```

Match an architecture listed by opkg to the [firmware compatibility matrix](compatibility.md). The published targets are `aarch64_cortex-a53`, `aarch64_cortex-a53_neon-vfpv4` and `x86_64`. The backend requires fw3/iptables. Install dependencies from the firmware's own feeds. If opkg cannot resolve a dependency, stop and check firmware compatibility.

## 2. Download and verify on your computer

Download all six IPKs, `SHA256SUMS` and `SHA256SUMS.sig` from the same release into an empty directory. You will copy only the packages for your router in the next step. Copy [keys/release.pub](../keys/release.pub) from an independently trusted checkout to that directory as `release.pub`. The IPK marked `all` is architecture-independent. Only the optional MCP binary needs a CPU-specific IPK. Run both commands there with `usign` and GNU `sha256sum` available:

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

From the verified download directory on your computer, use the commands below for a **GL-X2000 with the native panel and metrics**. Replace `router.lan` with your router's management address and set `version` to the release version without the `v` prefix. Adjust the two filenames using the table above. For SSH MCP, add its exact architecture-specific filename to the copy command. The `scp -O` option works with older Dropbear installations that lack SFTP.

```sh
router=router.lan
version=0.1.0
ssh "root@$router" 'mkdir -m 700 /tmp/glinfra-install' &&
scp -O "glinet-infrastructure_${version}-1_all.ipk" \
  "gl-sdk4-ui-glinfra_${version}-1_all.ipk" "root@$router:/tmp/glinfra-install/"
```

Use a fresh destination for each attempt. Commit or revert pending firewall UCI edits first. Then SSH to the router and run:

```sh
cd /tmp/glinfra-install &&
opkg update &&
opkg install ./*.ipk
```

The native UI checks for the vendor OUI directories and `gl-session`. If that package refuses to install, use the LuCI IPK on supported firmware. Refresh the admin page to load the menu entry.

## 4. Enable and test Prometheus

Services start disabled. In **Applications → Infrastructure** (GL.iNet) or **Services → Infrastructure** (LuCI):

1. Under **Management LAN**, select the router device connected to your trusted management network, commonly `br-lan`. Leave **Logical IPv4** empty unless an upstream device already routes a dedicated address to the router.
2. Turn on **Enable services** and **Enable Prometheus**. Keep the default port `9100` if it is free. Enable **Collect modem signals** only if you have a compatible modem and want cellular metrics.
3. Click **Apply settings**, reload the page and check that the settings persisted. For a CLI-only router, follow [Configuration and UCI](configuration.md).
4. On the router, run `glinfra status`. From a machine on the management LAN, open `http://router.lan:9100/metrics`, substituting your address and port. The response should contain metric samples.

![Infrastructure panel showing the Status, Management LAN and Prometheus cards with metrics enabled](images/infrastructure-metrics.png)

*Preview of the Infrastructure panel with example settings.*

In your Prometheus server configuration, add this job to the existing `scrape_configs` list. Use the address reachable from the Prometheus server.

```yaml
scrape_configs:
  - job_name: glinet
    static_configs:
      - targets: ["router.lan:9100"]
```

Reload Prometheus and confirm the target is **UP**. If it is down, test the endpoint from the Prometheus server and check the port, management LAN selection and firewall policy.

## 5. Optional: Set up SSH MCP

1. If you installed the optional MCP IPK, open the SSH MCP card and click **Set up credentials**. This creates a client token and a dedicated local SSH key.
2. Read [Security and access](security.md). Acknowledge root execution, turn on **Enable services** and **Enable SSH MCP**, then click **Apply settings**.
3. Configure an MCP client that supports Streamable HTTP and custom headers. On the management LAN, use `http://router.lan:8000/mcp` with your router's address and configured MCP port. Set `X-MCP-AUTH` to the token from `/etc/glinfra/token` and store it as a secret in the client. For remote use, connect through an authenticated HTTPS gateway.
4. Connect and confirm that the client can list the available tools.

![SSH MCP card showing the host name and the Set up credentials and Apply settings buttons](images/infrastructure-mcp.png)

*Preview of the SSH MCP card before credentials are created.*

For later changes, use [Configuration and UCI](configuration.md). For new releases, follow [Signed updates and rollback](updates.md).

## Existing installations

Do not install over a manually configured service without planning the port and collector migration. This package does not disable pre-existing exporters, replace SSH configuration, remove old custom firewall chains or import production credentials. Identical `glinet_modem_*` collectors can cause duplicate metrics; leave radio collection off until the old custom collector is retired explicitly.

## Uninstall

Disable the master switch and apply the change. Remove the optional packages you installed, followed by the backend. Omit lines for optional packages you did not install:

```sh
opkg remove gl-sdk4-ui-glinfra
opkg remove luci-app-glinfra
opkg remove glinet-infrastructure-mcp
opkg remove glinet-infrastructure
```

The backend's removal script stops its instances, removes its own firewall include/jumps/chains, disables autostart and removes only the exact authorized-key line it managed. It preserves unrelated SSH keys, firewall rules and dependent system packages. opkg may retain modified configuration. Secrets and cached releases stay under `/etc/glinfra` for deliberate recovery.

For complete removal, copy `tools/purge-router-state.sh` to the router **before** uninstalling, inspect it, then run:

```sh
sh ./purge-router-state.sh --delete-secrets-and-cache
```

The script refuses to purge while the backend is still installed. This deletes the package's configuration, token, SSH key and rollback cache. It does not remove shared dependencies or change a gateway registration; revoke that registration separately if you created one.

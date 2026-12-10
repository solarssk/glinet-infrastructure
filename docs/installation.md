# Installation and removal

Use a spare router for the first installation. Keep independent administrator access. The package does not configure tunnels, route advertisement, DNS, a Prometheus server or Cloudflare.

## Verify the download

Download all assets from one versioned GitHub Release. Get `keys/release.pub` from an independently trusted checkout of this repository, and install `usign` on the verifying machine or use the official OpenWrt rootfs as in the build tools.

```sh
usign -V -p release.pub -m SHA256SUMS -x SHA256SUMS.sig
sha256sum -c SHA256SUMS
```

A public key downloaded from the same untrusted source as a tampered release is not an independent trust root. The key fingerprint can be computed with `usign -F -p release.pub`. The initial trust decision is yours; subsequent router updates use the public key installed with the backend.

## Choose packages

Get the target from `opkg print-architecture`, not only `uname -m`. ARM64 has several incompatible OpenWrt package ABI labels; only published labels are accepted.

For ARM64 with the native GL.iNet page:

```sh
opkg update
opkg install ./glinet-infrastructure_0.1.2-1_all.ipk \
  ./glinet-infrastructure-mcp_0.1.2-1_aarch64_cortex-a53.ipk \
  ./gl-sdk4-ui-glinfra_0.1.2-1_all.ipk
```

Use the MCP IPK with the exact label returned by opkg, including `aarch64_cortex-a53_neon-vfpv4` where applicable. To install LuCI instead of the native page, replace the UI package with `luci-app-glinfra_0.1.2-1_all.ipk`. Both UI packages may coexist. For metrics-only use, the MCP binary package may be omitted on initial installation; the verified updater currently manages backend + matching MCP as a release set.

The native package's preinstall gate rejects missing OUI paths or missing `gl-session`. Its CGI still requires a current root session for every request. Use the LuCI fallback if that firmware contract is unavailable. Restarting/reloading vendor nginx is not part of package installation; refresh the browser first.

Commit or revert pending firewall UCI edits before installation; the installer refuses to combine them with its include. Package dependencies come from your firmware's configured feeds. Missing vendor dependencies are a compatibility failure; do not force-install an ABI mismatch or replace vendor core packages from an unrelated feed.

Open the web UI and select your actual management LAN device. The optional logical management IPv4 is useful only when an upstream router/gateway already routes traffic to that address. This package's DNAT does not create that route or assign that address.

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

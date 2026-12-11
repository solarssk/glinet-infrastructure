# Signed updates and recovery

## Before updating

Updates are manual. Start with a published version on [GitHub Releases](https://github.com/solarssk/glinet-mcp-metrics/releases). Each release provides IPKs, `SHA256SUMS` and a detached usign/Ed25519 signature. The installed updater trusts the public key in `/etc/glinfra/release.pub`.

On the router, check what is installed and how much space is available:

```sh
opkg print-architecture
opkg list-installed | grep -E '^(glinet-infrastructure|gl-sdk4-ui-glinfra|luci-app-glinfra)'
df -h /overlay /tmp
```

Keep a protected copy of `/etc/config/glinfra` and the signed assets for the version currently running. If you have those assets and have never used the updater, install that same version through the updater before moving to a newer version. This seeds the verified package cache so the next update has a previous package set to restore.

## Install a published update

For example, when a release tagged `v0.1.1` is published, these commands update a GL-X2000 using the native panel:

```sh
tag=v0.1.1
download_dir="/tmp/glinfra-${tag}"
glinfra-update download "$tag" "$download_dir" &&
glinfra-update install "$download_dir" aarch64_cortex-a53_neon-vfpv4 native
```

Use the published tag, an unused download directory and the architecture shown by opkg on your router. Choose `native` for the GL.iNet panel, `luci` for LuCI, or `core` for a router without either UI. The updater includes the matching MCP binary in each release set. Installing it does not enable SSH MCP. If both UIs are installed, remove the unused UI before upgrading or keep the signed assets for both versions. Install the second UI separately from the same signed release after verifying its manifest and package hash. If you later roll back, restore that UI separately as described below.

If the router cannot reach GitHub, run `tools/fetch-release.sh v0.1.1 DIRECTORY` on a workstation with GitHub CLI. Copy the download directory to the router and run the same `glinfra-update install` command.

After installation, run `glinfra status`, confirm the new version and check the services you use. Refresh your admin panel and scrape the metrics endpoint from the management LAN if metrics are enabled.

Verification occurs before opkg: valid signature, strict filenames, one release version, correct architecture, required package set, and matching SHA-256 for each selected payload. `opkg` verifies dependency availability/ABI as an additional check. Neither `--force-depends` nor `--force-overwrite` is used.

After installation the service restarts and checks that its procd instances own listeners at the expected address/ports. A listener failure triggers an attempt to restore the previous cached signed package set and its prior configuration. This checks service ownership/reachability, not upstream network/gateway behavior or full application health. All services disabled is a valid configuration.

## MCP host names when upgrading from 0.1.0

Version 0.1.1 stores the MCP target name in `glinfra.main.mcp_host`. If that setting is absent, installation imports a valid name from the current generated localhost inventory when available. An explicitly saved name takes precedence. The default is `router`.

If you customized the name on 0.1.0, keep a device backup before upgrading. An unmodified 0.1.0 package always generates `router`, so a cached package rollback to 0.1.0 cannot honor the new UCI setting. Restoring a previous site-specific startup customization requires the device backup. Rollback between versions supporting the setting restores the saved configuration, including the host name.

## Rollback

```sh
glinfra-update rollback
glinfra rollback-config
```

The first command reinstalls the previous verified package set with explicit downgrade permission; the second restores only the previous configuration. Rollback re-verifies signatures/hashes. Cache directory: `/etc/glinfra/rollback`.

Package rollback restores only the UI selected in the cached set. If you upgraded a second UI separately, verify its IPK against the signed manifest from the release you are rolling back to, then run `opkg install --force-downgrade /path/to/verified-ui.ipk` with that IPK. Confirm both installed UI versions match the restored backend.

**Initial direct installation has no previous verified package cache.** The first updater run seeds `current`; only the next successful update has an automatic `previous` release. Keep your original verified assets off-device for recovery. Rollback does not restore changes made outside this package, and is not guaranteed after power loss, a full filesystem or a failed dependency migration.

If automatic rollback cannot run, use independent SSH/console access, stop `/etc/init.d/glinfra`, verify the saved release signature/hashes on a trusted machine, reinstall its package set, restore `/etc/config/glinfra` from a protected backup and restart only after validation. If needed, remove the backend to clean its owned firewall rules. Do not flush vendor firewall tables.

Cache contains two release sets and can use tens of megabytes. Check free overlay space before upgrading. Cached configuration and credentials are private; do not upload them to issues.

## Maintainer release process

1. Update `VERSION`, changelog and release notes; run all tests for the three supported package targets.
2. Push a version tag matching `VERSION`. The CI matrix builds Fleet from a pinned commit, produces deterministic IPKs and runs real opkg/procd tests.
3. After the build matrix and SDK4 contract checks pass, CI signs the combined manifest with the dedicated `RELEASE_SIGNING_KEY` secret and verifies that signature against `keys/release.pub`.
4. CI publishes a normal release with the verified IPKs, checksums and signature.

Before tagging, maintainers can manually run **Build and verify** with the signing input enabled. Download the `signed-ipks` artifact for verification. A manual run cannot publish a release.

Keep the signing private key outside Git, releases, images and packages. Key replacement is a reviewed trust-root rotation, not an ordinary unsigned update.

# Signed updates and recovery

## Update from 0.1.0 to 0.1.1

On a GL-X2000 using **Applications → Infrastructure**, SSH to the router and run the commands below after [checking your backup and free space](#before-updating). If you want package rollback after this update, [cache 0.1.0 first](#cache-the-current-release-for-rollback).

```sh
glinfra-update download v0.1.1 /tmp/glinfra-v0.1.1 &&
glinfra-update install /tmp/glinfra-v0.1.1 aarch64_cortex-a53_neon-vfpv4 native
```

For another router or panel, use its [opkg architecture](compatibility.md) and [panel mode](#1-download-and-install-on-the-router). Then follow the [verification steps](#2-verify-the-update). Use a fresh download directory if an earlier attempt left files behind.

## Before updating

Updates are manual. Start with a published version on [GitHub Releases](https://github.com/solarssk/glinet-mcp-metrics/releases). Each release provides IPKs, `SHA256SUMS` and a detached usign/Ed25519 signature. The installed updater trusts the public key in `/etc/glinfra/release.pub`.

On the router, check what is installed and how much space is available:

```sh
opkg print-architecture
opkg list-installed | grep -E '^(glinet-infrastructure|gl-sdk4-ui-glinfra|luci-app-glinfra)'
df -h /overlay /tmp
```

Keep a protected copy of `/etc/config/glinfra` and the signed assets for the version currently running.

### Cache the current release for rollback

If you installed 0.1.0 directly with opkg, cache that same version before upgrading. The following example is for GL-X2000 with the native panel. Use a fresh directory and substitute your architecture and panel mode as needed.

```sh
glinfra-update download v0.1.0 /tmp/glinfra-v0.1.0 &&
glinfra-update install /tmp/glinfra-v0.1.0 aarch64_cortex-a53_neon-vfpv4 native
```

This runs the package installer on the current release and can restart enabled services. A successful update then moves the cached 0.1.0 set into the rollback slot. If you applied local patches to 0.1.0, keep a separate device backup to preserve them.

## 1. Download and install on the router

Choose the tag shown on [GitHub Releases](https://github.com/solarssk/glinet-mcp-metrics/releases), an unused download directory, and your opkg architecture. The example uses the GL-X2000 and native panel. Replace `vX.Y.Z` before running it.

```sh
tag=vX.Y.Z
download_dir="/tmp/glinfra-${tag}"
glinfra-update download "$tag" "$download_dir" &&
glinfra-update install "$download_dir" aarch64_cortex-a53_neon-vfpv4 native
```

| Mode | Use it for |
|---|---|
| `native` | GL.iNet Applications panel |
| `luci` | LuCI |
| `core` | No web panel |

Each mode installs the matching MCP binary. The existing MCP enable setting controls whether the service starts. For installations with both panels, the updater manages one panel. Verify the second panel's IPK against the same signed release manifest and install it separately after the update. Keep its former IPK if you need to roll it back.

If the router cannot reach GitHub, use the commands below from a checkout on a computer with GitHub CLI. Use the same published tag and replace `router.lan` with your router's management address. Then SSH to the router and run the install command above.

```sh
tag=vX.Y.Z
tools/fetch-release.sh "$tag" "glinfra-$tag" &&
scp -O -r "glinfra-$tag" root@router.lan:/tmp/
```

## 2. Verify the update

1. Run `glinfra status` and confirm the installed version.
2. Reload the admin panel and check the saved settings.
3. If you use Prometheus, verify that the target is **UP**. If you use SSH MCP, reconnect from your usual client and check that it can list its tools.

If you use SSH MCP and gave the router a custom target name, check **MCP host name** before reconnecting.

![SSH MCP card showing the MCP host name, port settings, credentials and restore controls](images/infrastructure-mcp.png)

*Preview of the Infrastructure panel with example settings.*

The updater checks the signature, filenames, release version, package set, architecture and SHA-256 hashes before running opkg. After installation, it checks that the managed instances own their expected listeners. On failure it attempts to restore the previous verified package set with its prior configuration. Check Prometheus and MCP separately because those clients can depend on routing and gateways outside the router.

## MCP host names when upgrading from 0.1.0

Version 0.1.1 stores the MCP target name in `glinfra.main.mcp_host`. If that setting is absent, installation imports a valid name from the current generated localhost inventory when available. An explicitly saved name takes precedence. The default is `router`.

If you customized the name on 0.1.0, keep a device backup before upgrading. An unmodified 0.1.0 package always generates `router`, so a cached package rollback to 0.1.0 cannot honor the new UCI setting. Restoring a previous site-specific startup customization requires the device backup. Rollback between versions supporting the setting restores the saved configuration, including the host name.

## Rollback

Choose the recovery command based on what changed.

| What changed | Command on the router |
|---|---|
| A package upgrade | `glinfra-update rollback` |
| A setting in the panel or through `glinfra apply` | `glinfra rollback-config` or **Restore previous** in the panel |

Package rollback re-verifies the previous signed package set in `/etc/glinfra/rollback` and explicitly permits its downgrade. Repeat the checks in [Verify the update](#2-verify-the-update) after recovery.

Package rollback restores only the UI selected in the cached set. If you upgraded a second UI separately, verify its IPK against the signed manifest from the release you are rolling back to, then run `opkg install --force-downgrade /path/to/verified-ui.ipk` with that IPK. Confirm both installed UI versions match the restored backend.

**Initial direct installation has no previous verified package cache.** The first updater run seeds `current`; only the next successful update has an automatic `previous` release. Keep your original verified assets off-device for recovery. Rollback does not restore changes made outside this package, and is not guaranteed after power loss, a full filesystem or a failed dependency migration.

If automatic rollback cannot run, use independent SSH/console access, stop `/etc/init.d/glinfra`, verify the saved release signature/hashes on a trusted machine, reinstall its package set, restore `/etc/config/glinfra` from a protected backup and restart only after validation. If needed, remove the backend to clean its owned firewall rules. Do not flush vendor firewall tables.

Cache contains two release sets and can use tens of megabytes. Check free overlay space before upgrading. Cached configuration and credentials are private; do not upload them to issues.

## Maintainer release process

1. Update `VERSION`, changelog and release notes; run all tests for the three supported package targets.
2. Push a version tag matching `VERSION`. The CI matrix builds Fleet from a pinned commit, produces deterministic IPKs and runs real opkg/procd tests.
3. After the build matrix and SDK4 contract checks pass, CI signs the combined manifest with the dedicated `RELEASE_SIGNING_KEY` secret and verifies that signature against `keys/release.pub`.
4. GoReleaser publishes a normal release with the verified IPKs, checksums and signature.

Before tagging, maintainers can manually run **Build and verify** with the signing input enabled. Download the `signed-ipks` artifact for verification. A manual run cannot publish a release.

Keep the signing private key outside Git, releases, images and packages. Key replacement is a reviewed trust-root rotation, not an ordinary unsigned update.

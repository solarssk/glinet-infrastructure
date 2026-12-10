# Signed updates and recovery

## Routine updates

There is no background auto-updater. Each release has a fixed version tag, IPKs for the supported targets, `SHA256SUMS` and a detached `SHA256SUMS.sig` signed with usign/Ed25519. The public verification key ships in `/etc/glinfra/release.pub`. Transport uses HTTPS, but payload trust comes from the signature.

On the router:

```sh
glinfra-update download v0.1.2 /tmp/glinfra-v0.1.2
glinfra-update install /tmp/glinfra-v0.1.2 aarch64_cortex-a53 native
```

Replace the version/architecture and select `native`, `luci` or `core` for your installed UI. `core` manages no UI. The updater does not remove an already installed UI; to keep an installed UI in step, select it. When both UIs are installed, verify and install the second UI IPK from the same signed manifest explicitly, or remove the unused UI before upgrading. Multi-UI release-set updates are not yet automatic.

Alternatively, `tools/fetch-release.sh v0.1.1 DIRECTORY` downloads on a workstation using GitHub CLI. Transfer the directory to the router and run the same verified installer. No GitHub token is needed on the router.

Starting with v0.1.1, the installer copies downloads into a private staging directory, re-verifies that snapshot, and passes only those private paths to opkg. Changes to the original download directory cannot substitute installed bytes.

Verification occurs before opkg: valid signature, strict filenames, one release version, correct architecture, required package set, and matching SHA-256 for each selected payload. `opkg` verifies dependency availability/ABI as an additional check. Neither `--force-depends` nor `--force-overwrite` is used.

After installation the service restarts and checks that its procd instances own listeners at the expected address/ports. A listener failure triggers an attempt to restore the previous cached signed package set and its prior configuration. This checks service ownership/reachability, not upstream network/gateway behavior or full application health. All services disabled is a valid configuration.

## Rollback

```sh
glinfra-update rollback
glinfra rollback-config
```

The first command reinstalls the previous verified package set with explicit downgrade permission; the second restores only the previous configuration. Rollback re-verifies signatures/hashes. Cache directory: `/etc/glinfra/rollback`.

**Initial direct installation has no previous verified package cache.** The first updater run seeds `current`; only the next successful update has an automatic `previous` release. Keep your original verified assets off-device for recovery. Rollback does not restore changes made outside this package, and is not guaranteed after power loss, a full filesystem or a failed dependency migration.

If automatic rollback cannot run, use independent SSH/console access, stop `/etc/init.d/glinfra`, verify the saved release signature/hashes on a trusted machine, reinstall its package set, restore `/etc/config/glinfra` from a protected backup and restart only after validation. If needed, remove the backend to clean its owned firewall rules. Do not flush vendor firewall tables.

Cache contains two release sets and can use tens of megabytes. Check free overlay space before upgrading. Cached configuration and credentials are private; do not upload them to issues.

## Maintainer release process

1. Update `VERSION`, changelog and release notes; run all tests on both supported targets.
2. Push a version tag matching `VERSION`. The CI matrix builds Fleet from a pinned commit, produces deterministic IPKs and runs real opkg/procd tests.
3. Only after both jobs pass, CI signs the combined manifest with the dedicated `RELEASE_SIGNING_KEY` secret and verifies that signature against `keys/release.pub`.
4. CI publishes a normal release with the verified IPKs, checksums and signature.

Before tagging, maintainers can manually run **Build and verify** with the signing input enabled. Download the `signed-ipks` artifact for verification. A manual run cannot publish a release.

Keep the signing private key outside Git, releases, images and packages. Key replacement is a reviewed trust-root rotation, not an ordinary unsigned update.

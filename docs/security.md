# Security and access

MCP provides administrative execution, not a read-only monitoring API. Its only inventory host is local root; this limits the target list, **not what root commands can do**. Deploy remote access through an authenticated HTTPS gateway and an appropriate operator approval policy.

- Master switch, MCP, metrics and radio start disabled in the package configuration.
- SSH Fleet is pinned at v0.1.3, commit `f4263162416d5ae5d1af543433c0b7e12fd1b283`, rebuilt from its vendored sources with CGO disabled. An empty token cannot start the managed MCP instance.
- The 256-bit token and Ed25519 private key use mode 600 under a mode-700 directory. The private key remains on the router. The managed authorized-key entry disables port forwarding, agent forwarding and PTY; it still permits noninteractive root commands.
- Upstream Fleet uses in-memory SSH TOFU, not persistent known-host pinning. This is acceptable only within the stated localhost trust model; a future hardened SSH backend should pin the local server key persistently.
- The HTTP origin is not TLS. Anyone who can reach the trusted management LAN and obtain the token can use it. Firewall RETURN preserves policy; configure LAN segmentation/source ACLs separately.
- IPv4 binds to the current configured management-device address; non-management interfaces are dropped at the service ports. IPv6 ports are dropped and no IPv6 listener is launched. The operator must select the correct LAN device.
- Native configuration requests require a current root `gl-session` session through a custom header. Cookie-only requests, unknown sessions and non-root sessions fail. State changes use POST, strict JSON and bounded request size. No permissive CORS is added.
- The UI never returns the MCP token, SSH key or request headers. Provisioned secrets are not stored in UCI, diagnostic JSON, releases or repository files.
- Signed updates use a bundled Ed25519/usign public key plus SHA-256 payload checks. Plain checksum files alone are not trusted. Do not use opkg `--force-signature` as a substitute: this is a signed release manifest, not an opkg feed.

`opkg remove` revokes the exact managed authorized-key line but retains private state for deliberate recovery. The explicit purge script deletes it after package removal. Protected backups must be handled as credentials. The release signing key is never part of a package or repository; repository CI uses a dedicated secret. Key rotation must be reviewed as a trust-root change.

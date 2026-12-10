Experimental release: independent UCI/procd backend, optional pinned SSH Fleet, Lua modem metrics, passthrough origin refresh, native SDK4 Applications page, LuCI fallback and signed release updates.

Package targets: aarch64_cortex-a53 and x86_64; fw3/iptables only. Hardware acceptance remains pending. Native SDK4 menu/loader contract was checked against official MT3000 4.8.1; this does not certify other vendor firmware or prove a live browser session cycle. See README and docs/compatibility.md before installation.

MCP is disabled by default and grants root execution when explicitly enabled. Production routers are not modified automatically. Verify SHA256SUMS.sig with keys/release.pub before installation.

Version 0.1.1 installs exclusively from a private reverified snapshot and keeps the previous rollback cache when staging fails. It supersedes the initial 0.1.0 prerelease.

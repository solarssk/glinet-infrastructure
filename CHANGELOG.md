# Changelog

## 0.1.6 — 2026-12-10

Use the full SDK4 content area for the outer card and bound the inner form to 635 px. Package the stylesheet under a content-specific URL so views never reuse a stale stylesheet.

## 0.1.5 — 2026-12-10

Use the SDK4 title and buttons, and size settings rows to match the firmware’s compact configuration views.

## 0.1.4 — 2026-12-10

Restyle the native Infrastructure page with SDK4 theme colors, service cards and clearer configuration actions.

## 0.1.3 — 2026-12-10

Generate Ed25519 credentials through OpenSSL so MCP does not require the OpenSSH keygen package on GL-X2000 firmware.

## 0.1.2 — 2026-12-10

Add the GL-X2000 package architecture, update the Go toolchain and SSH cryptography dependencies, and add repository quality checks. Physical router acceptance is pending.

## 0.1.1 — 2026-12-10

Install updates from a private, reverified snapshot so changes to a download directory cannot replace payload bytes after verification. Preserve the existing rollback cache if staging verification fails.

## 0.1.0 — 2026-12-10

Initial experimental release: standalone validated UCI/procd backend, opt-in root SSH MCP, Prometheus/cellular collector, address reconciliation after passthrough, SDK4 Applications and LuCI configuration, signed IPKs, cached release rollback and owned-resource cleanup. Two explicitly supported build targets; hardware acceptance remains pending.

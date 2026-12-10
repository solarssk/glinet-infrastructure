# Development
Read README.md and docs/compatibility.md. Never deploy to a router without a separate acceptance request. No keys, tokens, production addresses, raw inventories or private backups in Git. Keep backend independent of either UI. Every release must pass tests, package inspection and signed-manifest verification. Hardware acceptance and mocked tests are different evidence. Do not silently expand the architecture or firmware support matrix.

## Repository standard

This repository follows the solarssk engineering standard: https://github.com/solarssk/playbook
Tier: 2 (distributable router package handling administrator credentials).

Panel iteration is pre-release work. Do not cut tags, change the package version,
or publish a release for UI iterations. The intended first finished release
is 0.1.0, after the maintainer accepts the result.

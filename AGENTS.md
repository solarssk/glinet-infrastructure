# Development
Read README.md and docs/compatibility.md. Never deploy to a router without a separate acceptance request. No keys, tokens, production addresses, raw inventories or private backups in Git. Keep backend independent of either UI. Every release must pass tests, package inspection and signed-manifest verification. Hardware acceptance and mocked tests are different evidence. Do not silently expand the architecture or firmware support matrix.

## Repository standard

This repository follows the solarssk engineering standard: https://github.com/solarssk/playbook
Tier: 2 (distributable router package handling administrator credentials).

Keep package versions unchanged for UI-only iterations. Set the target package
version when the maintainer explicitly requests release preparation. Create a
tag or publish a release only when the maintainer authorizes publication.

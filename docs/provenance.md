# Source provenance

The original, actually deployed scripts were read from `recmediapl/pl-waw-marywilska-62`, commit `127f5410d0cf18ff0ede9083d8837eac42054fe2`, directory `05-siec/rt02-dc01/router`. That private operational repository is not required to build or use this project.

| Original input | Adaptation here |
|---|---|
| `start-ssh-mcp.sh` + `inventory.yaml` | `run`, explicit credential checks, pinned Fleet IPK, generated localhost-only RAM inventory |
| `glinet_lte.lua` | `glinfra_lte.lua`, same UBUS collector and metric names, opt-in collection |
| `refresh-origin.sh` | Configurable address/device/ports, owned chain names, IPv6 guard, serialization and cleanup |
| `99-zz-rt02-origin` | `99-zz-glinfra-origin`, retains ordering after vendor passthrough hooks and busy-marker handling |
| `rt02-metrics`, `rt02-ssh-mcp` | One independent UCI/procd service with two named instances |
| Device README and repository instructions | Acceptance boundaries, secret hygiene, production isolation and explicit rollback |

No tokens, SSH keys, device fingerprints, location IPs, cloud resource IDs, tunnel configuration or raw production inventories were copied. The source's old one-off IP migration rule was intentionally removed. Documentation describes reusable behavior rather than the owner's deployment.

SSH Fleet: [inhuman/mcp-ssh-fleet](https://github.com/inhuman/mcp-ssh-fleet/tree/f4263162416d5ae5d1af543433c0b7e12fd1b283), MIT. Its license and vendored dependency notices accompany the binary package.

The native extension mechanism was researched in [gl-sdk4-plugin-kit](https://github.com/go-wombat/gl-sdk4-plugin-kit/tree/570ac6596c12a507b41969002acf455e2206c271), [SSH key management](https://github.com/DigitalCyberSoft/glinet-sshkeymanagement/tree/5176aac9b7c8a05f5af89ed843c34c100383c9ce) and the official MT3000 firmware. The implementation uses its own small Vue render component and Lua CGI; no third-party JS SDK or injector is bundled and vendor assets are not redistributed.

The build applies [a pinned Go dependency patch](../patches/fleet-dependencies.patch) to the upstream manifest, verifies modules against go.sum and regenerates the vendor tree before compiling.

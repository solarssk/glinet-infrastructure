# Architecture

See [installation](installation.md) for router setup and [configuration](configuration.md) for the settings shared by all three interfaces.

```mermaid
flowchart TD
    GL["GL.iNet admin panel"] --> CGI["Plugin CGI checks root session"]
    CGI --> Apply["Configuration validator"]
    LuCI["Authenticated LuCI form"] --> Apply
    CLI["Local glinfra CLI"] --> Apply
    Apply --> UCI["UCI configuration and rollback snapshot"]
    UCI --> Procd["procd supervision"]
    Procd --> Guard["Install management LAN firewall guards"]
    Guard --> Metrics["Lua Prometheus exporter"]
    Guard --> MCP["Optional token-authenticated SSH MCP"]
    Prom["Prometheus server on management LAN"] --> Metrics
    Client["MCP client on management LAN"] --> MCP
    MCP --> SSH["Local SSH server"]
```

## Service lifecycle

The backend does not import the GL.iNet UI. UI package removal leaves services configurable through UCI/CLI. procd supervises named instances, limits restart loops and receives config reload triggers. Startup installs guards before starting listeners and refuses a missing management address instead of binding a wildcard.

`99-zz-glinfra-origin` runs after vendor passthrough hooks and skips the vendor busy marker. The firewall include also restores rules after fw3 reload. Reconciliation checks listeners and restarts the managed service when the management device acquired a new address. It uses a lock, releases that lock before init restart, and never modifies vendor scripts.

Owned chains: `GLINFRA_GUARD`, `GLINFRA_TRANSITION` (temporary fail-closed guard) and `GLINFRA_DNAT`. Fixed jump rules make cleanup independent of edited UCI port values. Reconciliation is idempotent. Guard RETURN preserves existing LAN policy; it does not open a firewall zone. This project cannot guarantee that vendor code never temporarily rewrites firewall state; reboot/reconnect packet-level testing is required on each supported vendor firmware.

Credentials live under `/etc/glinfra`, root-only. They are generated locally on explicit provisioning. No GitHub or gateway credential is needed on the router. Firmware replacement, storage exhaustion and power loss during opkg are outside atomic rollback guarantees; keep a protected off-device backup and recovery access.

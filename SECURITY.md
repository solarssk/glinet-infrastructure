# Security policy

Do not put credentials or production configurations in public issues. Report a suspected vulnerability through [GitHub private vulnerability reporting](https://github.com/solarssk/glinet-mcp-metrics/security/advisories/new). If that option is unavailable, contact the maintainer privately before publishing exploit details.

Security fixes are developed on the `main` branch. MCP is an administrative root-execution feature; expected root command execution by an authorized client is not an isolation guarantee. Authentication bypass, unexpected WAN exposure, credential disclosure and unverified update execution are in scope. See docs/security.md for the intended boundaries.

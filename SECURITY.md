# Security policy

Do not put credentials or production configurations in public issues. Report a suspected vulnerability through GitHub private vulnerability reporting for this repository. If that option is unavailable, contact the maintainer privately before publishing exploit details.

The current experimental release is maintained on main. MCP is an administrative root-execution feature; expected root command execution by an authorized client is not an isolation guarantee. Authentication bypass, unexpected WAN exposure, credential disclosure and unverified update execution are in scope. See docs/security.md for the intended boundaries.

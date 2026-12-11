## Contributing

Use the build and test commands in the README. Report firmware, package architecture and the test environment. Keep router addresses, credentials and production configurations out of issues and patches.

Describe documentation impact in each pull request. Follow the [solarssk engineering standard](https://github.com/solarssk/playbook).

Run `npm ci --ignore-scripts` and `npm run test:fuzz` to exercise the native
panel's settings serialization with generated inputs. The test output reports
the failing seed and shrink path if it finds a regression.

The tag-triggered release job uses GoReleaser to upload the already-built IPKs,
`SHA256SUMS`, and its detached signature. The CI signing job produces and
verifies the manifest before publication. For a signed build without publication,
run **Build and verify** manually with **Sign packages for verification** selected.

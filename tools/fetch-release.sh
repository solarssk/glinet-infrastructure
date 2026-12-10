#!/bin/sh
# Run on a workstation with GitHub CLI. No GitHub credential is stored on the router.
set -eu
case "${1:-}" in v[0-9]*.[0-9]*.[0-9]*) tag=$1 ;; *) echo 'Usage: fetch-release.sh vX.Y.Z directory' >&2; exit 1 ;; esac
if ! printf '%s\n' "$tag" | grep -Eq '^v[0-9]+\.[0-9]+\.[0-9]+$'; then
 echo 'Invalid release tag' >&2
 exit 1
fi
[ -n "${2:-}" ] || exit 1
mkdir -p "$2"
gh release download "$tag" --repo solarssk/openwrt-glinet-prometheus-ssh-mcp --dir "$2" --pattern '*.ipk' --pattern SHA256SUMS --pattern SHA256SUMS.sig
# On router: glinfra-update install <downloaded-directory> <architecture> core|native|luci

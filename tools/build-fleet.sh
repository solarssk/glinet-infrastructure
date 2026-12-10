#!/bin/sh
set -eu
case "${1:-}" in arm64|amd64) arch=$1 ;; *) echo 'Usage: build-fleet.sh arm64|amd64' >&2; exit 1 ;; esac
ROOT=$(CDPATH='' cd -- "$(dirname "$0")/.." && pwd)
mkdir -p "$ROOT/build"
SRC="$ROOT/build/mcp-ssh-fleet"
if [ ! -d "$SRC/.git" ]; then
 git clone --no-checkout https://github.com/inhuman/mcp-ssh-fleet.git "$SRC"
fi
git -C "$SRC" checkout --force --detach f4263162416d5ae5d1af543433c0b7e12fd1b283
[ "$(git -C "$SRC" rev-parse HEAD)" = f4263162416d5ae5d1af543433c0b7e12fd1b283 ]
cd "$SRC"
git apply --unidiff-zero "$ROOT/patches/fleet-dependencies.patch"
export GOTOOLCHAIN=local
go mod vendor
CGO_ENABLED=0 GOOS=linux GOARCH="$arch" go build -mod=vendor -trimpath -buildvcs=false -ldflags='-s -w -buildid= -X main.version=0.1.3' -o "$ROOT/build/mcp-ssh-fleet-$arch" ./cmd/mcp-ssh-fleet

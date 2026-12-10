#!/bin/sh
set -eu
ROOT=$(CDPATH='' cd -- "$(dirname "$0")/.." && pwd)
cd "$ROOT"
LUA_PATH='./files/usr/lib/lua/?.lua;;' lua tests/config.lua
lua tests/auth.lua
lua tests/collector.lua
node tests/ui.cjs
python3 -m unittest discover -s tests -p 'test_*.py' -v
shellcheck -S warning -P . files/usr/libexec/glinfra/*.sh files/usr/libexec/glinfra/run files/usr/libexec/glinfra/health files/usr/libexec/glinfra/provision files/usr/libexec/glinfra/remove-key files/usr/sbin/* tools/*.sh

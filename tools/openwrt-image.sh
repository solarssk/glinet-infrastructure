#!/bin/sh
set -eu
case "${1:-}" in
 aarch64_cortex-a53|aarch64_cortex-a53_neon-vfpv4) target=armvirt/64; file=openwrt-21.02.7-armvirt-64-default-rootfs.tar.gz; hash=2414bd4d228e1a4b00ed3c08e04c5864d21d58de66406cafe8f24df682a76e77 ;;
 x86_64) target=x86/64; file=openwrt-21.02.7-x86-64-rootfs.tar.gz; hash=876f179f0bfde1f3e578814856a0e3518b1a7b6892090f7e855b94f61dbcd5e9 ;;
 *) exit 1 ;;
esac
mkdir -p build
if [ ! -f "build/$file" ]; then
 curl --fail --location --retry 4 --retry-delay 3 --connect-timeout 20 --max-time 120 --proto '=https' -o "build/$file" "https://archive.openwrt.org/releases/21.02.7/targets/$target/$file"
fi
printf '%s  %s\n' "$hash" "build/$file" | sha256sum -c -
docker import "build/$file" "glinfra-openwrt:$1" >/dev/null

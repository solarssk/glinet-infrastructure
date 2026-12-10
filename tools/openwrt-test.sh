#!/bin/sh
set -eu
arch=${1:?architecture required}
./tools/openwrt-image.sh "$arch"
docker run --rm --cap-add NET_ADMIN -v "$PWD:/work" -e TEST_ARCH="$arch" "glinfra-openwrt:$arch" /bin/sh /work/tests/openwrt.sh

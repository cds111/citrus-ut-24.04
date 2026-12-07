#!/bin/bash
set -xe

# Local build wrapper: it clones the shared build tools (if they are not
# present yet) and hands over to them. The tools read ./deviceinfo from the
# current directory and produce out/ (boot.img, dtbo.img, recovery.img and
# device_citrus.tar.xz).
#
# Requirements on the host (Ubuntu 22.04 / Debian, x86_64):
#   sudo apt install bc bison build-essential ca-certificates cpio curl flex \
#        git kmod libssl-dev libtinfo5 lz4 python2 python3 sudo unzip wget \
#        xz-utils
# and for the super image: lpmake (from the Android OTA tools).

[ -d build ] || git clone -b main \
    https://gitlab.com/ubports/porting/community-ports/halium-generic-adaptation-build-tools.git build

./build/build.sh "$@"

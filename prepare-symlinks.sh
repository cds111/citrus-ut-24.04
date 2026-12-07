#!/bin/bash
# Creates the two symbolic links that the overlay needs.
#
# On a Linux host (or in a Linux container) the files can simply be checked out
# as symlinks from git. When the tree was checked out on a system that does not
# support symlinks (Windows without developer mode), the links are stored as
# plain files that contain the link target - this script replaces them with
# real symlinks.
#
# Run it once before building:
#     ./prepare-symlinks.sh

set -e

HERE="$(cd "$(dirname "$(realpath "$0")")" && pwd)"

make_link() {
    local path="$1" target="$2"
    if [ -L "$path" ]; then
        echo "$path is already a symlink"
        return
    fi
    if [ -f "$path" ] && [ "$(cat "$path")" != "$target" ]; then
        echo "$path contains unexpected content, refusing to overwrite" 1>&2
        exit 1
    fi
    rm -f "$path"
    mkdir -p "$(dirname "$path")"
    ln -s "$target" "$path"
    echo "created $path -> $target"
}

# lxc-android-config looks for the device hacks in both locations
make_link "$HERE/overlay/system/usr/lib/lxc-android-config/device-hacks" \
    "../../share/halium-overlay/usr/libexec/lxc-android-config/device-hacks"

# Neutralise the Qualcomm USB init script of the vendor
make_link "$HERE/overlay/system/usr/share/halium-overlay/vendor/etc/init/hw/init.qcom.usb.rc" \
    "/dev/null"

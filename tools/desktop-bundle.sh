#!/bin/bash
# Run in the build environment before installing any GUI packages in the chroot.
set -euo pipefail
p=$(cd "$(dirname "$0")/.." && pwd)
: "${WORK:=$p/work}"
r=$WORK/rootfs
test -f "$r/etc/x2-debian"
read -r -a packages <"$p/desktop/packages"
temp=$(mktemp -d)
trap 'rm -rf -- "$temp"' EXIT
dir=$temp/x2-desktop
mkdir -p "$dir"
chroot "$r" apt-get update
chroot "$r" apt-get clean
chroot "$r" apt-get --download-only -y --no-install-recommends install "${packages[@]}"
cp "$r"/var/cache/apt/archives/*.deb "$dir/"
cp "$p"/desktop/{install.sh,setup.sh,home.py} "$dir/"
(cd "$dir"; sha256sum *.deb setup.sh home.py > SHA256SUMS)
tar -C "$temp" -cf "$p/out/desktop.tar" x2-desktop
sha256sum "$p/out/desktop.tar"

#!/bin/bash
# Create a new root under WORK, never mount a phone or write a partition.
set -euo pipefail
p=$(cd "$(dirname "$0")/.." && pwd)
: "${WORK:=$p/work}"
[[ $EUID == 0 && $WORK = /* && ${1:-} =~ ^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$ ]] || { echo 'Supply lowercase PARTUUID of system; run as root with absolute WORK'; exit 1; }
mkdir -p "$WORK" "$p/out"
r=$WORK/rootfs
test ! -e "$r" || { echo "Use a fresh WORK directory."; exit 1; }
debootstrap --arch=arm64 --variant=minbase --include=busybox-static,iproute2,udev,kmod,ca-certificates,systemd-sysv trixie "$r" "${MIRROR:-https://deb.debian.org/debian}"
chroot "$r" dpkg --audit
test -x "$r/sbin/init"
test -x "$r/usr/bin/busybox"
printf 'PARTUUID=%s / ext4 noatime,errors=remount-ro 0 0\n' "$1" >"$r/etc/fstab"
echo leeco-x2 >"$r/etc/hostname"
printf '127.0.0.1 localhost\n127.0.1.1 leeco-x2\n::1 localhost ip6-localhost ip6-loopback\n' >"$r/etc/hosts"
echo 'LeEco X2 Debian 13 ARM64' >"$r/etc/x2-debian"
echo 'X2-Debian-USB 13 ARM64' >"$r/etc/issue"
: >"$r/etc/machine-id"
mkdir -p "$r/var/log/journal" "$r/usr/local/sbin" "$r/etc/systemd/system/multi-user.target.wants"
install -m755 "$p/rootfs/x2-console" "$p/rootfs/x2-login" "$r/usr/local/sbin/"
install -m644 "$p/rootfs/x2-console.service" "$r/etc/systemd/system/"
ln -s ../x2-console.service "$r/etc/systemd/system/multi-user.target.wants/"
ln -sf /usr/lib/systemd/system/multi-user.target "$r/etc/systemd/system/default.target"
chroot "$r" passwd root
umask 077
tar --numeric-owner --exclude='./var/cache/apt/archives/*.deb' --exclude='./var/lib/apt/lists/*' --exclude='./dev/*' --exclude='./proc/*' --exclude='./sys/*' --exclude='./run/*' --exclude='./etc/resolv.conf' --exclude='./var/log/*' -C "$r" -czf "$p/out/base.tgz" .

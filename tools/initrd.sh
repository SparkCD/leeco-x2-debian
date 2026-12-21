#!/bin/bash
set -eu -o pipefail
cd "$(dirname "$0")/.."
[[ $EUID = 0 ]] || { echo "Need root for /dev/console"; exit 1; }
[[ ${1:-} = edl || ${1:-} = probe || ${1:-} =~ ^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$ ]] || { echo "Supply lowercase system PARTUUID"; exit 2; }
bb=${2:?path to arm64 static busybox}
aarch64-linux-gnu-readelf -h "$bb"|grep -q 'Machine:.*AArch64'
if aarch64-linux-gnu-readelf -l "$bb"|grep INTERP; then echo "BusyBox must be static"; exit 2; fi
mkdir -p out
t=$(mktemp -d)
trap 'rm -rf -- "$t"' EXIT
mkdir -p "$t"/{bin,dev,proc,sys,newroot}
install -m755 "$bb" "$t/bin/busybox"
for a in sh mount cat grep sed seq sleep switch_root; do ln -s busybox "$t/bin/$a"; done
mknod "$t/dev/console" c 5 1
aarch64-linux-gnu-gcc -static -Os -s initramfs/recovery.c -o "$t/bin/x2-recovery"
if [ "$1" = probe ]; then
    cp initramfs/probe "$t/init"
elif [ "$1" = edl ]; then
    cp initramfs/init.9008 "$t/init"
else
    sed "s/@ROOT_PARTUUID@/$1/" initramfs/init.in >"$t/init"
fi
if [ "$1" != probe ]; then
    fw=${X2_FW:-$PWD/out/firmware}
    for f in ath10k/QCA6174/hw3.0/{firmware-6.bin,board.bin} regulatory.db regulatory.db.p7s; do
        install -Dm644 "$fw/$f" "$t/lib/firmware/$f"
    done
    (cd "$t/lib/firmware"; sha256sum -c "$OLDPWD/kernel/wifi.sha256")
fi
chmod 755 "$t/init"
(cd "$t"; find . -print0 |sort -z|cpio --null -o -H newc --quiet |gzip -n -1) >out/initrd.gz

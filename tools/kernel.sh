#!/bin/bash
set -euo pipefail
p=$(cd "$(dirname "$0")/.." && pwd)
: "${WORK:=$p/work}"
: "${VERSION:=7.3.10}"
mkdir -p "$WORK"
cd "$WORK"
tree="$PWD/linux-$VERSION"
if [ ! -d "$tree" ]; then
 tarball=linux-$VERSION.tar.xz
 if [ "$VERSION" = 7.3.10 ]; then
   SHA256=42d0e97a7573f377b98f372b69a71c4e7551c9694937917134f076d4961030a1
 fi
 : "${SHA256:?Set upstream tarball SHA256}"
 if [ ! -f "$tarball" ]; then
   curl -fL --retry 3 "https://cdn.kernel.org/pub/linux/kernel/v${VERSION%%.*}.x/$tarball" -o "$tarball.tmp"
   mv "$tarball.tmp" "$tarball"
 fi
 echo "$SHA256  $tarball" | sha256sum -c -
 tar -xf "$tarball"
fi
cd "$tree"
export ARCH=arm64 CROSS_COMPILE=aarch64-linux-gnu-
if [ ! -f .x2-patched ]; then
 patch -p1 --batch --forward --fuzz=0 --dry-run <"$p/kernel/x2.patch"
 patch -p1 --batch --forward --fuzz=0 <"$p/kernel/x2.patch"
 sha256sum "$p/kernel/x2.patch" |cut -d' ' -f1 >.x2-patched
else
 test "$(cat .x2-patched)" = "$(sha256sum "$p/kernel/x2.patch" |cut -d' ' -f1)" || { echo "Patch changed. Use a fresh WORK directory."; exit 2; }
fi
b=arch/arm64/boot
cat "$p/kernel/"{msm8996-leeco-x2.dts,x2-usb.dtsi,x2-display.dtsi} > "$b/dts/qcom/msm8996-leeco-screen.dts"
test -e .config || cp "$p/kernel/x2.config" .config
make olddefconfig
for sym in EXT4_FS SCSI_UFS_QCOM USB_G_SERIAL DRM_MSM DRM_MSM_DPU DRM_MSM_DSI DRM_MSM_DSI_14NM_PHY BACKLIGHT_QCOM_WLED I2C_QUP RMI4_CORE RMI4_I2C RMI4_F12 INPUT_EVDEV; do
 grep -qx "CONFIG_$sym=y" .config || { echo "Missing built-in CONFIG_$sym"; exit 1; }
done
make -j"${JOBS:-8}" Image qcom/msm8996-leeco-screen.dtb
mkdir -p "$p/out"
cp "$b/Image" "$p/out/Image"
cp "$b/dts/qcom/msm8996-leeco-screen.dtb" "$p/out/x2.dtb"
cp .config "$p/out/kernel.config"

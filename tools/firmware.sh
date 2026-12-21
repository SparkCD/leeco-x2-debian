#!/bin/bash
# Input is a directory with extracted Debian .debs and two X2 board files.
set -euo pipefail
src=$(realpath "${1:?directory with usr/lib/firmware, usr/bin, a530_zap.elf and bdwlan30.bin}")
cd "$(dirname "$0")/.."
fw=$src/usr/lib/firmware
mkdir -p out/firmware/ath10k/QCA6174/hw3.0 out/gpu/usr/{lib/firmware/qcom/msm8996/leeco-x2,local/bin}
install -m644 "$fw/ath10k/QCA6174/hw3.0/firmware-6.bin" out/firmware/ath10k/QCA6174/hw3.0/
install -m644 "$src/bdwlan30.bin" out/firmware/ath10k/QCA6174/hw3.0/board.bin
for f in regulatory.db regulatory.db.p7s; do install -m644 "$fw/$f-upstream" "out/firmware/$f"; done
install -m644 "$fw"/qcom/{a530_pm4.fw,a530_pfp.fw,a530v3_gpmu.fw2} out/gpu/usr/lib/firmware/qcom/
install -m644 "$src/a530_zap.elf" out/gpu/usr/lib/firmware/qcom/msm8996/leeco-x2/a530_zap.mbn
for f in eglinfo glxinfo glxgears; do install -m755 "$src/usr/bin/$f.aarch64-linux-gnu" "out/gpu/usr/local/bin/x2-$f"; done
(cd out/firmware; sha256sum -c ../../kernel/wifi.sha256)
(cd out/gpu; sha256sum -c ../../desktop/v2/gpu.sha256)

#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
gzip -dc out/initrd.gz | cpio -i --quiet --to-stdout init | grep -q X2_PROBE_READY || { echo 'Build probe initrd first'; exit 2; }
python3 - <<'PY'
import zlib
from pathlib import Path
b=Path('out/boot.img').read_bytes()
im=zlib.decompress(b[4096:],31)
assert im[0x180000:]==Path('out/Image').read_bytes()
Path('out/aligned.Image').write_bytes(im)
PY
timeout 28 qemu-system-aarch64 -M virt -cpu cortex-a72 -m 1024 -display none -serial stdio -no-reboot -kernel out/aligned.Image -initrd out/initrd.gz -append 'console=ttyAMA0 rdinit=/init loglevel=4' >out/probe.log 2>&1 || test $? = 124
grep X2_PROBE_READY out/probe.log

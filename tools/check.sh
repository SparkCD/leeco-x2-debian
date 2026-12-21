#!/bin/bash
# No phone, credentials or network required.
set -euo pipefail
cd "$(dirname "$0")/.."
for f in tools/*.sh desktop/*.sh desktop/v2/*.sh; do bash -n "$f"; done
for f in rootfs/x2-console rootfs/x2-login initramfs/init.in initramfs/init.9008 initramfs/probe desktop/v2/x2-reconnect desktop/v2/x2-battery desktop/v2/session; do sh -n "$f"; done
python3 - <<'PY'
from pathlib import Path
import re,ast,subprocess
from xml.etree import ElementTree
for p in [*Path('tools').glob('*.py'),Path('desktop/home.py'),Path('desktop/v2/x2-wifi')]:
    ast.parse(p.read_text())
for p in [*Path('.').glob('*.md'),*Path('docs').glob('*.md')]:
    for u in re.findall(r'\]\(([^)]+)\)',p.read_text()):
        if '://' not in u:assert (p.parent/u.split('#')[0]).is_file(),(p,u)
s=Path('desktop/setup.sh').read_text()
for key,block in re.findall(r"<<'([A-Z]+)'\n(.*?)\n\1\n",s,re.S):
    if key=='XML':ElementTree.fromstring(block)
    if block.startswith('#!'):subprocess.run(['bash','-n'],input=block,text=True,check=True)
assert len(Path('desktop/versions.sha256').read_text().splitlines())==283
assert Path('kernel/x2.patch').read_text().count('\n+++ b/')==6
print('OK: shell, Python, links, panel configuration, package list, patch layout')
PY

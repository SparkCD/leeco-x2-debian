"""Rejoin recovery ZIP locally. Never opens a USB device."""
import hashlib, zipfile
from pathlib import Path
base = Path(__file__).resolve().parent
dest = base/'X2-Debian13-9008-Desktop-v2.zip'
expected = '6b7f84b6289516ce75e93ef677f14fa6bae28acd1663920e1dd219e58f959e22'
def digest(p):
    sha = hashlib.sha256()
    with p.open('rb') as f:
        for data in iter(lambda:f.read(1048576),b''):
            sha.update(data)
    return sha.hexdigest()
if not dest.exists():
    parts = []
    for row in (base/'PARTS.sha256').read_text(encoding='ascii').splitlines():
        h, name = row.split('  ')
        part = base/(dest.name+'.part%02d'%(len(parts)+1))
        if name != part.name or not part.is_file() or digest(part) != h:
            raise SystemExit('Missing or invalid part: '+part.name)
        parts.append(part)
    if len(parts)!=11:
        raise SystemExit('Expected 11 parts')
    temp = dest.with_suffix('.zip.partial')
    with temp.open('xb') as out:
        for part in parts:
            with part.open('rb') as f:
                for data in iter(lambda:f.read(1048576),b''):
                    out.write(data)
    if digest(temp)!=expected:
        raise SystemExit('Incorrect ZIP hash')
    temp.rename(dest)
if dest.stat().st_size!=395569265 or digest(dest)!=expected:
    raise SystemExit('Existing ZIP does not match. No file overwritten.')
with zipfile.ZipFile(dest) as z:
    if z.testzip() is not None:
        raise SystemExit('CRC error')
print('Verified', dest.name, expected)

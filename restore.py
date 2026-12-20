"""Offline reconstruction only. No USB operations and no flashing."""
import hashlib,zipfile
from pathlib import Path
here=Path(__file__).resolve().parent
name='X2-Debian13-9008-pre-desktop.zip'
target=here/name
sha='03f5d43ad054ec7cd741b8b5b165f615e89577337cf7e6976795c591cdb9ba40'
if not target.exists():
    buf=b''.join((here/(name+'.part%02d'%i)).read_bytes() for i in (1,2,3))
    if len(buf)!=108364425 or hashlib.sha256(buf).hexdigest()!=sha:
        raise SystemExit('Missing, corrupted or reordered parts')
    with target.open('xb') as f:f.write(buf)
if hashlib.sha256(target.read_bytes()).hexdigest()!=sha:
    raise SystemExit('Unexpected existing file; nothing overwritten')
with zipfile.ZipFile(target) as z:
    if z.testzip() is not None:raise SystemExit('CRC error')
print('SHA256 + ZIP CRC OK',target)

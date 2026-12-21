from pathlib import Path as P
import hashlib,zipfile,xml.etree.ElementTree as E
import sys
if not __debug__:raise SystemExit("Use python3 without -O")
src=P(sys.argv[1]).resolve()
assert (src/'boot.img').stat().st_size==64*1024**2
assert (src/'system.img').stat().st_size==4*1024**3
def digest(p):
 with p.open("rb") as f:return hashlib.file_digest(f,"sha256").hexdigest()
boot=digest(src/'boot.img')
root=digest(src/'system.img')
out=src/'X2-Debian13-9008-Desktop-v2.zip'
assert not out.exists() and not out.with_suffix('.partial').exists()
xml=E.Element('data')
hashes={}
def add(fn,data):
 z.writestr(fn,data)
 hashes[fn]=hashlib.sha256(data).hexdigest()
def image(f,fn,label,start,count):
 E.SubElement(xml,'program',SECTOR_SIZE_IN_BYTES='4096',file_sector_offset='0',filename=fn,label=label,num_partition_sectors=str(count),partofsingleimage='false',physical_partition_number='4',size_in_KB=str(count*4),sparse='false',start_byte_hex=hex(start*4096),start_sector=str(start))
 sha=hashlib.sha256()
 with z.open(fn,'w') as w:
  for i in range(count//256):
   data=f.read(1048576)
   assert len(data)==1048576
   w.write(data);sha.update(data)
 hashes[fn]=sha.hexdigest()
with zipfile.ZipFile(out.with_suffix('.partial'),'w',zipfile.ZIP_DEFLATED,compresslevel=5) as z:
 with (src/'system.img').open('rb') as f:
  for i in range(4): image(f,f'system_{i}.bin','system',60170+i*262144,262144)
  assert not f.read(1)
 with (src/'boot.img').open('rb') as f:image(f,'boot.img','boot',43786,16384)
 assert hashes['boot.img']==boot
 for kind in ['ddr','lite']:
  fn=f'prog_ufs_firehose_8996_{kind}.elf'
  data=(src/fn).read_bytes()
  assert data.startswith(b'\x7fELF') and b'MSM8996' in data and b'letv_info' in data
  add(fn,data)
 E.indent(xml)
 add('rawprogram4.xml',E.tostring(xml,encoding='utf-8',xml_declaration=True))
 add('patch4.xml',b'<?xml version="1.0" encoding="UTF-8"?>\n<patches/>\n')
 add('README.txt',(P(__file__).resolve().parents[1]/'docs/9008.txt').read_bytes()+f'\nboot SHA256 {boot}\nsystem SHA256 {root}\n'.encode())
 add('Verify.ps1',b'''$ErrorActionPreference = "Stop"
Set-Location -LiteralPath $PSScriptRoot
foreach ($line in Get-Content SHA256SUMS) {
 $h,$f=$line -split "  ",2
 if ((Get-FileHash -LiteralPath $f -Algorithm SHA256).Hash -ne $h) {throw "Invalid $f"}
 Write-Host "OK $f"
}
''')
 z.writestr('SHA256SUMS',''.join(f'{v}  {k}\n' for k,v in hashes.items()))
with zipfile.ZipFile(out.with_suffix('.partial')) as z:
 checks={k:hashlib.sha256() for k in ('boot','system')}
 pos={'system':60170,'boot':43786}
 for t in E.fromstring(z.read('rawprogram4.xml')):
  name=t.get('label');fn=t.get('filename')
  assert t.get('physical_partition_number')=='4' and int(t.get('start_sector'))==pos[name]
  size=int(t.get('num_partition_sectors'))
  assert z.getinfo(fn).file_size==size*4096
  pos[name]+=size
  with z.open(fn) as f:
   while data:=f.read(2**20):checks[name].update(data)
 assert pos=={'system':1108746,'boot':60170}
 assert checks['boot'].hexdigest()==boot and checks['system'].hexdigest()==root
 for fn,v in hashes.items():
  if not fn.endswith(('.bin','.img')):assert hashlib.sha256(z.read(fn)).hexdigest()==v
out.with_suffix('.partial').rename(out)
digest=digest(out)
out.with_suffix('.zip.sha256').write_text(digest+'  '+out.name+'\n')
print('VERIFIED',out.stat().st_size,digest,root)

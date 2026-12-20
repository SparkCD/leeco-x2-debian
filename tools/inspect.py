"""Read-only inspection of an Android v0 image. No device access."""
import sys,struct,zlib
from pathlib import Path
b=Path(sys.argv[1]).read_bytes()
if b[:8]!=b'ANDROID!':raise SystemExit('Not ANDROID!')
k,ka,r,ra,second,_,tags,p,v=struct.unpack_from('<9I',b,8)
if v or p not in [2048,4096,8192,16384]:raise SystemExit('Review header version/page size')
start=p*(1+(k+p-1)//p)
if start+r>len(b):raise SystemExit('Truncated ramdisk')
z=zlib.decompressobj(31)
im=z.decompress(b[p:p+k])
if not z.eof or im[56:60]!=b'ARMd':raise SystemExit('Bad ARM64 payload')
print(f'v{v} page={p} kernel={ka:#x} initrd={ra:#x} tags={tags:#x} initrd_bytes={r}')
for pos in [0,0x180000]:
 if im[pos+56:pos+60]==b'ARMd':
  off,size=struct.unpack_from('<QQ',im,pos+8)
  print(f'Image+{pos:#x} text_offset={off:#x} image_size={size:#x}')
dt=z.unused_data
n=0
while dt.startswith(bytes.fromhex('d00dfeed')):
 size=int.from_bytes(dt[4:8],'big')
 if not 40<=size<=len(dt):raise SystemExit('Invalid FDT length')
 n+=1
 print('DTB',n,'bytes',size,'leeco,x2',b'leeco,x2\0' in dt[:size])
 dt=dt[size:]
print('Remaining bytes:',len(dt))

#!/usr/bin/env python3
"""Build a v0 boot image without a donor boot.img or aligned.Image."""
import gzip,struct,subprocess,zlib,os,hashlib
from pathlib import Path
out=Path(__file__).resolve().parents[1]/'out'
im,dt,rd=[(out/f).read_bytes() for f in ('Image','x2.dtb','initrd.gz')]
def check(x,msg):
    if not x:raise ValueError(msg)
off,size=struct.unpack_from('<QQ',im,8)
check(im[56:60]==b'ARMd' and off==0 and size>0,'Review new arm64 Image header')
check(dt[:4]==bytes.fromhex('d00dfeed') and b'leeco,x2\0' in dt and int.from_bytes(dt[4:8],'big')==len(dt),'Invalid X2 DTB')
check(gzip.decompress(rd).startswith(b'070701'),'Expected gzip newc')
gap=0x180000
check(0x80200000+max(size,len(im))<0x82000000,'Kernel exceeds tested range')
check(0x82200000+len(rd)<0x83400000,'Initrd overlaps splash')
hdr=bytearray(gap)
struct.pack_into('<IIQQQ',hdr,0,0x91005a4d,0x14000000|((gap-4)//4),0x80000,size+gap,0)
hdr[56:60]=b'ARMd'
kernel=gzip.compress(hdr+im,compresslevel=9,mtime=0)+dt
(out/'Image.gz-dtb').write_bytes(kernel)
cmd='rdinit=/init loglevel=4 maxcpus=1 cpuidle.off=1 clk_ignore_unused pd_ignore_unused fw_devlink=permissive panic=120 log_buf_len=2M rootwait console=tty0 consoleblank=0 msm.prefer_mdp5=0'
subprocess.run([os.getenv('MKBOOTIMG','mkbootimg'),'--header_version','0','--kernel','Image.gz-dtb','--ramdisk','initrd.gz','--base','0x80000000','--kernel_offset','0x8000','--ramdisk_offset','0x2200000','--tags_offset','0x100','--pagesize','4096','--cmdline',cmd,'-o','boot.img'],cwd=out,check=True)
b=(out/'boot.img').read_bytes()
n,ka,r,ra,second,_,tags,page,version=struct.unpack_from('<9I',b,8)
check(b[:8]==b'ANDROID!' and (ka,ra,second,tags,page,version)==(0x80008000,0x82200000,0,0x80000100,4096,0),'Bad v0 layout')
check(len(b)<=64*1024**2 and b[64:576].split(b'\0')[0]==cmd.encode(),'Size or bootargs')
start=page*(1+(n+page-1)//page)
z=zlib.decompressobj(31)
check(z.decompress(b[page:page+n])==hdr+im and z.eof and z.unused_data==dt and b[start:start+r]==rd,'Readback failed')
s=hashlib.sha256(b).hexdigest()+'  boot.img\n'
(out/'boot.sha256').write_text(s)
print(s,end='')

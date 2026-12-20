#!/usr/bin/env python3
"""Read the primary LUN4 GPT dump; no block writes."""
import struct, sys, uuid, zlib
from pathlib import Path

b = Path(sys.argv[1]).read_bytes()
sector = 4096
h = bytearray(b[sector:2*sector])
if h[:8] != b'EFI PART':
    raise SystemExit('Expected GPT signature at byte 4096')
size, expected = struct.unpack_from('<II', h, 12)
h[16:20] = bytes(4)
if not 92 <= size <= sector or zlib.crc32(h[:size]) != expected:
    raise SystemExit('Header length/CRC mismatch')
first, last = struct.unpack_from('<QQ', h, 40)
lba, count, length, crc = struct.unpack_from('<QIII', h, 72)
entries = b[lba*sector:lba*sector+count*length]
if length < 128 or len(entries) != count*length or zlib.crc32(entries) != crc:
    raise SystemExit('Missing or corrupt primary entries. Do not use guessed LBAs.')
print('index name start_sector sector_count PARTUUID')
for i in range(count):
    e = entries[i*length:(i+1)*length]
    if not any(e[:16]):
        continue
    name = e[56:128].decode('utf-16-le').split(chr(0))[0]
    start,end = struct.unpack_from('<QQ',e,32)
    if not first <= start <= end <= last:
        raise SystemExit('Out-of-range partition')
    print(i+1,name,start,end-start+1,uuid.UUID(bytes_le=e[16:32]))

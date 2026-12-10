#!/usr/bin/env python3
"""Build a boot.img the SM-T113NU (Spreadtrum SC8830 / goyavewifi) bootloader accepts.

AOSP 1.0's mkbootimg cannot do this: the Samsung bootloader expects the SPRD
device-tree blob (dt.img) appended after the ramdisk, with its size in the header
field that older AOSP left unused, and a 2048-byte page size. Values default to
the ones read from the stock T113NUUBU0AQB1 boot.img.

usage: mkbootimg_sprd.py --kernel zImage --ramdisk ramdisk.gz --dt dt.img -o boot.img
"""
import argparse, hashlib, struct

p = argparse.ArgumentParser()
p.add_argument('--kernel', required=True)
p.add_argument('--ramdisk', required=True)
p.add_argument('--dt', required=True)
p.add_argument('--cmdline', default='console=ttyS1,115200n8 androidboot.hardware=t113nu')
p.add_argument('--base', type=lambda s: int(s, 0), default=0x00000000)
p.add_argument('--kernel_offset', type=lambda s: int(s, 0), default=0x00008000)
p.add_argument('--ramdisk_offset', type=lambda s: int(s, 0), default=0x01000000)
p.add_argument('--second_offset', type=lambda s: int(s, 0), default=0x00f00000)
p.add_argument('--tags_offset', type=lambda s: int(s, 0), default=0x00000100)
p.add_argument('--pagesize', type=int, default=2048)
p.add_argument('--board', default='')
p.add_argument('--seandroid', action='store_true',
               help='append SEANDROIDENFORCE (hides the "not seandroid" warning; not required)')
p.add_argument('-o', '--output', required=True)
a = p.parse_args()

kernel = open(a.kernel, 'rb').read()
ramdisk = open(a.ramdisk, 'rb').read()
dt = open(a.dt, 'rb').read()
ps = a.pagesize

def pad(b):
    return b + b'\0' * ((ps - len(b) % ps) % ps)

sha = hashlib.sha1()
for blob in (kernel, ramdisk, b''):           # kernel, ramdisk, second (empty)
    sha.update(blob); sha.update(struct.pack('<I', len(blob)))
sha.update(dt); sha.update(struct.pack('<I', len(dt)))

hdr = b'ANDROID!' + struct.pack('<10I',
    len(kernel), a.base + a.kernel_offset,
    len(ramdisk), a.base + a.ramdisk_offset,
    0, a.base + a.second_offset,
    a.base + a.tags_offset, ps, len(dt), 0)
hdr += a.board.encode().ljust(16, b'\0')[:16]
cmd = a.cmdline.encode()
assert len(cmd) < 512, 'cmdline too long'
hdr += cmd.ljust(512, b'\0')
hdr += sha.digest().ljust(32, b'\0')

out = pad(hdr) + pad(kernel) + pad(ramdisk) + pad(dt)
if a.seandroid:
    out += b'SEANDROIDENFORCE'
open(a.output, 'wb').write(out)
print('wrote', a.output, len(out), 'bytes')

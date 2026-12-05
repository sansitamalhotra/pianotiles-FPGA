#!/usr/bin/env python3
"""Convert 640x480 Canva PNG to 9-bit Quartus MIF; option to paint solid play lanes.

Usage:
 python3 tools/png_to_mif.py assets/canva_gameplay.png MIF/piano_tiles_solid_640_9.mif --solid-lanes
Requires: python3 -m pip install Pillow
"""
import argparse
from itertools import groupby
from PIL import Image

parser=argparse.ArgumentParser()
parser.add_argument('png')
parser.add_argument('mif')
parser.add_argument('--solid-lanes',action='store_true')
args=parser.parse_args()
im=Image.open(args.png).convert('RGB')
if im.size != (640,480):
    raise ValueError('Expected 640x480 pixels, got '+str(im.size))
if args.solid_lanes:
    for x0 in (82,204,326,448):
        for y in range(50,376):
            for x in range(x0,x0+110):
                im.putpixel((x,y),(0x56,0x34,0x77))
    print('Solid lanes applied inside play region. Keep graphics/labels outside it.')
p=im.load()
vals=[((p[x,y][0]>>5)<<6) | ((p[x,y][1]>>5)<<3) | (p[x,y][2]>>5) for y in range(480) for x in range(640)]
with open(args.mif,'w') as f:
    f.write('WIDTH=9;\nDEPTH=307200;\nADDRESS_RADIX=UNS;\nDATA_RADIX=HEX;\nCONTENT BEGIN\n')
    pos=0
    for val,group in groupby(vals):
        run=sum(1 for _ in group)
        if run>1: f.write(f'[{pos}..{pos+run-1}] : {val:03X};\n')
        else: f.write(f'{pos} : {val:03X};\n')
        pos+=run
    assert pos == 307200
    f.write('END;\n')
print('Wrote',args.mif)

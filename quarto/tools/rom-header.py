#!/usr/bin/env python3
"""rom-header.py: screens/rom-dump-header.png, the header of FreeCalypso's DSP ROM dump, read from the file
(the '#' lines at its top), never retyped. Run from quarto/:
    python3 -I tools/rom-header.py [/path/to/dsp-rom-3606-dump.txt]
Default dump: $ROM_DUMP, else /opt/GSM/c54x_exe/dsp-rom-3606-dump.txt (fetched by c54x_exe's script, not in git)."""
import os, sys
from PIL import Image, ImageDraw, ImageFont

dump = sys.argv[1] if len(sys.argv) > 1 else os.environ.get("ROM_DUMP", "/opt/GSM/c54x_exe/dsp-rom-3606-dump.txt")
head = []
for l in open(dump, encoding="ascii"):
    if not l.startswith("#"): break
    head.append(l.rstrip("\n"))
assert head, "no header in " + dump

FONT = "/usr/share/fonts/truetype/dejavu/DejaVuSansMono.ttf"
S = 2                                   # rendered at 2x, shown at half size: sharp on the projector
f = ImageFont.truetype(FONT, 30 * S)
pad, lh = 40 * S, 46 * S
w = max(int(f.getlength(l)) for l in head) + 2 * pad
im = Image.new("RGB", (w, len(head) * lh + 2 * pad - (lh - 34 * S)), "#0b1f0b")
d = ImageDraw.Draw(im)
d.rectangle([0, 0, 6 * S - 1, im.height], fill="#75b44b")   # left rule, like the log panels
for i, l in enumerate(head):
    d.text((pad, pad + i * lh), l, font=f, fill="#75b44b")
out = "screens/rom-dump-header.png"
im.save(out)
print("%s: %d header lines of %s" % (out, len(head), dump))

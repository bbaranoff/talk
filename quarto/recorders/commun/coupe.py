#!/usr/bin/env python3
"""coupe.py N: cut each line to N visible characters, keeping its ANSI colours (stdin -> stdout).
cut -c counts the escape bytes and can drop the final reset: the colour then bleeds into the
next line. Here escapes are copied and not counted, and every line ends with a reset."""
import re, sys
n = int(sys.argv[1]) if len(sys.argv) > 1 else 130
esc = re.compile(r'\x1b\[[0-9;]*m')
for l in sys.stdin:
    l = l.rstrip('\n'); o = []; v = 0; i = 0
    while i < len(l) and v < n:
        m = esc.match(l, i)
        if m: o.append(m.group()); i = m.end(); continue
        o.append(l[i]); v += 1; i += 1
    o += esc.findall(l, i)       # the escapes after the cut: harmless, they close what was opened
    sys.stdout.write(''.join(o) + '\x1b[0m\n'); sys.stdout.flush()

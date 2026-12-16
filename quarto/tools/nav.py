#!/usr/bin/env python3
"""tools/nav.py PAGE... - the band at the top of the pages of c54x.org (drop-down menus, FAQ, sign in / sign up):
puts the <script> of tools/c3-nav.js (served as /c3-nav.js) before </body> of each page, in place of the one it
has. Idempotent. The address carries ?v=<md5 of the file>, so a change of menu is seen at once through Cloudflare:
run it again on the pages, send them and tools/c3-nav.js. Not for the deck (the script leaves the slides alone anyway).

    python3 -I tools/nav.py about/*.html hosted/*/index.html      (the build scripts of /cours and /me call it)"""
import hashlib, os, re, sys
ICI = os.path.dirname(os.path.abspath(__file__))
V = hashlib.md5(open(os.path.join(ICI, "c3-nav.js"), "rb").read()).hexdigest()[:10]
B = '<!--c3-nav--><script src="/c3-nav.js?v=%s"></script><!--/c3-nav-->\n' % V
RX = re.compile(r'<!--c3-nav-->.*?<!--/c3-nav-->\n?', re.S)
for p in sys.argv[1:]:
    s = open(p, encoding="utf-8").read()
    t = RX.sub("", s)
    i = t.rfind("</body>")
    if i < 0: print("nav: no </body>, left alone:", p); continue
    t = t[:i] + B + t[i:]
    if t != s: open(p, "w", encoding="utf-8").write(t)
    print("nav:", p)

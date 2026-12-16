#!/usr/bin/env python3
"""tools/cookies.py PAGE... - puts tools/site-cookies.html (the site's cookie banner, with its « watch intro »)
in the pages that carry it, in place of the banner they have (the deck gets it from tools/deploy.sh)."""
import os, re, sys
ICI = os.path.dirname(os.path.abspath(__file__))
B = open(os.path.join(ICI, "site-cookies.html"), encoding="utf-8").read()
OLD = [re.compile(r'<!--c3-cookies-->.*?<!--/c3-cookies-->\n?', re.S),
       re.compile(r'(?:<!-- tools/site-cookies\.html.*?-->\s*|<!-- site cookie banner[^>]*-->\s*)?<style>\s*#c3-cookies \{.*?</script>\n?', re.S)]
# --top: the banner at the top of the window, for the pages that already have something at the bottom
# (/me: the consent box of bbaranoff.github.io, for its YouTube videos); 60px: under the band of tools/c3-nav.js
TOP = "--top" in sys.argv
if TOP: B = B.replace("<!--/c3-cookies-->", "<style>#c3-cookies { top: 60px; bottom: auto; }</style>\n<!--/c3-cookies-->")
for p in [a for a in sys.argv[1:] if a != "--top"]:
    s = open(p, encoding="utf-8").read()
    for rx in OLD: s = rx.sub("", s)
    assert 'id="c3-cookies"' not in s, p
    i = s.rindex("</body>")
    open(p, "w", encoding="utf-8").write(s[:i] + B + s[i:]); print("cookies:", p)

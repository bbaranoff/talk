#!/usr/bin/env python3
"""tools/cours-merge.py SRC OUT - one course out of the two (français, English) of ~/software-defined-radio.
SRC is its source/ (left as it is), OUT a new Sphinx source tree: every page of fr/ and its twin of en/ become ONE
page, at the same place without the language folder (fr/2G/a51.md + en/2G/a51.md -> 2G/a51.md): the French text,
a marker, the English text. The root page is the two welcome pages, so the « choose your language » page and its
« Premium Access » are gone. tools/cours-lang.py then gives the built pages their FR | EN switch."""
import os, re, shutil, sys
SRC, OUT = sys.argv[1:3]
MARK = '\n\n<span id="c3-lang-en"></span>\n\n'
plain = lambda rel: re.sub(r'-fr\.md$', '.md', rel)          # fr/about-fr.md -> about.md
TOC = re.compile(r'^```\{toctree\}.*?^```\s*$', re.S | re.M)
CROSS = re.compile(r'^.*\]\((?:\.\./)+(?:en|fr)/[^)]*\).*$\n?', re.M)   # « English version », « Passer en français »

def text(p, fr):
    s = open(p, encoding="utf-8").read()
    s = re.sub(r'\A---\n.*?\n---\n', '', s, flags=re.S)       # front matter
    s = CROSS.sub('', s)
    s = re.sub(r'^---\s*\n\s*\n---\s*$', '---', s, flags=re.M)   # the two rules that were around that line
    if len(re.findall(r'^```', s, re.M)) % 2: s = s.rstrip() + '\n```\n'   # a block left open at the end of the file
    if fr: s = s.replace('faq-fr.md', 'faq.md').replace('about-fr.md', 'about.md')
    else:  s = TOC.sub('', s)                                 # one table of contents a page: the French part's
    return s.strip() + '\n'

shutil.rmtree(OUT, ignore_errors=True); os.makedirs(OUT)
shutil.copy(os.path.join(SRC, "conf.py"), OUT)
for lang in ("fr", "en"):                                     # pictures and the rest, as they are
    for d, _, fs in os.walk(os.path.join(SRC, lang)):
        for f in fs:
            if f.endswith((".md", ".save", ".idx")): continue
            t = os.path.join(OUT, os.path.relpath(os.path.join(d, f), os.path.join(SRC, lang)))
            os.makedirs(os.path.dirname(t), exist_ok=True); shutil.copy(os.path.join(d, f), t)
n = 0
for d, _, fs in os.walk(os.path.join(SRC, "fr")):
    for f in sorted(fs):
        if not f.endswith(".md"): continue
        rel = os.path.relpath(os.path.join(d, f), os.path.join(SRC, "fr")); out = plain(rel)
        if out == "index-fr.md": out = "index.md"
        en = os.path.join(SRC, "en", "index.md" if rel == "index-fr.md" else out)
        s = text(os.path.join(d, f), True)
        if os.path.exists(en): s += MARK + text(en, False)
        else: print("cours-merge: no English twin for", rel)
        t = os.path.join(OUT, out); os.makedirs(os.path.dirname(t), exist_ok=True)
        open(t, "w", encoding="utf-8").write(s); n += 1
for d, _, fs in os.walk(os.path.join(SRC, "en")):             # an English page without a French twin would be lost
    for f in fs:
        rel = os.path.relpath(os.path.join(d, f), os.path.join(SRC, "en"))
        if f.endswith(".md") and not os.path.exists(os.path.join(OUT, rel)): print("cours-merge: no French twin for", rel)
print("cours-merge: %d pages" % n)

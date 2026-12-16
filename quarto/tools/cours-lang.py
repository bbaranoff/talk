#!/usr/bin/env python3
"""tools/cours-lang.py OUT - after sphinx-build on the tree of tools/cours-merge.py: the FR | EN switch.
In each page, what comes before the marker is tagged lang-fr and what comes after lang-en (the chapters of the page,
and their entries in the menus); a link to a page carries its two titles. One language shows at a time: the one
asked by ?lang=, else the one chosen before (localStorage), else English for a browser that does not ask for French.
With --stubs (a second run, last): leaves, at the old addresses (fr/..., en/...), pages that send to the new
ones in the right language."""
import os, re, sys, posixpath
import lxml.html
from lxml import etree
OUT = sys.argv[1]
HEAD = '''<script>(function(){var l;try{l=new URLSearchParams(location.search).get("lang")||localStorage.getItem("c3-lang")}catch(e){}
if(l!=="fr"&&l!=="en")l=/^fr/i.test(navigator.language||"fr")?"fr":"en";document.documentElement.setAttribute("data-lang",l);try{localStorage.setItem("c3-lang",l)}catch(e){}})();</script>
<style>html[data-lang="en"] .lang-fr,html:not([data-lang="en"]) .lang-en{display:none!important}
li.c3-en-first>a{display:none!important}
li.c3-en-first{list-style:none!important}
#c3-lang{float:right;display:flex;margin:0 0 10px 14px;font:700 14px/1 Hack,monospace;border:2px solid #F28931}
#c3-lang button{font:inherit;padding:7px 11px;border:0;background:#001300;color:#F28931;cursor:pointer}
html:not([data-lang="en"]) #c3-lang button[data-l="fr"],html[data-lang="en"] #c3-lang button[data-l="en"]{background:#F28931;color:#001300}
@media print{#c3-lang{display:none}}</style>
'''
SWITCH = '''<div id="c3-lang" role="group" aria-label="Langue / Language"><button type="button" data-l="fr">FR</button><button type="button" data-l="en">EN</button></div>
<script>document.querySelectorAll("#c3-lang button").forEach(function(b){b.addEventListener("click",function(){var l=b.getAttribute("data-l");
document.documentElement.setAttribute("data-lang",l);try{localStorage.setItem("c3-lang",l)}catch(e){}
if(/[?&]lang=/.test(location.search))try{history.replaceState(null,"",location.pathname+location.hash)}catch(e){}});});</script>
'''
pages = {}
for d, _, fs in os.walk(OUT):
    for f in fs:
        if f.endswith(".html") and not os.path.relpath(d, OUT).split(os.sep)[0] in ("fr", "en", "_static", "_sources"):
            pages[os.path.relpath(os.path.join(d, f), OUT).replace(os.sep, "/")] = None
STUBS = '--stubs' in sys.argv
if not STUBS:
    info = {}   # page -> (ids of its English part, its English title)
    trees = {}
    for p in pages:
        t = lxml.html.parse(os.path.join(OUT, p)); trees[p] = t
        body = t.xpath('//div[@itemprop="articleBody"]'); ids, title, first = set(), None, None
        if body:
            en = False
            for c in body[0]:
                if not isinstance(c.tag, str): continue
                c.set("class", (c.get("class", "") + (" lang-en" if en else " lang-fr")).strip())
                if en:
                    ids.update(x.get("id") for x in c.iter() if x.get("id"))
                    if title is None:
                        h = c.xpath('.//h1'); 
                        if h: first = c.get("id") or h[0].get("id"); title = re.sub(r'\s+', ' ', h[0].text_content().replace("", "")).strip()
                if c.xpath('.//*[@id="c3-lang-en"]'): en = True
            if not en:                                           # a page with one language only: nothing to hide
                for c in body[0]:
                    if isinstance(c.tag, str): c.set("class", c.get("class", "").replace("lang-fr", "").strip())
        info[p] = (ids, title, first)
    for p, t in trees.items():
        base = posixpath.dirname(p)
        for a in t.xpath('//a[contains(@class,"reference") and contains(@class,"internal")][@href]'):
            if not a.xpath('ancestor::*[contains(@class,"wy-menu") or contains(@class,"toctree-wrapper")]'): continue
            href, _, frag = a.get("href").partition("#")
            target = posixpath.normpath(posixpath.join(base, href)) if href else p
            if target not in info: continue
            ids, title, first = info[target]; li = a.getparent()
            if frag:
                if li.tag == "li" and not li.xpath('.//li/a[@href and not(contains(@href,"#"))]'):     # a chapter of a page (never an entry that holds other pages)
                    li.set("class", (li.get("class", "") + (" lang-en" if frag in ids else " lang-fr") + (" c3-en-first" if frag == first else "")).strip())
            elif title and len(a) == 0:                          # a page: its French title, its English title
                fr = a.text or ""; a.text = None
                for cls, txt in (("lang-fr", fr), ("lang-en", title)):
                    s = etree.SubElement(a, "span"); s.set("class", cls); s.text = txt
        body = t.xpath('//div[@itemprop="articleBody"]')
        if body and info[p][1]:
            for w in body[0].xpath('.//div[contains(@class,"toctree-wrapper")]'):   # the page's table of contents: for both languages
                sec = w.getparent()
                while sec is not None and sec.getparent() is not body[0]: sec = sec.getparent()
                if sec is not None and "lang-fr" in sec.get("class", ""):
                    body[0].append(w)   # at the end of the page, for both
        s = lxml.html.tostring(t, encoding="unicode", doctype="<!DOCTYPE html>")
        assert s.count("</head>") == 1, p
        s = s.replace("</head>", HEAD + "</head>")
        if info[p][1]:
            m = re.search(r'<div[^>]*itemprop="articleBody"[^>]*>', s); s = s[:m.end()] + "\n" + SWITCH + s[m.end():]
            ti = re.search(r'<title>(.*?)</title>', s, re.S)
            if ti and info[p][1] not in ti.group(1): s = s.replace(ti.group(0), "<title>%s / %s</title>" % (ti.group(1).strip(), info[p][1]), 1)
        open(os.path.join(OUT, p), "w", encoding="utf-8").write(s)
# the old addresses (--stubs: last, once the real pages have their banners)
n = 0
for p in (pages if STUBS else ()):
    if p in ("genindex.html", "search.html"): continue
    for lang, old in (("fr", {"index.html": "index-fr.html", "about.html": "about-fr.html", "faq.html": "faq-fr.html"}.get(p, p)), ("en", p)):
        o = os.path.join(OUT, lang, old); os.makedirs(os.path.dirname(o), exist_ok=True)
        to = "/cours/" + ("" if p == "index.html" else p) + "?lang=" + lang
        open(o, "w", encoding="utf-8").write('<!DOCTYPE html><html lang="%s"><head><meta charset="utf-8"><title>c54x.org/cours</title><link rel="canonical" href="https://c54x.org%s"><meta name="robots" content="noindex"><meta http-equiv="refresh" content="0; url=%s"><script>location.replace(%r+location.hash)</script></head><body><a href="%s">c54x.org/cours</a></body></html>\n' % (lang, to.split("?")[0], to, to, to)); n += 1
print("cours-lang: %d pages, %d old addresses" % (len(pages), n))

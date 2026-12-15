#!/usr/bin/env python3
"""tools/pdf-card.py PAGE PDFNAME TITLE PAGES SIZE - an orange rectangle at the top of a hosted write-up
(hosted/c54x_exe, hosted/qosmo) that links to its PDF, served next to the page. Replaces a previous one."""
import re, sys
page, pdf, title, pages, size = sys.argv[1:6]
s = open(page, encoding="utf-8").read()
s = re.sub(r'\n?<!--c3-pdf-->.*?<!--/c3-pdf-->\n?', '', s, flags=re.S)
card = f'''
<!--c3-pdf-->
<style>
a.c3-pdf {{ display: flex; align-items: center; gap: 22px; margin: 1.2em 0 2em; padding: 20px 26px; background: #F28931;
  color: #031202 !important; text-decoration: none !important; border: 3px solid #F28931; box-shadow: 8px 8px 0 #75B54B;
  transition: transform .12s ease, box-shadow .12s ease, background .12s ease; }}
a.c3-pdf:hover {{ background: #FAB93E; border-color: #FAB93E; transform: translate(-3px,-3px); box-shadow: 11px 11px 0 #13AEA3; }}
a.c3-pdf .ico {{ flex: none; font-family: "Jersey 10","Hack",monospace; font-size: 3.4rem; line-height: 1; padding: .05em .25em;
  background: #031202; color: #F28931; }}
a.c3-pdf .nom {{ display: block; font-family: "Jersey 10","Hack",monospace; font-size: clamp(1.8rem,1.4rem + 1.6vw,2.6rem); line-height: 1; }}
a.c3-pdf .desc {{ display: block; margin-top: .35em; font-family: "Hack",monospace; font-size: .9rem; font-weight: 700; }}
a.c3-pdf .go {{ margin-left: auto; flex: none; padding: .3em .8em; background: #031202; color: #F28931;
  font-family: "Hack",monospace; font-weight: 700; font-size: .9rem; }}
@media (max-width: 600px) {{ a.c3-pdf {{ flex-wrap: wrap; }} a.c3-pdf .go {{ margin-left: 0; }} }}
@media print {{ a.c3-pdf {{ display: none; }} }}
</style>
<a class="c3-pdf" href="{pdf}">
<span class="ico">PDF</span>
<span><span class="nom">{title}</span><span class="desc">le document complet en PDF · {pages} pages · {size}</span></span>
<span class="go">télécharger →</span>
</a>
<!--/c3-pdf-->
'''
m = re.search(r'<main class="content[^>]*id="quarto-document-content"[^>]*>', s)
assert m
s = s[:m.end()] + card + s[m.end():]
open(page, "w", encoding="utf-8").write(s); print("ok", page)

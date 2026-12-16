#!/usr/bin/env python3
"""tools/refs.py - the orange cross-references between the pages of c54x.org: each page points to the others
where it makes sense. In /about they sit in the text, after the sentence they illustrate; elsewhere a « voir
aussi » band (top of the page, or bottom of the sidebar for /cours and /me). Idempotent: a run replaces the
previous references. Works on the local copies (about/, hosted/); sending them is a separate step.

    tools/refs.py            every page
    tools/refs.py cours me   only these (the build scripts of /cours and /me call it)"""
import os, re, sys
ICI = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
os.chdir(ICI)
P = {  # key: (url, name, what it is)
    "talk":  ("/talk/",    "le talk",   "les slides du 40C3"),
    "about": ("/about/",    "about",     "le dossier CCC"),
    "c54x":  ("/c54x_exe/", "c54x_exe",  "l'émulateur du DSP"),
    "qosmo": ("/qosmo/",    "qosmo",     "le Calypso dans QEMU"),
    "tp":    ("/tp/",       "TP",        "le banc GSM sans radio"),
    "dm":    ("/dm/",       "DM",        "casser A5/1 à la main"),
    "fight": ("/fight/",    "FIGHT",     "l'arène A5/1"),
    "cours": ("/cours/",    "cours SDR", "le SDR Blackbook"),
    "a51":   ("/cours/2G/a51.html", "cours A5/1", "le chapitre du cours"),
    "gsm":   ("/cours/2G/gsm-basics.html", "cours GSM", "les bases, dans le cours"),
    "me":    ("/me/",       "qui suis-je", "labo, cours, projets"),
    "dino":  ("/dino/",     "dino",      "le jeu"),
    "telnet": ("/telnet/",  "telnet",    "le VTY de ton mobile émulé"),
}
CSS = '''<style>
a.c3-ref{display:inline-block;margin:0 .2em;padding:.02em .5em;background:#F28931;color:#031202!important;font-weight:700;
 font-size:.85em;line-height:1.5;text-decoration:none!important;border:0!important;white-space:nowrap;font-family:"Hack",monospace}
a.c3-ref:hover{background:#FAB93E;color:#031202!important}
.c3-refs{display:flex;flex-wrap:wrap;align-items:center;gap:8px 10px;margin:1.2em 0 1.6em;padding:.7em .9em;border:2px solid #F28931;
 font-family:"Hack",monospace;font-size:.85rem;line-height:1.4;text-align:left}
.c3-refs .t{font-family:"Jersey 10","Hack",monospace;font-size:1.5rem;line-height:1;color:#F28931;letter-spacing:1px;margin-right:.3em}
.c3-refs a{display:inline-block;padding:.2em .6em;background:#F28931;color:#031202!important;text-decoration:none!important;border:0!important;font-weight:700}
.c3-refs a small{font-weight:400;font-size:.92em}
.c3-refs a:hover{background:#FAB93E;color:#031202!important}
.c3-refs.side{flex-direction:column;align-items:stretch;margin:1.2em .9em;gap:6px}
@media print{.c3-refs,a.c3-ref{display:none!important}}
</style>'''
RX = re.compile(r'<!--c3-refs-->.*?<!--/c3-refs-->', re.S)

def band(keys, side=False, extra=""):
    a = "".join('<a href="%s">%s <small>— %s</small></a>' % P[k] for k in keys)
    return '\n<!--c3-refs-->%s<nav class="c3-refs%s" aria-label="Voir aussi"%s><span class="t">voir aussi</span>%s</nav><!--/c3-refs-->\n' % (
        CSS, " side" if side else "", extra, a)

def chips(keys):
    return '<!--c3-refs--> ' + "".join('<a class="c3-ref" href="%s" title="%s">%s →</a>' % (P[k][0], P[k][2], P[k][1]) for k in keys) + '<!--/c3-refs-->'

def edit(path, f):
    s = open(path, encoding="utf-8").read()
    t = f(RX.sub("", s))
    if t != s: open(path, "w", encoding="utf-8").write(t)

def after(s, rx, blk, count=1):
    m = re.search(rx, s, re.S)
    assert m, rx
    return s[:m.end()] + blk + s[m.end():]

def before(s, rx, blk):
    m = re.search(rx, s, re.S)
    assert m, rx
    return s[:m.start()] + blk + s[m.start():]

def about(s):
    s = after(s, r'<main class="content[^>]*>', "\n<!--c3-refs-->" + CSS + "<!--/c3-refs-->")
    for txt, keys in [
        ("J’y interviens comme conférencier.", ["talk"]),
        ("composant par composant.", ["qosmo"]),
        ("qui traite le signal radio (le DSP).", ["c54x"]),
        ("et de façon reproductible.", ["tp", "dm", "fight"]),
        ("il remplace le programme interne d’anciens téléphones GSM.", ["cours", "gsm"]),
        ("Support de la conférence : https://c54x.org", ["talk", "qosmo", "c54x"]),
    ]:
        assert s.count(txt) == 1, txt
        s = s.replace(txt, txt + chips(keys))
    pills = '<!--c3-refs--><a href="/dino/">dino</a>\n<!--/c3-refs-->'
    return after(s, r'<div class="c3-pills">\s*', pills)

def tree(root, f):
    n = 0
    for d, _, fs in os.walk(root):
        for x in fs:
            if x.endswith(".html"): edit(os.path.join(d, x), f); n += 1
    return n

JOBS = {
    "about": lambda: edit("about/index.html", about),
    "dm":    lambda: edit("hosted/dm/index.html",    lambda s: after(s, r'</h1>', band(["tp", "fight", "a51", "c54x", "talk", "about"]))),
    "tp":    lambda: edit("hosted/tp/index.html",    lambda s: after(s, r'</h1>', band(["dm", "fight", "telnet", "gsm", "qosmo", "c54x", "talk"]))),
    "fight": lambda: edit("hosted/fight/index.html", lambda s: after(s, r'</h1>', band(["tp", "dm", "a51", "talk", "about"]))),
    "c54x_exe": lambda: edit("hosted/c54x_exe/index.html", lambda s: after(s, r'<!--/c3-pdf-->', band(["qosmo", "talk", "tp", "telnet", "dm", "about"]))),
    "qosmo": lambda: edit("hosted/qosmo/index.html", lambda s: after(s, r'<!--/c3-pdf-->', band(["c54x", "talk", "tp", "telnet", "cours", "about"]))),
    "dino":  lambda: edit("hosted/dino/index.html",  lambda s: after(s, r'</footer>', band(["talk", "fight", "tp", "about"], extra=' style="width:min(980px,100%)"'))),
    "cours": lambda: tree("hosted/cours", lambda s: before(s, r'</div>\s*</div>\s*</nav>', band(["talk", "tp", "dm", "c54x", "qosmo", "me", "about"], side=True)) if "wy-nav-side" in s else s),   # not the old-address stubs (fr/, en/)
    "me":    lambda: tree("hosted/me",    lambda s: before(s, r'<a class="sidebar-link"', band(["talk", "cours", "tp", "dm", "c54x", "qosmo", "about"], side=True)) if '<a class="sidebar-link"' in s else s),
}
for k in (sys.argv[1:] or list(JOBS)):
    JOBS[k](); print("refs:", k)

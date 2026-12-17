#!/usr/bin/env python3
"""tools/wiki.py - builds hosted/wiki/ (the wiki of c54x.org) from the hand-written pages: faq, tp, tp_real, dm, fight, telnet.
Each page is an article; its h2/h3 are the sections. Writes hosted/wiki/data.json (articles + sections, for the
search and the reading) and hosted/wiki/index.html (the reader: tree, search, arrows, keys). Run from ~/talk/quarto:
    python3 -I tools/wiki.py && python3 -I tools/nav.py hosted/wiki/index.html && python3 -I tools/cookies.py hosted/wiki/index.html"""
import hashlib, json, os, re, sys
from bs4 import BeautifulSoup
os.chdir(os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
LANG = sys.argv[1] if len(sys.argv) > 1 else "fr"      # fr: from hosted/ (and writes the reader); en, de: from i18n-out/<lang>/ (tools/i18n.py), data.json only
SOUS = {"en": ["questions people ask", "4 h, all on one PC", "the same lab, on real hardware", "from capture to Kc", "the challenge", "the VTY consoles"],
        "de": ["häufige Fragen", "4 Std., alles auf einem PC", "dasselbe Praktikum mit echter Hardware", "von der Aufnahme zum Kc", "die Herausforderung", "die VTY-Konsolen"]}
PAGES = [("faq", "FAQ", "projet, talk, console, comptes"), ("tp", "TP — banc GSM sans radio", "4 h, tout sur un PC"),
         ("tp_real", "TP — avec radio", "le même TP, sur du vrai matériel"), ("dm", "DM — casser A5/1", "de la capture au Kc"),
         ("fight", "FIGHT — l'arène A5/1", "le défi"), ("telnet", "telnet", "les consoles VTY")]
def slug(t): return re.sub(r"[^a-z0-9]+", "-", t.lower()).strip("-") or "s"
arts = []
for key, titre, sous in PAGES:
    p = ("hosted/%s/index.html" if LANG == "fr" else "i18n-out/" + LANG + "/%s/index.html") % key
    if LANG != "fr": sous = SOUS[LANG][[k for k, _, _ in PAGES].index(key)]
    if not os.path.exists(p): print("wiki: absent", p); continue
    s = BeautifulSoup(open(p, encoding="utf-8").read(), "lxml")
    b = s.body
    for t in b.find_all(["script", "style", "noscript"]): t.decompose()
    for t in b.select("#c3-cookies,nav.som"): t.decompose()
    for d in b.find_all("details"): d["open"] = ""
    for a in b.find_all("a", href=True):          # links inside the page -> inside the wiki
        h = a["href"]
        if h.startswith("#"): a["href"] = "#/%s/%s" % (key, h[1:])
        for k, _, _ in PAGES:
            if h.rstrip("/") in ("/%s" % k, "/%s/%s" % (LANG, k), "https://c54x.org/%s" % k): a["href"] = "#/%s" % k
    for t in b.find_all(["img", "video", "source"]):
        for at in ("src", "poster"):
            v = t.get(at)
            if v and not v.startswith(("http", "/", "data:")): t[at] = "/%s/%s" % (key, v)
    h1 = b.find("h1"); titre = (h1.get_text(" ", strip=True) if h1 else titre)
    secs, cur, used = [], {"id": "", "t": titre, "lv": 1, "html": [], "txt": []}, set()
    for el in list(b.children):
        n = getattr(el, "name", None)
        if n in ("h2", "h3"):
            secs.append(cur)
            i = el.get("id") or slug(el.get_text()); 
            while i in used: i += "-"
            used.add(i); el["id"] = i
            cur = {"id": i, "t": el.get_text(" ", strip=True), "lv": int(n[1]), "html": [], "txt": []}
        if n == "h1": continue
        cur["html"].append(str(el)); cur["txt"].append(el.get_text(" ", strip=True) if n else str(el).strip())
    secs.append(cur)
    out = [{"id": c["id"], "t": c["t"], "lv": c["lv"], "txt": re.sub(r"\s+", " ", " ".join(c["txt"]))[:4000]} for c in secs]
    arts.append({"k": key, "t": titre, "d": sous, "html": "".join("".join(c["html"]) for c in secs), "s": out})
    print("wiki:", key, len(secs), "sections")
OUTD = "hosted/wiki" if LANG == "fr" else "i18n-out/%s/wiki" % LANG
os.makedirs(OUTD, exist_ok=True)
D = json.dumps(arts, ensure_ascii=False, separators=(",", ":"))
open(OUTD + "/data.json", "w", encoding="utf-8").write(D)
if LANG != "fr": sys.exit(0)
v = hashlib.md5(D.encode()).hexdigest()[:10]
cv = hashlib.md5(open("tools/c3-page.css", "rb").read()).hexdigest()[:10]
H = open("tools/wiki.tpl.html", encoding="utf-8").read().replace("@V@", v).replace("@CV@", cv)
open("hosted/wiki/index.html", "w", encoding="utf-8").write(H)

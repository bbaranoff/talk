#!/usr/bin/env python3
"""tools/i18n.py - English and German copies of the hand-written French pages of c54x.org.

  python3 -I tools/i18n.py build [page...]   translate the pages into i18n-out/en/ and i18n-out/de/ (calls Google for
                                             the texts the catalog does not have yet: they are marked "mt")
  python3 -I tools/i18n.py todo [en|de]      the machine translations still to be replaced by a native one
  python3 -I tools/i18n.py set LANG "texte fr" "native translation"   (or edit tools/i18n/catalog.json: "s":"n")

The unit of translation is a block of text with its inline tags turned into <tN>..</tN> (wrappers) and <xN></xN>
(code, kbd, br, img: kept as they are). tools/i18n/catalog.json keeps {french: {en: [text, status], de: [...]}}:
status "mt" = machine (Google), "n" = native (never overwritten by the machine). The pages are served at /en/... and
/de/...; the French ones stay where they are. Scripts inside the pages (and c3-nav.js, which has its own table)
are not touched here."""
import warnings; warnings.filterwarnings("ignore")
import json, os, re, sys, time, urllib.error, urllib.parse, urllib.request
from concurrent.futures import ThreadPoolExecutor
from bs4 import BeautifulSoup, NavigableString, Tag
from bs4.element import PreformattedString as Comment   # Comment, Doctype, CData: left alone
ICI = os.path.dirname(os.path.abspath(__file__)); os.chdir(os.path.join(ICI, ".."))
CAT = os.path.join(ICI, "i18n", "catalog.json")
OUT = "i18n-out"
# source -> URL (French). about/index.html is also the home page "/".
PAGES = {"about/index.html": ["/", "/about/"], "about/texte-fr.html": ["/about/texte-fr.html"], "hosted/faq/index.html": ["/faq/"],
         "hosted/tp/index.html": ["/tp/"], "hosted/tp_real/index.html": ["/tp_real/"], "hosted/dm/index.html": ["/dm/"],
         "hosted/fight/index.html": ["/fight/"], "hosted/telnet/index.html": ["/telnet/"], "hosted/videos/index.html": ["/videos/"],
         "hosted/qosmo/index.html": ["/qosmo/"], "hosted/wiki/index.html": ["/wiki/"]}
LANGS = tuple(os.environ.get("I18N_LANGS", "en,de").split(","))
INLINE = {"a", "b", "strong", "i", "em", "span", "small", "sup", "sub", "mark", "u", "abbr", "s", "del", "ins", "q", "cite", "font", "label", "time"}
ATOM = {"code", "kbd", "br", "img", "samp", "var", "svg", "input", "wbr", "button", "select", "video", "audio", "canvas", "iframe", "math"}
SKIP = {"script", "style", "pre", "textarea", "noscript", "head", "svg", "code", "kbd", "samp", "var", "template"}
ATTRS = ("title", "alt", "placeholder", "aria-label")
LET = re.compile(r"[A-Za-zÀ-ÿ]{2,}")
cat = json.load(open(CAT, encoding="utf-8")) if os.path.exists(CAT) else {}
def save():
    json.dump(cat, open(CAT + ".tmp", "w", encoding="utf-8"), ensure_ascii=False, indent=0, sort_keys=True); os.replace(CAT + ".tmp", CAT)
def ws(s): return re.sub(r"\s+", " ", s).strip()
def inline_only(el):
    return all((isinstance(c, Tag) and (c.name in INLINE and inline_only(c) or c.name in ATOM)) or not isinstance(c, Tag) for c in el.children)
def is_unit(el):
    if el.name in SKIP or el.name in ATOM: return False
    if not inline_only(el): return False
    t = "".join(x for x in el.descendants if isinstance(x, NavigableString) and not isinstance(x, Comment) and x.parent.name not in ATOM)
    return bool(LET.search(t))
def encode(el):
    """-> (key with placeholders, parts{n: (open, close) or atom html})"""
    parts, n = {}, [0]
    def walk(e):
        o = ""
        for c in e.children:
            if isinstance(c, Comment): continue
            if isinstance(c, NavigableString): o += str(c).replace("&", "&amp;").replace("<", "&lt;").replace(">", "&gt;"); continue
            n[0] += 1; i = n[0]
            if c.name in ATOM: parts[i] = str(c); o += "<x%d></x%d>" % (i, i)
            else:
                shell = BeautifulSoup(str(c), "html.parser").find(c.name); shell.clear()
                s = str(shell); k = s.rfind("</"); parts[i] = (s[:k], s[k:]); o += "<t%d>%s</t%d>" % (i, walk(c), i)
        return o
    return ws(walk(el)), parts
def decode(s, parts):
    def r(m):
        i = int(m.group(2)); p = parts.get(i)
        if p is None: return ""
        if isinstance(p, str): return p if m.group(1) == "" else ""
        return p[0] if m.group(1) == "" else p[1]
    s = re.sub(r"<(/?)[tx](\d+)>", lambda m: r(type("M", (), {"group": lambda self, k, m=m: ("" if m.group(1) == "" else "/") if k == 1 else m.group(2)})()) if False else r2(m, parts), s)
    return s
def r2(m, parts):
    i = int(m.group(2)); p = parts.get(i); close = m.group(1) == "/"
    if p is None: return ""
    if isinstance(p, str): return "" if close else p        # atom: <xN> gives the element, </xN> nothing
    return p[1] if close else p[0]
def units(soup):
    """yield (kind, node, key, parts): kind 'el' (inner html), 'str' (text node), 'attr' (node, attr name in key[0])"""
    def go(el):
        for c in list(el.children):
            if isinstance(c, Comment): continue
            if isinstance(c, NavigableString):
                if el.name not in SKIP and LET.search(str(c)) and not inline_only_unit_parent(el): yield ("str", c, ws(str(c)), None)
                continue
            if c.name in SKIP and c.name != "head": continue
            for a in ATTRS:
                if c.get(a) and LET.search(c[a]): yield ("attr", c, ws(c[a]), a)
            if c.name == "head": yield from head(c); continue
            if is_unit(c) and c.name not in INLINE: k, p = encode(c); yield ("el", c, k, p)
            else: yield from go(c)
    def head(h):
        for t in h.find_all("title"): yield ("el", t, ws(t.get_text()), {})
        for m in h.find_all("meta"):
            if m.get("name") in ("description",) or m.get("property") in ("og:title", "og:description"):
                if m.get("content") and LET.search(m["content"]): yield ("attr", m, ws(m["content"]), "content")
    def inline_only_unit_parent(el): return False
    yield from go(soup)
MT = {}
GLOSS = {"banc": {"en": "bench", "de": "Testbench"}, "Banc": {"en": "Bench", "de": "Testbench"}}   # « le banc » = the test bench
def mt(text, tl):
    for w in GLOSS: text = re.sub(r"\b%s\b" % w, "Zxq" + w, text)
    r = mt1(text, tl)
    if r:
        for w, d in GLOSS.items(): r = re.sub(r"Zxq%s" % w, d[tl], r, flags=re.I)
    return r
def mt1(text, tl):
    u = "https://translate.googleapis.com/translate_a/single?client=gtx&sl=fr&tl=%s&dt=t&q=%s" % (tl, urllib.parse.quote(text))
    time.sleep(0.8)
    for a in range(8):
        try:
            r = json.load(urllib.request.urlopen(urllib.request.Request(u, headers={"User-Agent": "Mozilla/5.0"}), timeout=30))
            return "".join(x[0] for x in r[0] if x[0])
        except urllib.error.HTTPError as e: time.sleep(90 if e.code == 429 else 3 + 3 * a)    # 429: Google asks to slow down
        except Exception as e: time.sleep(2 + 3 * a)
    return None
def need(keys, lang):
    todo = [k for k in keys if lang not in cat.get(k, {})]
    print("i18n: %s: %d texts to translate" % (lang, len(todo))); done = 0
    if os.environ.get("I18N_NOMT"):      # list them (tools/i18n-missing.json) instead of calling Google: translate them by hand with `set`
        json.dump(todo, open("/tmp/i18n-missing-%s.json" % lang, "w", encoding="utf-8"), ensure_ascii=False, indent=1); return
    def one(k):
        t = mt(k, lang)
        return k, t
    with ThreadPoolExecutor(2) as ex:
        for k, t in ex.map(one, todo):
            if t is None: print("  failed:", k[:60]); continue
            cat.setdefault(k, {})[lang] = [t, "mt"]; done += 1
            if done % 50 == 0: save(); print("  ", done, "/", len(todo), flush=True)
    save()
def tr(k, lang): return (cat.get(k, {}).get(lang) or [None])[0]
def prefix_links(soup, lang, known):
    for a in soup.find_all(["a", "link"], href=True):
        h = a["href"]
        if h.startswith("/") and not h.startswith(("//", "/" + lang + "/")):
            p = re.split(r"[#?]", h)[0]
            if p in known: a["href"] = "/" + lang + h if p != "/" else "/" + lang + "/" + h[1:]
def render(src, lang, known):
    base = PAGES[src][0]
    soup = BeautifulSoup(open(src, encoding="utf-8").read(), "html.parser")
    for kind, node, key, extra in list(units(soup)):
        t = tr(key, lang)
        if t is None: continue
        if kind == "el":
            if node.name == "title" or not extra and kind == "el" and node.name == "title": node.string = t; continue
            node.clear(); node.append(BeautifulSoup(decode(t, extra), "html.parser"))
        elif kind == "str": node.replace_with(NavigableString(re.sub(r"^(\s*)(.*?)(\s*)$", lambda m: m.group(1) + t + m.group(3), str(node), flags=re.S)))
        else: node[extra] = t
    if soup.html: soup.html["lang"] = lang
    for t in soup.find_all(True):      # relative addresses keep pointing at the French page's own folder
        for a in ("href", "src", "poster"):
            v = t.get(a)
            if v and not re.match(r"([a-z][a-z0-9+.-]*:|/|#|\?|\$|'|\")", v, re.I) and t.name not in ("script",): t[a] = urllib.parse.urljoin(base, v)
    prefix_links(soup, lang, known)
    return str(soup)
def decode(s, parts):
    return re.sub(r"<(/?)[tx](\d+)>", lambda m: r2(m, parts), s)
def main():
    cmd = sys.argv[1] if len(sys.argv) > 1 else "build"
    if cmd == "todo":
        l = sys.argv[2] if len(sys.argv) > 2 else "en"
        for k, v in cat.items():
            if l in v and v[l][1] == "mt": print(k[:100], "→", v[l][0][:100])
        return
    if cmd == "set":
        cat.setdefault(sys.argv[3], {})[sys.argv[2]] = [sys.argv[4], "n"]; save(); return
    known = {u for us in PAGES.values() for u in us}; known |= {u + "index.html" for u in known if u.endswith("/")}
    pages = [p for p in PAGES if not sys.argv[2:] or p in sys.argv[2:]]
    keys = {}
    for p in pages:
        for kind, node, key, extra in units(BeautifulSoup(open(p, encoding="utf-8").read(), "html.parser")): keys[key] = 1
    print("i18n: %d texts in %d pages" % (len(keys), len(pages)))
    for l in LANGS: need(list(keys), l)
    for l in LANGS:
        for p in pages:
            html = render(p, l, known)
            for u in PAGES[p]:
                alt = "".join('<link rel="alternate" hreflang="%s" href="https://c54x.org%s%s">\n' % (c, "" if c == "fr" else "/" + c, u if u != "/" or c == "fr" else "/") for c in ("fr", "en", "de"))
                alt += '<link rel="alternate" hreflang="x-default" href="https://c54x.org/en%s">\n' % u + '<link rel="canonical" href="https://c54x.org/%s%s">\n' % (l, u.lstrip("/"))
                h2 = html.replace("</head>", alt + "</head>", 1) if "hreflang" not in html else html
                d = os.path.join(OUT, l, u.lstrip("/")); d = d if u.endswith(".html") else os.path.join(d, "index.html")
                os.makedirs(os.path.dirname(d), exist_ok=True); open(d, "w", encoding="utf-8").write(h2)
            print("i18n:", l, p)
main()

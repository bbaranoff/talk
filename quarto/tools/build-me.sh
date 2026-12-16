#!/bin/bash
# tools/build-me.sh - https://c54x.org/me : bbaranoff.github.io as GitHub Pages publishes it (a Jekyll site: no
# Ruby here, so the published pages are mirrored, links made relative), dressed in the c3 theme (tools/c3-me.css).
# Under /me: baseurl and the search index point there. c54x.org runs no analytics: the Google Analytics id is
# removed from the copy (the consent banner then only asks for the YouTube videos). Output: hosted/me.
set -euo pipefail
cd "$(dirname "$0")/.."
T="$PWD/hosted/.mirror"; OUT="$PWD/hosted/me"; U=https://bbaranoff.github.io
rm -rf "$T" "$OUT"; mkdir -p "$T"
( cd "$T" && wget -q --mirror --page-requisites --convert-links --adjust-extension --no-parent -e robots=off --wait=0.2 \
    "$U/" "$U/search.html" "$U/search.json" ) || true     # wget: 8 when one link of the site is dead
mv "$T/bbaranoff.github.io" "$OUT"; rm -rf "$T"
cp tools/c3-me.css "$OUT/assets/css/c3-me.css"
python3 -I - "$OUT" "$(md5sum < tools/c3-me.css | cut -c1-10)" <<'PY'
import json, os, re, sys
out, v = sys.argv[1:3]
# files saved as « site.css?v=123.css »: their real name back
for d, _, fs in os.walk(out):
    for f in fs:
        if "?v=" in f: os.replace(os.path.join(d, f), os.path.join(d, f.split("?v=")[0]))
n = 0
for d, _, fs in os.walk(out):
    for f in fs:
        if not f.endswith(".html"): continue
        p = os.path.join(d, f); s = open(p, encoding="utf-8").read()
        s = re.sub(r'%3Fv=(\d+)(?:\.css)?', r'?v=\1', s)
        s = re.sub(r'window\.site = \{ baseurl: "[^"]*", analyticsId: [^}]*\}', 'window.site = { baseurl: "/me", analyticsId: null }', s)
        m = re.search(r'<link rel="stylesheet" href="([^"]*)assets/css/site\.css[^"]*">', s)
        if m:
            s = s[:m.end()] + '\n  <link rel="stylesheet" href="/fonts/fonts.css">\n  <link rel="stylesheet" href="%sassets/css/c3-me.css?v=%s">' % (m.group(1), v) + s[m.end():]
            n += 1
        s = s.replace('content="#12141f"', 'content="#001300"')
        open(p, "w", encoding="utf-8").write(s)
p = os.path.join(out, "search.json")
if os.path.exists(p):
    j = json.load(open(p, encoding="utf-8"))
    for e in j:
        if e.get("url", "").startswith("/"): e["url"] = "/me" + e["url"]
    json.dump(j, open(p, "w", encoding="utf-8"), ensure_ascii=False)
print("c3:", n, "pages")
PY
python3 -I tools/videos.py > /dev/null   # the videos hosted on the site, in the pages they fit (see PLACES there)
python3 -I tools/refs.py me   # the orange cross-references to the other pages of c54x.org
find "$OUT" -name "*.html" -print0 | xargs -0 python3 -I tools/cookies.py --top > /dev/null   # the site cookie banner (and its intro), at the top
find "$OUT" -name "*.html" -print0 | xargs -0 python3 -I tools/nav.py > /dev/null   # the band at the top: menus, FAQ, sign in / sign up

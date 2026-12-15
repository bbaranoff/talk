#!/bin/bash
# tools/build-cours.sh - https://c54x.org/cours : the Sphinx site of ~/software-defined-radio, built as it is
# (its repository is not touched), then dressed in the c3 theme (tools/c3-rtd.css over sphinx_rtd_theme).
# The Sphinx of its requirements.txt lives in a venv outside both repositories. Output: hosted/cours.
set -euo pipefail
cd "$(dirname "$0")/.."
B="$(cd "$PWD/../.." && pwd)"   # the home of the talk tree, whoever runs this
SRC="${1:-$B/software-defined-radio}"; V="$B/.cache/c54x-sphinx-venv"; OUT="$PWD/hosted/cours"
[ -x "$V/bin/sphinx-build" ] || { /usr/bin/python3 -m venv "$V"; "$V/bin/pip" install -q -r "$SRC/requirements.txt"; }
rm -rf "$OUT" "$B/.cache/c54x-sphinx-doctrees"
"$V/bin/sphinx-build" -q -b html -d "$B/.cache/c54x-sphinx-doctrees" "$SRC/source" "$OUT"
rm -f "$OUT/.buildinfo"
cp tools/c3-rtd.css "$OUT/_static/c3-rtd.css"
v="$(md5sum < tools/c3-rtd.css | cut -c1-10)"
python3 -I - "$OUT" "$v" <<'PY'
import os, re, sys
out, v = sys.argv[1:3]; n = 0
for d, _, fs in os.walk(out):
    for f in fs:
        if not f.endswith(".html"): continue
        p = os.path.join(d, f); s = open(p, encoding="utf-8").read()
        rel = os.path.relpath(os.path.join(out, "_static", "c3-rtd.css"), d)
        link = '<link rel="stylesheet" href="/fonts/fonts.css" />\n<link rel="stylesheet" href="%s?v=%s" />\n</head>' % (rel, v)
        assert s.count("</head>") == 1, p
        open(p, "w", encoding="utf-8").write(s.replace("</head>", link)); n += 1
print("c3:", n, "pages")
PY
python3 -I tools/refs.py cours   # the orange cross-references to the other pages of c54x.org
find "$OUT" -name "*.html" -print0 | xargs -0 python3 -I tools/cookies.py > /dev/null   # the site cookie banner (and its intro)

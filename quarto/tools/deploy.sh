#!/bin/bash
# tools/deploy.sh [talk|talk2] - the deck on https://c54x.org/talk/, or talk2 (the French text under the
# slides, tools/talk2.py) on https://c54x.org/talk2/ (the home page of the site is /about;
# Apache on 159.173.149.243, behind Cloudflare).
# Cloudflare keeps a video 4 hours (max-age=14400): a re-recorded take would not show. So the talk.html
# sent there names each video and image with ?v=<its md5>: a new take is a new URL. It also gets the
# site's cookie banner (tools/site-cookies.html) and the flag of the translation (tools/c3-nav.js), which the talk does not carry. The local
# talk.html is left as Quarto wrote it. Run as the user whose ssh key the server knows (nirvana).
set -euo pipefail
cd "$(dirname "$0")/.."
T="${1:-talk}"; case "$T" in talk|talk2) ;; *) echo "deploy : talk ou talk2" >&2; exit 1 ;; esac
H=ubuntu@159.173.149.243; D=/var/www/c54x.org/$T; W=https://c54x.org/$T
mapfile -t M < <(grep -o 'demos/[A-Za-z0-9/_.-]*\.\(mp4\|png\)' "$T.html" | sort -u)
t="$(mktemp -d)"; trap 'rm -rf "$t"' EXIT
cp "$T.html" "$t/talk.html"
for f in "${M[@]}"; do
    [ -f "$f" ] || { echo "deploy : $f absent" >&2; exit 1; }
    v="$(md5sum < "$f" | cut -c1-10)"
    sed -i "s#\\(\"\\|'\\)$f\\(\\?v=[0-9a-f]*\\)\\?\\(\"\\|'\\)#\\1$f?v=$v\\3#g" "$t/talk.html"
done
# the same for the deck's own style sheets and scripts (talk_files/...): Cloudflare kept the old quarto.css
# 4 hours under the new talk.html (2026-12-13: the timeline of the new page with the grid of the old one)
mapfile -t L < <(grep -o '\(href\|src\)="'"$T"'_files/[^"?]*' "$t/talk.html" | sed 's/^[a-z]*="//' | sort -u)
for f in "${L[@]}"; do
    [ -f "$f" ] || continue
    v="$(md5sum < "$f" | cut -c1-10)"
    sed -i "s#\"$f\"#\"$f?v=$v\"#g" "$t/talk.html"
done
# the site's cookie banner (tools/site-cookies.html): in the page sent, not in the deck
python3 -I - "$t/talk.html" tools/site-cookies.html <<'PY'
import sys
p, b = sys.argv[1], open(sys.argv[2], encoding="utf-8").read()
s = open(p, encoding="utf-8").read(); i = s.rindex("</body>")
# and tools/c3-nav.js: over the slides it shows no band, only the flag of the translation (top right)
import hashlib
b += '<!--c3-nav--><script src="/c3-nav.js?v=%s"></script><!--/c3-nav-->\n' % hashlib.md5(open("tools/c3-nav.js", "rb").read()).hexdigest()[:10]
open(p, "w", encoding="utf-8").write(s[:i] + b + s[i:])
PY
rsync -a --checksum --relative "${T}_files" fonts screens/ "${M[@]}" "$H:$D/"
rsync -a --checksum "$t/talk.html" "$H:$D/index.html"
# checked through Cloudflare, as a viewer gets them
for f in "${M[@]}"; do
    v="$(md5sum < "$f" | cut -c1-10)"
    [ "$(curl -s "$W/$f?v=$v" | md5sum | cut -c1-10)" = "$v" ] || { echo "deploy : $f differe en ligne" >&2; exit 1; }
done
page="$(curl -s "$W/")"; [[ "$page" == *"?v="* ]] || { echo "deploy : la page en ligne n'a pas les ?v=" >&2; exit 1; }
[[ "$page" == *'id="c3-cookies"'* ]] || { echo "deploy : la page en ligne n'a pas la banniere de cookies" >&2; exit 1; }
for f in "${L[@]}"; do case "$f" in *.css)
    v="$(md5sum < "$f" | cut -c1-10)"
    [ "$(curl -s "$W/$f?v=$v" | md5sum | cut -c1-10)" = "$v" ] || { echo "deploy : $f differe en ligne" >&2; exit 1; } ;; esac
done
echo "c54x.org/$T : $T.html et ${#M[@]} medias a jour (verifies a travers Cloudflare)"

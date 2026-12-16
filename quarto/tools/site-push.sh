#!/bin/bash
# tools/site-push.sh - rebuilds what the tools put in the pages, and sends the site (everything but the deck, which
# is tools/deploy.sh) to c54x.org: the home page (about/), the pages of hosted/, the band, the style sheets, the
# videos already zoomed, and the Worker of /web when the band changed. Run from anywhere, as root or nirvana.
#   tools/site-push.sh            build + send          tools/site-push.sh --build   build only
set -euo pipefail
cd "$(dirname "$0")/.."
H="${C54X_HOST:-ubuntu@10.99.0.1}"; D=/var/www/c54x.org
export RSYNC_RSH="ssh -o BatchMode=yes -o ConnectTimeout=15 -o IdentitiesOnly=yes -i /home/nirvana/.ssh/id_ed25519"
# 1. the home page: slides, repositories, photos and demos, videos (which also does /videos/ and the bands), the box
for t in about-slides about-repos about-media videos about-moderation; do python3 -I tools/$t.py | tail -1; done
# 2. the style sheets with their ?v= (Cloudflare keeps a file 4 hours)
cp tools/c3-rtd.css hosted/cours/_static/c3-rtd.css; cp tools/c3-me.css hosted/me/assets/css/c3-me.css
vp=$(md5sum < tools/c3-page.css | cut -c1-10); vr=$(md5sum < tools/c3-rtd.css | cut -c1-10); vm=$(md5sum < tools/c3-me.css | cut -c1-10); vn=$(md5sum < tools/c3-nav.js | cut -c1-10)
grep -rl --include=*.html 'c3-page.css?v=' hosted about | xargs -r sed -i "s/c3-page.css?v=[0-9a-f]\{10\}/c3-page.css?v=$vp/"
grep -rl --include=*.html 'c3-rtd.css?v=' hosted/cours | xargs -r sed -i "s/c3-rtd.css?v=[0-9a-f]\{10\}/c3-rtd.css?v=$vr/"
grep -rl --include=*.html 'c3-me.css?v=' hosted/me | xargs -r sed -i "s/c3-me.css?v=[0-9a-f]\{10\}/c3-me.css?v=$vm/"
# 3. the band in every page that has it
grep -rl --include=*.html '<!--c3-nav-->' about hosted | xargs python3 -I tools/nav.py > /dev/null
[ "${1:-}" = "--build" ] && { echo "site-push: built, not sent"; exit 0; }
# 4. the videos: only those already zoomed (the others are on the server as fetched), then the pages
l=$(mktemp); trap 'rm -f "$l"' EXIT
(cd hosted/videos/v && ls -a | grep '\.zoom1\.5$' | sed 's/\.zoom1\.5$//' | awk '{print $0".mp4"; print $0".jpg"}') > "$l"
rsync -a --no-owner --no-group --files-from="$l" hosted/videos/v/ "$H:$D/videos/v/"
[ -f hosted/videos/bande-annonce.mp4 ] && rsync -a --no-owner --no-group hosted/videos/bande-annonce.mp4 hosted/videos/bande-annonce.jpg "$H:$D/videos/"
rsync -a --checksum --no-owner --no-group tools/c3-nav.js tools/c3-page.css "$H:$D/"
rsync -a --checksum --no-owner --no-group about/ "$H:$D/about/"
rsync -a --checksum --no-owner --no-group --exclude 'videos/v/' --exclude 'videos/orig/' --exclude '*.info.json' hosted/ "$H:$D/"
# the pages that exist only on the server (the deck, the English TP): their ?v= in place
$RSYNC_RSH "$H" "cd $D && sed -i 's/c3-nav.js?v=[0-9a-f]\{10\}/c3-nav.js?v=$vn/; s/c3-page.css?v=[0-9a-f]\{10\}/c3-page.css?v=$vp/' talk/index.html tp/en/index.html tp/gen_seed/index.html tp_real/en/index.html"
# 5. the door of /web (the Worker) carries the band too
W=/home/nirvana/c54x-auth
if ! grep -q "c3-nav.js?v=$vn" $W/src/index.js; then
  sed -i "s/c3-nav.js?v=[0-9a-f]\{10\}/c3-nav.js?v=$vn/" $W/src/index.js; (cd $W && npx wrangler deploy 2>&1 | grep -i 'deployed\|error')
fi
echo "site-push: sent to $H ($(wc -l < "$l" | awk '{print $1/2}') zoomed videos), https://c54x.org/ answers $(curl -s -o /dev/null -m 20 -w '%{http_code}' https://c54x.org/)"

# need.sh - sourced by the demo scripts: each need_* installs only what is missing, when a script needs it
# (Ubuntu 24.04, apt; run the scripts with sudo on a blank machine). Pinned downloads are checked by SHA-256.
SUDO=; [ "$(id -u)" = 0 ] || SUDO=sudo
need_apt() {   # need_apt PKG...: apt-get install the ones not installed yet
  local m=() p; for p in "$@"; do dpkg -s "$p" >/dev/null 2>&1 || m+=("$p"); done
  [ ${#m[@]} -eq 0 ] && return 0
  echo "need: apt install ${m[*]}" >&2
  $SUDO apt-get update -qq && DEBIAN_FRONTEND=noninteractive $SUDO apt-get install -y -qq --no-install-recommends "${m[@]}" >/dev/null
}
need_get() {   # need_get URL SHA256 DEST: download and check
  need_apt curl ca-certificates
  local t; t=$(mktemp); curl -fsSL -o "$t" "$1"
  echo "$2  $t" | sha256sum -c --quiet - || { echo "need: bad SHA-256 for $1" >&2; rm -f "$t"; return 1; }
  mv "$t" "$3"
}
need_py()      { need_apt python3; }
need_ffmpeg()  { need_apt ffmpeg fonts-dejavu-core; }
need_agg() {   # asciinema gif generator 1.9.0 (cast2mp4.sh)
  command -v agg >/dev/null && return 0
  local t; t=$(mktemp); need_get https://github.com/asciinema/agg/releases/download/v1.9.0/agg-x86_64-unknown-linux-gnu \
    f111e315cd71056b116302342553dd765b7297579ed511f111d0cedb442aeda6 "$t" && $SUDO install -m 755 "$t" /usr/local/bin/agg; rm -f "$t"
}
need_pyplot()  { need_apt python3 python3-numpy python3-matplotlib; }   # osmo/fftvideo.py (I/Q panel)
need_docker()  { command -v docker >/dev/null || need_apt docker.io; docker buildx version >/dev/null 2>&1 || need_apt docker-buildx; }   # buildx: docker build --output (demo2/build)
need_rec()     { need_docker; need_apt asciinema tmux python3 rsync; }  # recorders: asciinema in tmux, Docker
need_quarto() {   # Quarto 1.5.57 (the slides)
  command -v quarto >/dev/null && return 0
  local t=/tmp/quarto-1.5.57-linux-amd64.deb
  need_get https://github.com/quarto-dev/quarto-cli/releases/download/v1.5.57/quarto-1.5.57-linux-amd64.deb \
    eeab8c89064488acd8d659e4c29cbcf2d95a4f36cfcbacd30773a2d63507b305 "$t" && $SUDO apt-get install -y -qq "$t" >/dev/null; rm -f "$t"
}
need_playwright() {   # playwright 1.64.1 + chromium in a venv (tools/deck-video.py); sets PW_PYTHON
  local v=${PW_VENV:-/opt/demos-playwright}
  if ! "$v/bin/python" -c "import playwright" 2>/dev/null; then
    need_apt python3-venv; $SUDO python3 -m venv "$v" && $SUDO "$v/bin/pip" install -q playwright==1.64.1
  fi
  $SUDO env PLAYWRIGHT_BROWSERS_PATH="$v/browsers" "$v/bin/python" -m playwright install --with-deps chromium >/dev/null
  export PW_PYTHON=$v/bin/python PLAYWRIGHT_BROWSERS_PATH=$v/browsers
}
need_image_omo() {   # osmo-minioperator:latest, built from the public repo if missing
  docker image inspect osmo-minioperator:latest >/dev/null 2>&1 && return 0
  need_apt git; local w; w=$(mktemp -d)
  git clone -q https://github.com/bbaranoff/osmo-minioperator "$w/omo" && docker build -t osmo-minioperator "$w/omo"; rm -rf "$w"
}
need_image_demo2() {   # calypso-demo2:rec (demo2, fft-qc), built by demo2/build/build.sh if missing
  docker image inspect calypso-demo2:rec >/dev/null 2>&1 && return 0
  need_apt git python3; "$(dirname "${BASH_SOURCE[0]}")/demo2/build/build.sh"
}
owner() { chown -R "${OWNER:-${SUDO_USER:-$(id -un)}:}" "$@" 2>/dev/null || true; }   # OWNER=uid:gid   # give the outputs back to the user

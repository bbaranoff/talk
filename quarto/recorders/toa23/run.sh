#!/usr/bin/env bash
# Cold test of c54x_exe preuves/tools/toa23/reproduce.sh on a blank ubuntu:24.04, recorded with asciinema.
#   ./run.sh [path/to/reproduce.sh]
# Outputs: casts/toa23.cast, logs/toa.log, logs/summary.txt, logs/run.log
set -euo pipefail
HERE="$(cd "$(dirname "$0")" && pwd)"
. "$HERE/../need.sh"; need_docker
# reproduce.sh: argument, else the local c54x_exe, else a fresh clone of the public repo (blank machine)
if [ -n "${1:-}" ]; then SCRIPT=$(readlink -f "$1")
elif [ -f /opt/GSM/c54x_exe/preuves/tools/toa23/reproduce.sh ]; then SCRIPT=/opt/GSM/c54x_exe/preuves/tools/toa23/reproduce.sh
else need_apt git ca-certificates; rm -rf "$HERE/.src"; git clone -q --depth 1 -b 40c3 https://github.com/bbaranoff/c54x_exe "$HERE/.src/c54x_exe"
     SCRIPT=$HERE/.src/c54x_exe/preuves/tools/toa23/reproduce.sh; fi
IMG=ubuntu:24.04
docker pull -q "$IMG" >/dev/null
docker image inspect "$IMG" --format 'image: {{index .RepoDigests 0}}' | tee "$HERE/logs/run.log"
echo "c54x_exe: $(git -c safe.directory='*' -C "$(dirname "$SCRIPT")" rev-parse --short HEAD 2>/dev/null || echo unknown)" | tee -a "$HERE/logs/run.log"
rm -f "$HERE/casts/toa23.cast"
docker run --rm -v "$SCRIPT:/src/reproduce.sh:ro" -v "$HERE/casts:/out" -v "$HERE/logs:/logs" "$IMG" bash -c '
  set -e
  export DEBIAN_FRONTEND=noninteractive TERM=xterm-256color COLUMNS=80 LINES=24
  apt-get update -qq && apt-get install -y -qq --no-install-recommends \
    curl ca-certificates python3 build-essential bzip2 git asciinema >/dev/null
  mkdir -p /c54x_exe/preuves/tools/toa23 && cp /src/reproduce.sh /c54x_exe/preuves/tools/toa23/ && cd /c54x_exe
  asciinema rec -q --cols 80 --rows 24 -c "bash -c \"echo \\\$ preuves/tools/toa23/reproduce.sh; preuves/tools/toa23/reproduce.sh; echo exit status \\\$?\"" /out/toa23.cast </dev/null
  cp preuves/tools/toa23/work/toa.log preuves/tools/toa23/work/summary.txt /logs/
  chown -R '"$(stat -c %u:%g "$HERE")"' /out /logs
' 2>&1 | tee -a "$HERE/logs/run.log"
echo "== summary"; cat "$HERE/logs/summary.txt"

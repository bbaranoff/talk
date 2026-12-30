#!/usr/bin/env bash
# The free ROM of the Calypso DSP, cold: on a blank ubuntu:24.04, clone c54x_exe, qosmo, osmocom-bb and osmo-ppa at
# the tag 40c3 (osmocom-bb, upstream: a pinned commit), build GNU binutils for tic54x from Ubuntu's binutils-source, assemble rom-libre/, check its SHA-256
# against the images published in osmo-ppa, then run dsp_tester (36 tests), the vocoder against libgsm and the cycle
# count. Recorded with asciinema, like demos/toa23. No ROM of TI's is fetched or used.
#   ./run.sh                     record: casts/rom-libre.cast, logs/run.log, logs/tester.log, logs/cycles.txt, logs/rx-bruit.csv
#   ./run.sh --mp4               then (or only, with --mp4-only) videos/rom-libre.mp4 through cast2mp4.sh
# Pins: C54X_EXE_REF, QOSMO_REF, OSMOCOM_BB_REF, OSMO_PPA_REF (defaults below).
# Tools (need.sh, cast2mp4.sh): the root of this repository (TALK_DEMOS to take them elsewhere).
set -euo pipefail
HERE="$(cd "$(dirname "$0")" && pwd)"
TALK_DEMOS=${TALK_DEMOS:-$(cd "$HERE/.." && pwd)}
. "$TALK_DEMOS/need.sh"
: "${C54X_EXE_REF:=40c3}"         # the tag 40c3, on our three repositories
: "${QOSMO_REF:=40c3}"
: "${OSMOCOM_BB_REF:=231aca94a2c10e11618408f3a00d11d590d11708}"
: "${OSMO_PPA_REF:=40c3}"         # the published SHA256SUMS of the free ROM
export C54X_EXE_REF QOSMO_REF OSMOCOM_BB_REF OSMO_PPA_REF
mp4() { (cd "$HERE" && "$TALK_DEMOS/cast2mp4.sh" casts/rom-libre.cast videos/rom-libre.mp4); }
[ "${1:-}" = --mp4-only ] && { mp4; exit; }
need_docker
IMG=ubuntu:24.04
docker pull -q "$IMG" >/dev/null
mkdir -p "$HERE/casts" "$HERE/logs" "$HERE/videos"
docker image inspect "$IMG" --format 'image: {{index .RepoDigests 0}}' | tee "$HERE/logs/run.log"
echo "c54x_exe $C54X_EXE_REF qosmo $QOSMO_REF osmocom-bb $OSMOCOM_BB_REF osmo-ppa $OSMO_PPA_REF" | tee -a "$HERE/logs/run.log"
rm -f "$HERE/casts/rom-libre.cast"
docker run --rm -e C54X_EXE_REF -e QOSMO_REF -e OSMOCOM_BB_REF -e OSMO_PPA_REF \
  -v "$HERE/scene.sh:/src/scene.sh:ro" -v "$HERE/casts:/out" -v "$HERE/logs:/logs" "$IMG" bash -c '
  set -e
  export DEBIAN_FRONTEND=noninteractive TERM=xterm-256color COLUMNS=80 LINES=24
  apt-get update -qq && apt-get install -y -qq --no-install-recommends \
    build-essential git ca-certificates python3 asciinema flex bison binutils-source xz-utils pkg-config \
    autoconf automake libtool libtalloc-dev libsctp-dev libgsm1-dev >/dev/null
  mkdir -p /w
  asciinema rec -q --cols 80 --rows 24 -c "bash /src/scene.sh; echo exit status \$?" /out/rom-libre.cast </dev/null
  [ -s /w/tester.log ] || { echo "rom-libre: the scene stopped before dsp_tester, the reason is at the end of casts/rom-libre.cast"
                            chown -R '"$(stat -c %u:%g "$HERE")"' /out /logs; exit 1; }
  cp /w/tester.log /logs/tester.log
  cp /w/rx-bruit.csv /logs/rx-bruit.csv      # the blocks decoded under noise, for the slide of the price
  python3 /w/c54x_exe/tests/cycles/bilan.py /w/cycles.csv 104 > /logs/cycles.txt
  chown -R '"$(stat -c %u:%g "$HERE")"' /out /logs
' 2>&1 | tee -a "$HERE/logs/run.log"
echo "== dsp_tester"; tail -1 "$HERE/logs/tester.log"
[ "${1:-}" = --mp4 ] && mp4
exit 0

#!/usr/bin/env bash
# tools/recorders.sh [--check]: recorders/ = the scripts of the submodule demos/ that talk.sh needs to record every demo,
# copied into the talk so that « talk.sh all --no-demos » does without the submodule (its takes and videos stay there).
# Run it after a change in demos/; --check: says what differs, changes nothing (status 1).
set -euo pipefail
cd "$(dirname "$0")/.."
[ -f demos/make-all.sh ] || { echo "recorders.sh: the submodule demos/ is empty here" >&2; exit 2; }
F="make-all.sh need.sh cast2mp4.sh cast_speedup.py callouts.py commun ti screens/c123.sh demo1/boot osmo grgsm-iq/run.sh
   grgsm-iq/scene.sh arm/scene.sh dsp-onoff/scene.sh dsp-dump/scene.sh chaos/scene.sh fake-cell/scene.sh toa23/run.sh
   rom-libre/run.sh rom-libre/scene.sh"
t=$(mktemp -d); trap 'rm -rf "$t"' EXIT
tar cf - -C demos --exclude=__pycache__ --exclude=qemu.log $F | tar xf - -C "$t"; chmod 755 "$t"
if [ "${1:-}" = --check ]; then diff -rq "$t" recorders && echo "recorders/ = demos/"; exit; fi
rm -rf recorders; cp -a "$t" recorders; echo "recorders/: $(find recorders -type f | wc -l) files, $(du -sh recorders | cut -f1)"

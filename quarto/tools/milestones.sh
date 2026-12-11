#!/usr/bin/env bash
# milestones.sh: logs/milestones.md, the sync / SI / LU milestones of September 2026 as the c54x_exe journal
# (MAILBOX.md) recorded them, read from git at the commit that recorded each one. Selected, not rewritten:
# a line the journal wrapped is joined back; the prefix (commit, date) is added. Run from quarto/.
# Needs the c54x_exe repository ($C54X, default /opt/GSM/c54x_exe); without it the committed file stays.
set -euo pipefail
export LC_ALL=C
cd "$(dirname "$0")/.."
C54X="${C54X:-/opt/GSM/c54x_exe}"; VIRT="${VIRT_CALYPSO:-/root/virt_calypso}"
for r in "$C54X" "$VIRT"; do [ -d "$r/.git" ] || { echo "milestones.sh: no $r, logs/milestones.md kept"; exit 0; }; done
g() { git -c safe.directory="$C54X" -C "$C54X" "$@"; }
v() { git -c safe.directory="$VIRT" -C "$VIRT" "$@"; }
at() { printf '%s %s  ' "$1" "$(g show -s --format=%ad --date=format:'%d %b %H:%M' "$1")"; }
{ echo '```{.log}'
  # the beginning: virt_calypso's first commit, the Calypso machine in QEMU (git show --numstat: lines added, deleted, file)
  first=$(v rev-list --max-parents=0 HEAD)
  v show --numstat --format= "$first" | grep -m1 'calypso_high\.c' | tr '\t' ' ' \
    | { printf '%s %s  ' "$(v rev-parse --short "$first")" "$(v show -s --format=%ad --date=format:'%d %b %H:%M' "$first")"; cat; }
  # 20 Sep 18:54, 3c35a3e: the SB result still canned (PONT_CAN_SB, added 18 Sep by 0d3e2b4), as the journal measured it
  # the journal was in French then: the one word "avec" is shown as "with", nothing else changes
  g show 3c35a3e:MAILBOX.md | grep -m1 -E '^ +l1s\.serving_cell\.bsic .*avec PONT_CAN_SB' | sed -E 's/^ +//; s/ +/ /g; s/ avec PONT_CAN_SB/ with PONT_CAN_SB/' | { at 3c35a3e; cat; }
  # 20 Sep, 13c6c91: the SB decoded by the ROM on the live path (osmocon.log, quoted in MAILBOX.md)
  g show 13c6c91:MAILBOX.md | grep -m1 -E '^ +SB1 \(1089343:1\)' | sed -E 's/^ +//' | { at 13c6c91; cat; }
  g show 13c6c91:MAILBOX.md | grep -m1 -E '^ +=> SB 0x001001a8' | sed -E 's/^ +//' | { at 13c6c91; cat; }
  # 21 Sep, a50905b: the BCCH, SI4 with LAI 001-01-1 (a_cd words; the journal wraps the line)
  g show a50905b:MAILBOX.md | grep -A1 -m1 -E 'a_cd = 8000 06f9' | tr '\n' ' ' \
    | sed -E 's/^.*(a_cd = )/\1/; s/ +/ /g; s/ = SI4 LAI 001-01-1.*/ = SI4 LAI 001-01-1/' | { at a50905b; cat; echo; }
  # 22 Sep, 66ecaaf: the location update accepted, then the TMSI (mobile log lines, quoted in MAILBOX.md)
  g show 66ecaaf:MAILBOX.md | grep -m1 -E '^ +[0-9:]+ +LOCATION UPDATING ACCEPT \(lai=001-01-1\)$' | sed -E 's/^ +//' | { at 66ecaaf; cat; }
  g show 66ecaaf:MAILBOX.md | grep -m1 -E '^ +[0-9:]+ +got TMSI ' | sed -E 's/^ +//' | { at 66ecaaf; cat; }
  echo '```'
} > logs/milestones.md
echo "milestones.sh: logs/milestones.md"

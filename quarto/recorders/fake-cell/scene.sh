#!/usr/bin/env bash
# fake-cell: the DSP lies to the ARM about the cell. Free mode (the DSP: c54x_exe on the free ROM).
# The phone camps on the real cell, 001-01-1-6001. harvard.sh cgi forces another identity,
# 001-02-3-4, in the system information the DSP hands to the ARM: the firmware believes it, updates
# its location, and its own VTY says it is registered on 001-02-3-4. The network still sees the phone
# on the real cell: nothing went over the air. Then the setting is put back and the mobile returns.
# Second half: keep, and the take ends on the lie, the mobile camped on 001-02-3-4. The phone of the
# scene is stopped at the end, so nothing stays forced for the bench.
# On screen, only two terminals: the ARM's console (qosmocon) left, the mobile's own log right, raw.
# harvard.sh runs out of frame (its output: logs/harvard.log); the captions are the tmux status bar.
# Played by ti/run.sh fake-cell (DSPCON_ROM = the free ROM). Slide « Demo: the DSP lies about the cell ».
. "$BASE/ti/scene-lib.sh"
cd "$W"
[ -s "$ROMD/calypso_dsp.PROM0.bin" ] || { echo "fake-cell: no free ROM in $ROMD" >&2; exit 1; }
. "$BASE/ti/deux-terminaux.sh"

phase 1.5
cap "Free mode, the bench from the PPA: the network and the bridge are up. The phone: the DSP on the free ROM, QEMU, the mobile"
telephone
ecrans; phase 3
cap "The phone boots and camps. Left: the ARM's console. Right: the mobile's own log"
camp 120; phase 1; sleep 3
cap "the real cell  ·  the mobile, show ms: $(vty 'show ms' | grep -a -o 'CGI=[0-9-]*' | head -1)"
sleep 6

cap "harvard.sh cgi  ·  the cell as the mobile sees it, as the network has it, and what the DSP forces: nothing yet"
hlog harvard.log cgi
cap "$(lu harvard.log | grep -a -E 'the mobile:|the network:|forced in the DSP' | sed 's/^ *//' | paste -sd'|' | sed 's/|/  ·  /g')"
sleep 6
cap "harvard.sh cgi 1 2 3 4  ·  the DSP rewrites MCC, MNC, LAC and cell id in the system information it hands to the ARM"
hlog harvard.log cgi 1 2 3 4
cap "$(lu harvard.log | grep -a -E 'registered with CGI|back on the real cell' | sed 's/^ *//' | tail -2 | paste -sd'|' | sed 's/|/  ·  /g')"
sleep 8
cap "harvard.sh cgi 1 2 3 4 keep  ·  the lie holds: the firmware lives on a cell that does not exist"
hlog harvard.log cgi 1 2 3 4 keep
sleep 10
timeout 60 bash -c "until python3 -I $BASE/commun/vty.py 4247 'show ms' 2>/dev/null | grep -q 'CGI=001-02-3-4'; do sleep 1; done" || true
sleep 6
vty 'show ms' > after.txt
cap "the mobile, show ms: $(grep -a -o 'CGI=[0-9-]*' after.txt | head -1)  ·  $(grep -a 'mobility' after.txt | sed 's/^ *//')  ·  the network still has it on 001-01-1-6001"
sleep 8
phase end

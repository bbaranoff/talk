#!/usr/bin/env bash
# chaos: the free ROM under fire. Free mode (the DSP: c54x_exe on the free ROM, dspcon). The phone
# boots and camps; harvard.sh verifies the ROM, then runs its script « chaos »: during a call to 600,
# code grafted on the free ROM hands the ARM thirty absurd blocks at random, their fields filled with
# the signature 40c3deadbeef: fake SMS, fake calls, USSD, hold and retrieve rejects, unknown messages,
# nonsense on the SACCH, DSP errors... At the end harvard.sh puts the ROM back and verifies it word
# for word, and the mobile is still on the cell.
# On screen, only two terminals: the ARM's console (qosmocon) left, the mobile's own log right, raw.
# harvard.sh runs out of frame (its output: logs/harvard*.log); the captions are the tmux status bar.
# Played by ti/run.sh chaos (DSPCON_ROM = the free ROM). Slide « Demo: chaos, on the free ROM ».
. "$BASE/ti/scene-lib.sh"
cd "$W"
asterisk -rx "core show version" >/dev/null 2>&1 || { echo "chaos: Asterisk does not answer: osmo-all --rom-free pbx" >&2; exit 1; }
[ -s "$ROMD/calypso_dsp.PROM0.bin" ] || { echo "chaos: no free ROM in $ROMD" >&2; exit 1; }
. "$BASE/ti/deux-terminaux.sh"

phase 1.5
cap "Free mode, the bench from the PPA: the network and the bridge are up. The phone: the DSP on the free ROM, QEMU, the mobile"
telephone
ecrans; phase 3
cap "The phone boots and camps. Left: the ARM's console. Right: the mobile's own log"
camp 120; phase 1; sleep 3

cap "harvard.sh verify  ·  the free ROM in the DSP, word for word against its images, before"
hlog harvard-before.log verify
cap "before: $(lu harvard-before.log | grep -a -o 'P[DR]*OM0* *[0-9]* words *identical' | sed 's/  */ /g' | paste -sd, | sed 's/,/, /g')"
sleep 4
cap "harvard.sh run_script chaos  ·  a call to 600, then thirty absurd orders from the DSP, at random, signed 40c3deadbeef"
hlog harvard.log run_script chaos
sleep 2
cap "after: $(lu harvard.log | grep -a -o '[0-9]* lines written by the phone')  ·  ROM: $(lu harvard.log | grep -a -o 'P[DR]*OM0* *[0-9]* words *identical' | sed 's/  */ /g' | paste -sd, | sed 's/,/, /g')"
camp 60
vty 'show ms' > after.txt
sleep 2
cap "$(grep -E 'cell selection|mobility' after.txt | sed 's/^ *//' | paste -sd'|' | sed 's/|/  ·  /g')"
sleep 5
phase end

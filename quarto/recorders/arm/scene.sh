#!/usr/bin/env bash
# arm: the ARM under gdb. TI mode (the DSP: c54x_exe on TI's ROM). The phone boots and camps; then
# harvard.sh, through gdb-telnet (gdb-multiarch on QEMU's gdbstub), stops the layer 1 firmware,
# writes "hello a 40c3" into its RAM and calls its own puts(): the line comes out of the firmware's
# console (qosmocon), in colour. gdb lets go, the mobile's state shows that the ARM runs again.
# Played by ti/run.sh arm. Slide « Demo: the ARM, under gdb ».
. "$BASE/ti/scene-lib.sh"
cd "$W"

phase 1.5
say "TI mode: the network and the bridge are up; the phone is off"
run "pgrep -a -f 'pont/pont_dsp.py' | cut -c1-70; systemctl is-active osmo-bts-trx osmo-msc"
say "The phone: the DSP (c54x_exe, TI's mask ROM), then QEMU with its gdbstub, then the mobile"
telephone
vue qosmocon; phase 3
camp 120; phase 1; sleep 3

vue main; phase 1
say "The ARM: layer 1 of OsmocomBB in QEMU, under gdb (gdb-telnet, telnet 44444)"
run "harvard.sh gdb fn"
say "gdb stops the firmware, writes hello a 40c3 into its RAM, calls its puts(), lets go"
run "harvard.sh gdb demo hello"
sleep 2
vue qosmocon; sleep 8
vue main
say "The firmware's console: the line, printed by the firmware itself"
run "grep -a '40c3' qosmocon.log | tail -1"
run "vty 'show ms' | grep -E 'cell selection|mobility'"
sleep 3
phase end

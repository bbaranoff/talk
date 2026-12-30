#!/usr/bin/env bash
# ARM demo, no call: gdb writes "hello a 40c3" into the layer1 firmware's RAM (QEMU) and makes the
# firmware print it with its own puts(): it shows up in osmocon.log, in colour. Then the ARM resumes.
. /demo/lib.sh
stack
say "ARM: gdb on the layer1 firmware in QEMU writes hello a 40c3 into its RAM, then calls its puts()  (watch osmocon.log)"
run $H demo arm hello
say "Checks"
printf 'osmocon.log, lines with hello ... 40c3: %s\n' "$(grep -ac '40c3' $L/osmocon.log)"
grep -a '40c3' $L/osmocon.log | tail -1
# The end on osmocon.log itself (WINDOWS="osmocon.log:hello" in rec.sh): the firmware's console, hello a 40c3 in colour
say "Switching to osmocon.log: the firmware's console"
sleep 1; echo osmocon > /tmp/demo/view; sleep 8

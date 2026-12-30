#!/usr/bin/env bash
# ARM demo: we hold the layer1 firmware running in QEMU, through gdb, during a call;
# then gdb writes "hello a 40c3" into ARM RAM and makes the firmware print it (osmocon.log, in colour).
. /demo/lib.sh
stack
rec_start
call || { rec_stop; exit 1; }
sleep 5
say "ARM: gdb on the layer1 firmware in QEMU (gdbstub), via telnet 44444"
run $H gdb fn
run $H gdb regs
run $H gdb l1
run $H gdb cell
say "ARM: stop, state, one TDMA frame, hello 40c3 from RAM, resume  (watch osmocon.log)"
run $H demo arm
sleep 3
up && echo "call still up after the ARM demo" || echo "call dropped during the ARM demo"
hangup; sleep 2; rec_stop
say "Checks"
printf 'osmocon.log, lines with hello ... 40c3: %s\n' "$(grep -ac '40c3' $L/osmocon.log)"
grep -a '40c3' $L/osmocon.log | tail -1

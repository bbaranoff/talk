#!/usr/bin/env bash
# dsp-dump: the emulated DSP reads its own ROM, through OsmocomBB's DSP dump firmware, and the dump
# is compared with the one taken from a real phone (Pirelli DP-L10, Calypso, ROM 3606, FreeCalypso).
# QEMU runs compal_dsp_dump.highram.bin (github.com/bbaranoff/firmware): the ARM loads a small
# program into the DSP, which reads its program ROM word by word and hands it back through the
# shared memory; the firmware prints it on its console. No network: SANS_RESEAU=1 ti/run.sh dsp-dump.
# Slide « Demo: the DSP dumps its own ROM ».
. "$BASE/ti/scene-lib.sh"
cd "$W"
FWD=${DUMP_FIRMWARE:-/home/nirvana/firmware/board/compal_e88/compal_dsp_dump.highram.bin}
REEL=${DUMP_REEL:-/root/.cache/dspcon/dsp-rom-3606-dump.txt}
cp "$REEL" "$W/pirelli-dp-l10.txt"

phase 1
say "The DSP dump of OsmocomBB, run on the emulated phone"
say "1. The DSP: c54x_exe on TI's mask ROM"
montre "dspcon -r $ROMD"
rm -f /tmp/calypso_dsp.sock
win dspcon "stdbuf -oL -eL dspcon -r $ROMD 2>&1 | tee $W/dspcon.log | grep -a --line-buffered -v -E '^ +fn=' | $COUL"
for _ in $(seq 150); do ecoute /tmp/calypso_dsp.sock && break; sleep 0.2; done
say "2. QEMU with compal_dsp_dump: the ARM asks the DSP to read its own ROM, word by word"
montre "qosmocon -m romload -i 100 compal_dsp_dump.highram.bin"
# the loader's battery lines go to the log only: through the colouring pipe they slow the romload
win qosmocon "stdbuf -oL -eL qosmocon -m romload -i 100 $FWD 2>&1 | tee $W/qosmocon.log | grep -a --line-buffered -v -E '^BAT-ADC|^[[:space:]]|BCICTL|battery|bat_|^got [0-9]+ bytes' | $COUL"
attendre 240 'DSP dump' "$W/qosmocon.log"
vue qosmocon; phase 2
attendre 180 'DSP dump: PROM3' "$W/qosmocon.log"
# PROM3 is 0x2000 words, 512 lines: wait for its last one
timeout 60 bash -c "until grep -a -q '^39ff0 :' '$W/qosmocon.log'; do sleep 0.5; done"
sleep 1; phase 1
vue main
say "3. The dump, taken from the console"
run "grep -a -E '^(DSP dump|[0-9a-f]{5} :)' qosmocon.log | sed -n '/PDROM/,\$p' | tr -d '\r' > emulated.txt; wc -l emulated.txt"
grep -a -E '^(DSP dump|[0-9a-f]{5} :)' pirelli-dp-l10.txt | sed -n '/PDROM/,$p' > reel.txt
say "4. The same dump, taken from a real phone (Pirelli DP-L10, Calypso, ROM 3606)"
run "head -3 pirelli-dp-l10.txt; wc -l reel.txt"
sleep 2
say "5. diff: emulated DSP vs real silicon"
run "diff emulated.txt reel.txt; echo \"lines: \$(wc -l < reel.txt), differing: \$(diff emulated.txt reel.txt | grep -c '^<')\""
sleep 6
phase end

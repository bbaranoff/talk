#!/usr/bin/env bash
# rom-a5.sh : every access of the TI DSP ROM (PROM0) to the I/O ports 0x2800..0x2818 (A5 coprocessor),
# from the objdump tic54x disassembly. Writes logs/rom-a5-ports.log (raw tool output; the ROM itself is
# not copied into this repository). PROM0 comes from the public dump (c54x_exe rom/fetch-rom.sh).
#   PROM0=/opt/GSM/calypso_dsp.PROM0.bin OBJDUMP=/opt/GSM/c54x_exe/build-tic54x/binutils/objdump tools/rom-a5.sh
set -euo pipefail
cd "$(dirname "$0")/.."
PROM0=${PROM0:-/opt/GSM/calypso_dsp.PROM0.bin}
OBJDUMP=${OBJDUMP:-/opt/GSM/c54x_exe/build-tic54x/binutils/objdump}
PROM0_SHA=75ce5375   # first 8 hex of the SHA-256 checked by c54x_exe tools/toa23/reproduce.sh
sha=$(sha256sum < "$PROM0" | cut -c1-64)
case $sha in $PROM0_SHA*) ;; *) echo "PROM0 SHA-256 $sha, expected $PROM0_SHA..." >&2; exit 1;; esac
{
  echo "\$ sha256sum PROM0.bin"; echo "$sha  PROM0.bin"
  echo "\$ $(basename "$OBJDUMP") --version | head -1"; "$OBJDUMP" --version | head -1
  P='port[rw].*pa(1024[0-9]|1025[0-9]|1026[0-4])\b'   # pa10240..pa10264 = ports 0x2800..0x2818
  echo "\$ objdump -D -b binary -m tms320c54x --adjust-vma=0x7000 PROM0.bin | grep -E '$P'"
  "$OBJDUMP" -D -b binary -m tms320c54x --adjust-vma=0x7000 "$PROM0" | grep -E "$P" | sed -E 's/^ +//'
  # where the key stream is used: interrupt store, downlink (0x856b, called from 0x8185), uplink (0x85c1)
  A='b16c|b16f|b1a7|8183|8185|8187|856c|8575|8577|8578|85cb|85cd|85d1|85d3|85d4|85d5'
  echo "\$ objdump -D -b binary -m tms320c54x --adjust-vma=0x7000 PROM0.bin | grep -E '^ *($A):'"
  "$OBJDUMP" -D -b binary -m tms320c54x --adjust-vma=0x7000 "$PROM0" | grep -E "^ *($A):" | sed -E 's/^ +//'
  # the other code sections of the dump, same pattern (offsets from the start of each file)
  for s in PDROM PROM1 PROM2 PROM3; do
    f=$(dirname "$PROM0")/calypso_dsp.$s.bin
    echo "\$ objdump -D -b binary -m tms320c54x $s.bin | grep -E '$P'   # offsets in the file"
    "$OBJDUMP" -D -b binary -m tms320c54x "$f" | grep -E "$P" | sed -E 's/^ +//' || true
  done
  # the ARM side: where the firmware puts Kc (dsp_load_ciph_param, calypso/dsp.c), as an ARM address;
  # ARM 0xffd00000 + 2*i = DSP data word 0x0800 + i
  ELF=${ELF:-/opt/GSM/firmware/board/compal_e88/layer1.highram.elf}
  echo "\$ gdb-multiarch -batch -ex 'p &((T_NDB_MCU_DSP *)0xffd001a8)->a_kc' layer1.highram.elf   # firmware $(git -c safe.directory="*" -C "$(dirname "$ELF")/../.." rev-parse --short HEAD 2>/dev/null)"
  a=$(gdb-multiarch -q -nx -batch -ex 'p &((T_NDB_MCU_DSP *)0xffd001a8)->a_kc' "$ELF" 2>/dev/null | tail -1); echo "$a"
  v=$(grep -oE '0x[0-9a-f]+$' <<< "$a"); printf 'a_kc: ARM %s = DSP data 0x%x..0x%x\n' "$v" $(( 0x800 + (v - 0xffd00000) / 2 )) $(( 0x800 + (v - 0xffd00000) / 2 + 3 ))
} > logs/rom-a5-ports.log
echo "logs/rom-a5-ports.log : $(grep -cv '^\$' logs/rom-a5-ports.log) lines"

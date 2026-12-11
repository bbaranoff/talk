#!/usr/bin/env bash
# rom-toa.sh: the ROM lines of the "magic 23" chapter, from the objdump tic54x disassembly of PROM0 (the public
# FreeCalypso dump, not redistributed): the SB receive window (0xb21d) and the NB one (0xb2b1), the start of the
# correlation with the training sequence (0x84a4) and the SB TOA chain (0x7cbc-0x7cbf). Writes logs/rom-toa.log
# (raw tool output). Same tool and options as tools/toa23/reproduce.sh in c54x_exe. Run from quarto/:
#   PROM0=/opt/GSM/calypso_dsp.PROM0.bin OBJDUMP=/opt/GSM/c54x_exe/build-tic54x/binutils/objdump tools/rom-toa.sh
set -euo pipefail
cd "$(dirname "$0")/.."
PROM0=${PROM0:-/opt/GSM/calypso_dsp.PROM0.bin}
OBJDUMP=${OBJDUMP:-/opt/GSM/c54x_exe/build-tic54x/binutils/objdump}
[ -r "$PROM0" ] && [ -x "$OBJDUMP" ] || { echo "rom-toa.sh: no $PROM0 or $OBJDUMP, logs/rom-toa.log kept"; exit 0; }
P='^ *(84a4|7cb[c-f]|b21d|b2b1):'
{ echo "\$ sha256sum $(basename "$PROM0")"; sha256sum "$PROM0" | sed 's#  .*#  PROM0.bin#'
  echo "\$ $(basename "$OBJDUMP") --version | head -1"; "$OBJDUMP" --version | head -1
  echo "\$ objdump -D -b binary -m tms320c54x --adjust-vma=0x7000 PROM0.bin | grep -E '$P'"
  "$OBJDUMP" -D -b binary -m tms320c54x --adjust-vma=0x7000 "$PROM0" | grep -E "$P" | sed -E 's/^ +//'
} > logs/rom-toa.log
echo "rom-toa.sh: logs/rom-toa.log ($(grep -c -E '^[0-9a-f]{4}:' logs/rom-toa.log) instructions)"

# ti/scene-lib.sh: sourced by the TI-mode scenes (arm/scene.sh, dsp-onoff/scene.sh), in the tmux
# window « main » of the recording (ti/run.sh). Gives: say, run, phase, vue, win, vty, msc,
# attendre, harvard, and telephone, which starts the phone in its own windows:
#   dspcon    c54x_exe on TI's mask ROM (dspcon -r ~/.cache/dspcon/rom)
#   qosmocon  QEMU Calypso + OsmocomBB layer 1, gdbstub on 127.0.0.1:$GDB_STUB
#   gdbtel    gdb-telnet.py: gdb-multiarch on that stub, telnet 44444 (harvard.sh gdb / demo arm)
#   mobile    the OsmocomBB mobile
# Each window keeps the bench's colours: mobile colours its own lines (coupe.py cuts them without
# breaking them), qosmocon and dspcon go through qosmo-couleurs.py. Full logs in $W/*.log.
set -uo pipefail
W=${W:?}; HERE=${HERE:?}; BASE=${BASE:?}; SOCK=${SOCK:?}; HARVARD=${HARVARD:?}
G=$'\033[1;32m' Y=$'\033[1;33m' Z=$'\033[0m'
H=$(hostname -s)
GDB_STUB=${GDB_STUB:-1235}          # 1234 is the interface's rtl_tcp in gr-gsm mode
ROMD=${DSPCON_ROM:-/root/.cache/dspcon/rom}
FW=${QOSMOCON_FIRMWARE:-/opt/GSM/firmware/board/compal_e88/layer1.highram.bin}
C=/opt/GSM/operator/operateur/tools/qosmo-couleurs.py; COUL="python3 -u $C --force"; [ -f "$C" ] || COUL=cat
COUPE="python3 -u $BASE/commun/coupe.py"
export ROM_DIR=$ROMD HARVARD_DIR=$W/harvard   # harvard.sh: the ROM of dspcon, its state out of ~
say()   { printf '\n%s### %s%s\n' "$Y" "$*" "$Z"; }
run()   { printf '%sroot@%s:~#%s %s\n' "$G" "$H" "$Z" "$*"; eval "$@"; }
montre() { printf '%sroot@%s:~#%s %s\n' "$G" "$H" "$Z" "$*"; }   # shown only
phase() { echo "$(date +%s.%N) $1" >> "$W/phases"; }          # speed of the video from now on
vue()   { tmux -L "$SOCK" select-window -t "rec:$1"; }
win()   { tmux -L "$SOCK" new-window -d -t rec -n "$1" "$2"; }
vty()   { python3 -I "$BASE/commun/vty.py" 4247 "$@"; }
msc()   { python3 -I "$BASE/commun/vty.py" 4254 "$@"; }
attendre() { timeout "$1" bash -c "until grep -a -q -E '$2' '$3' 2>/dev/null; do sleep 0.5; done"; }
harvard() { "$HARVARD" "$@"; }          # straight to the terminal: harvard.sh colours only a tty
harvard.sh() { harvard "$@"; }          # the scenes type « harvard.sh ... »
ecoute() { ss -lxH 2>/dev/null | grep -qw -- "$1"; }

telephone() { # the phone, window by window; returns once the mobile is camped
  printf '%sroot@%s:~#%s %s\n' "$G" "$H" "$Z" "dspcon -r $ROMD"
  rm -f /tmp/calypso_dsp.sock
  win dspcon "stdbuf -oL -eL dspcon -r $ROMD 2>&1 | tee $W/dspcon.log | grep -a --line-buffered -v -E '^ +fn=|\\[ul-dedie\\]' | $COUL"
  for _ in $(seq 150); do ecoute /tmp/calypso_dsp.sock && break; sleep 0.2; done
  printf '%sroot@%s:~#%s %s\n' "$G" "$H" "$Z" "qosmocon $FW -- -gdb tcp:127.0.0.1:$GDB_STUB"
  win qosmocon "stdbuf -oL -eL qosmocon -m romload -i 100 $FW -- -gdb tcp:127.0.0.1:$GDB_STUB 2>&1 | tee $W/qosmocon.log | grep -a --line-buffered -v -E 'L1CTL_(DATA|PARAM)_REQ|^updating measurement|^BAT-ADC|^[[:space:]]|TOA AVG|DPLL|CNTL_|=====|bat_|BCICTL|battery' | $COUL"
  attendre 60 'running now' "$W/qosmocon.log"
  win gdbtel "cd $W && QOSMOCON_LOG=$W/qosmocon.log LC_ALL=C.UTF-8 LANG=C.UTF-8 python3 -u /opt/GSM/qosmo/tools/gdb-telnet.py --stub $GDB_STUB --elf ${FW%.bin}.elf 2>&1 | tee $W/gdbtel.log"
  for _ in $(seq 150); do ecoute /tmp/osmocom_l2 && break; sleep 0.2; done; sleep 1
  printf '%sroot@%s:~#%s %s\n' "$G" "$H" "$Z" "mobile -c ~/.osmocom/bb/mobile.cfg"
  win mobile "PULSE_SERVER=$PULSE_SERVER stdbuf -oL -eL mobile -d DMM:DCC:DRR:DLSMS -c /root/.osmocom/bb/mobile.cfg 2>&1 | tee $W/mobile.log | grep -a --line-buffered -E 'LOCATION UPDATING|new state|CM SERVICE|SETUP|CALL PROCEEDING|ALERTING|CONNECT|DISCONNECT|RELEASE|Call is|ASSIGNMENT|Changing CCCH|Mobile .1. initialized|SMS' | $COUPE 130"
}
camp() { # wait for the location update (each mobile start does one), then MM idle: a call placed
         # during the LU is rejected (« Call has been rejected »)
  # a phone already registered (same LAI, TMSI kept) does no LU at start: wait for the state, not the LU
  timeout "${1:-120}" bash -c "until python3 -I $BASE/commun/vty.py 4247 'show ms' 2>/dev/null | grep -q 'MM idle, normal service'; do sleep 1; done"
  sleep 3
}
appel_600() { # call 600, back once Asterisk has the channel up; a rejected call is placed again (3 tries)
  local n
  for n in 1 2 3; do
    run "vty 'call 1 600' | grep -v '^call'"
    timeout 20 bash -c "until asterisk -rx 'core show channels concise' 2>/dev/null | grep -q '!Up!'; do sleep 0.5; done" && return 0
    sleep 5
  done
  return 1
}
moniteur() { # the live panel (commun/moniteur.py) on the right of the main window: the DSP's state and frame, the voice's level
  tmux -L "$SOCK" split-window -h -d -t rec:main -l 31% "PULSE_SERVER=$PULSE_SERVER python3 -u $BASE/commun/moniteur.py $W/dspcon.log"
}
raccroche() { run "vty 'call 1 hangup' >/dev/null; sleep 2; asterisk -rx 'core show channels' | tail -1"; }

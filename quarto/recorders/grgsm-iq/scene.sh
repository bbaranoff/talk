#!/usr/bin/env bash
# grgsm-iq scene: played in the tmux window « main », in an xterm of the virtual screen (run.sh).
# The network and the bridge are up (osmo-all --no-rom pbx, interface --grgsm). The scene boots the
# phone in gr-gsm mode in its own tmux windows and switches the screen from one view to the other:
#   qosmocon  QEMU Calypso + OsmocomBB layer 1, no DSP (qosmocon -D none): its console
#   mobile    the OsmocomBB mobile: MM, RR, CC, SMS (MO to 10001, MT from the MSC)
#   main      this script: grgsm_capture to a file, grgsm_decode on it as the proof, the call
#   livemon   two grgsm_livemon windows on the radio of the interface (rtl_tcp 127.0.0.1:1234): the
#             I/Q of the downlink (935.2 MHz, left) and of the uplink (890.2 MHz, right), live
# The call's sound: Asterisk's announcement, decoded by the mobile (gapk) into the null sink
# gsm_audio; run.sh records its monitor with the screen. The echo after it is not shown: speech
# played into the phone's microphone did not come back (2026-12-10), to be looked at.
# Phases are written to $W/phases (wall time, speed of that stretch in the video) for run.sh.
set -uo pipefail
W=${W:?}; HERE=${HERE:?}; SOCK=${SOCK:?}
G=$'\033[1;32m' Y=$'\033[1;33m' Z=$'\033[0m'
H=$(hostname -s)
say()   { printf '\n%s### %s%s\n' "$Y" "$*" "$Z"; }
run()   { printf '%sroot@%s:~#%s %s\n' "$G" "$H" "$Z" "$*"; eval "$@"; }
montre() { printf '%sroot@%s:~#%s %s\n' "$G" "$H" "$Z" "$*"; }   # shown only: lm_lancer runs it, on free ports
phase() { echo "$(date +%s.%N) $1" >> "$W/phases"; }          # speed of the video from now on
vue()   { lm_cacher; tmux -L "$SOCK" select-window -t "rec:$1"; }
win()   { tmux -L "$SOCK" new-window -d -t rec -n "$1" "$2"; }
vty()   { python3 -I "$HERE/../commun/vty.py" 4247 "$@"; }
msc()   { python3 -I "$HERE/../commun/vty.py" 4254 "$@"; }
attendre() { timeout "$1" bash -c "until grep -a -q -E '$2' '$3' 2>/dev/null; do sleep 0.5; done"; }
# grgsm_livemon: its GUI on the virtual screen, its GSMTAP to ports nobody uses (the bench's 4729 stays free)
LM=""
lm_lancer() { # NAME MHz SERVERPORT COLLECTORPORT X
  grgsm_livemon --args=rtl_tcp=127.0.0.1:1234 -f "$2M" -s 1000000 --serverport "$3" --collectorport "$4" >"$W/livemon-$1.log" 2>&1 &
  local p=$! id=""
  for _ in $(seq 60); do id=$(xdotool search --onlyvisible --pid "$p" 2>/dev/null | head -1); [ -n "$id" ] && break; sleep 0.5; done
  xdotool windowsize "$id" 960 1080 windowmove "$id" "$5" 0; LM="$LM $id"; }
lm_montrer() { local id; for id in $LM; do xdotool windowmap "$id" windowraise "$id"; done; }
lm_cacher()  { local id; for id in $LM; do xdotool windowunmap "$id"; done 2>/dev/null; true; }
# the bench's log colours (tmux panes of the bench, c54x_exe --logs); without it, plain text
C=/opt/GSM/operator/operateur/tools/qosmo-couleurs.py; COUL="python3 -u $C --force"; [ -f "$C" ] || COUL=cat
cd "$W"

phase 1.5
say "gr-gsm mode: the network and the bridge are up; the phone is off"
run "pgrep -a -f 'pont/pont.py' | cut -c1-70; systemctl is-active osmo-bts-trx osmo-msc"

say "Boot: qosmocon -D none - QEMU Calypso, OsmocomBB layer 1 unmodified, no DSP: gr-gsm's layer 1"
printf '%sroot@%s:~#%s %s\n' "$G" "$H" "$Z" "qosmocon -D none"
win qosmocon "stdbuf -oL -eL qosmocon -D none 2>&1 | tee $W/qosmocon.log | grep -a --line-buffered -v -E 'L1CTL_(DATA|PARAM)_REQ|^updating measurement|^BAT-ADC|^[[:space:]]|TOA AVG|DPLL|CNTL_|=====|bat_|BCICTL|battery' | $COUL"
sleep 2; vue qosmocon; phase 3
attendre 60 'running now' "$W/qosmocon.log"

# The firmware waits for layer 2: no FB/SB before the mobile sends L1CTL_RESET and PM_REQ. So the
# mobile starts now, in the background, and the screen stays on the console while the cell is found.
say "The mobile: the cell, the location update"
until ss -lxH | grep -qw /tmp/osmocom_l2; do sleep 0.2; done; sleep 1
win mobile "PULSE_SERVER=$PULSE_SERVER PULSE_LATENCY_MSEC=20 stdbuf -oL -eL mobile -d DMM:DCC:DRR:DLSMS -c $W/mobile.cfg 2>&1 | tee $W/mobile.log | grep -a --line-buffered -E 'LOCATION UPDATING|new state|CM SERVICE|SETUP|CALL PROCEEDING|ALERTING|CONNECT|DISCONNECT|RELEASE|Call is|ASSIGNMENT|Changing CCCH|Mobile .1. initialized|SMS' | python3 -u $HERE/../commun/coupe.py 130"
attendre 60 '=> SB .*BSIC' "$W/qosmocon.log"; phase 1; sleep 4
vue mobile; phase 3
attendre 120 'LOCATION UPDATING ACCEPT' "$W/mobile.log"; phase 1; sleep 5

vue main; phase 1.5
run "vty 'show ms' | grep -E 'cell selection|ARFCN=|mobility'"

say "SMS sent by the phone (MO) to 10001"
run "vty 'sms 1 10001 Hello from qosmo, gr-gsm mode' | grep -v '^sms'"
vue mobile; attendre 40 'RP-ACK|SMS.*(sent|ACK)' "$W/mobile.log"; sleep 3
vue main
say "SMS from the network (MT): the MSC sends hello 40c3 to the phone"
run "msc 'subscriber imsi 001010001000001 sms sender msisdn 10001 send hello 40c3' | grep -v '^subscriber'"
vue mobile; attendre 60 'hello 40c3|RX SMS|SMS deliver' "$W/mobile.log"; sleep 3
vue main
run "tail -2 /root/.osmocom/bb/sms.txt"
say "grgsm_livemon on the air of the bench: the radio of the interface (rtl_tcp), no antenna"
montre "grgsm_livemon --args=rtl_tcp=127.0.0.1:1234 -f 935.2M -s 1000000 &   # downlink, the base station"
lm_lancer dl 935.2 4798 4799 0
montre "grgsm_livemon --args=rtl_tcp=127.0.0.1:1234 -f 890.2M -s 1000000 &   # uplink, the phone"
lm_lancer ul 890.2 4796 4797 960
lm_cacher
say "...and grgsm_capture of the downlink to a file, 8 s"
run "grgsm_capture --args=rtl_tcp=127.0.0.1:1234 -f 935.2M -s 1000000 -T 8 air.cfile >/dev/null 2>&1 &"
CAPT=$!; sleep 1; phase 1; lm_montrer; wait "$CAPT" 2>/dev/null; sleep 1
vue main; phase 1.5
run "ls -l --block-size=K air.cfile | awk '{print \$5, \$9}'"
say "The proof: grgsm_decode on the capture, the cell's broadcast channel"
grgsm_decode -c air.cfile -s 1000000 -a 1 -m BCCH -t 0 -v > grgsm-decode.out 2>/dev/null   # the whole output, kept (logs/)
montre "grgsm_decode -c air.cfile -s 1000000 -a 1 -m BCCH -t 0 -v 2>/dev/null | grep -a -m1 '^SCHBSIC'"
grep -a -m1 '^SCHBSIC' grgsm-decode.out
montre "grgsm_decode -c air.cfile -s 1000000 -a 1 -m BCCH -t 0 -v 2>/dev/null | grep -a -E '^ *[0-9]+ [0-9]+: ' | sort -u -k3 | head -4 | cut -c1-90"
grep -a -E '^ *[0-9]+ [0-9]+: ' grgsm-decode.out | sort -u -k3 | head -4 | cut -c1-90

say "Call to 600: Asterisk answers with an announcement, heard through the phone"
run "vty 'call 1 600' | grep -v '^call'"
vue mobile; phase 1
timeout 30 bash -c "until asterisk -rx 'core show channels concise' 2>/dev/null | grep -q '!Up!'; do sleep 0.5; done"
sleep 3; lm_montrer; sleep "${ANNONCE_SECS:-20}"
vue main
run "msc 'show transaction' | grep -E 'Type|Protocol specific'"
run "vty 'call 1 hangup' >/dev/null; sleep 2; asterisk -rx 'core show channels' | tail -1"
sleep 3
phase end

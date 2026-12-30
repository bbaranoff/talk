# lib.sh: helpers for the osmo-minioperator demo scenarios (run inside the container, from /demo)
cd /opt/GSM/osmo-minioperator
H=/opt/GSM/c54x_exe/harvard.sh
L=/tmp/c54x-pont
export DEMO_PAUSE=${DEMO_PAUSE:-3}
mkdir -p /tmp/demo
say()  { printf '\n\033[1;36m### %s\033[0m\n' "$*"; }
run()  { printf '\033[1;33m$ %s\033[0m\n' "$*"; "$@"; }
vty()  { printf '\033[1;33m$ telnet 127.0.0.1 4247   (mobile)> %s\033[0m\n' "$*"; python3 -I /demo/vty.py "$@"; }
pulse(){ [ -r /run/osmo-minioperator/logs/pulse_server ] && export PULSE_SERVER="$(cat /run/osmo-minioperator/logs/pulse_server)"; [ "${PULSE_SERVER:-}" = defaut ] && unset PULSE_SERVER; true; }
up()   { asterisk -rx 'core show channels concise' 2>/dev/null | grep -q '!Up!'; }
stack() {
    say "Network + phone: the README's command (DSP = TI mask ROM on c54x_exe)"
    run env INSNS=120000 ./run-dsp.sh || exit 1
    pulse
    say "Waiting for the location update"
    until grep -aq 'LOCATION UPDATING ACCEPT' $L/mobile.log 2>/dev/null; do sleep 1; done
    grep -a -m1 'LOCATION UPDATING ACCEPT' $L/mobile.log | cut -c1-86
    sleep 20   # as verif.sh: the phone resyncs after the LU, a call in the same second is ignored
}
# MIC_REC=1: also the phone's microphone (gsm_mic.monitor, what goes up the uplink), same start time
rec_start() { date +%s.%N > /tmp/demo/rec.t0; parec --device=gsm_audio.monitor --format=s16le --rate=8000 --channels=1 --raw > /tmp/demo/call.raw & echo $! > /tmp/demo/rec.pid
              if [ "${MIC_REC:-0}" = 1 ]; then parec --device=gsm_mic.monitor --format=s16le --rate=8000 --channels=1 --raw > /tmp/demo/mic.raw & echo $! >> /tmp/demo/rec.pid; fi; }
rec_stop()  { for p in $(cat /tmp/demo/rec.pid); do kill "$p" 2>/dev/null; wait "$p" 2>/dev/null; done; true; }   # only parec: other jobs (iqcap) keep running
call() {
    say "Call to the 600 (Asterisk: announcement, then echo)"
    for essai in 1 2; do
        vty "call 1 600"
        for _ in $(seq 60); do up && break; sleep 0.5; done
        up && { echo "call established (Asterisk channel Up)"; return 0; }
        vty "call 1 hangup"; sleep 10
    done
    echo "call NOT established"; return 1
}
hangup() { say "Hang up"; vty "call 1 hangup"; }

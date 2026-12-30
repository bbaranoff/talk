#!/usr/bin/env bash
# dsp-onoff: the DSP on, off, on, during a call. TI mode: Asterisk's announcement (600) comes out
# of TI's ROM vocoder, on the voice port, into gsm_audio (recorded with the screen). harvard.sh
# reads the running DSP, pauses it at a frame boundary (SIGUSR1: registers, PC in the ROM), and the
# whole chain stops, the voice with it; go (SIGUSR2) and the voice comes back. On the right, live
# (commun/moniteur.py): the DSP RUNNING or PAUSED, its frame number, and the level of the voice.
# Played by ti/run.sh dsp-onoff. Slides « Demo: the DSP, on, off, on » and « The pause, in the logs ».
. "$BASE/ti/scene-lib.sh"
cd "$W"
# the call to 600 needs Asterisk (osmo-all pbx starts it itself, not through systemd)
asterisk -rx "core show version" >/dev/null 2>&1 || { echo "dsp-onoff: Asterisk does not answer: osmo-all pbx" >&2; exit 1; }

phase 1.5
say "TI mode: the network and the bridge are up; the phone is off"
run "pgrep -a -f 'pont/pont_dsp.py' | cut -c1-70; systemctl is-active osmo-bts-trx osmo-msc"
say "The phone: the DSP (c54x_exe, TI's mask ROM), then QEMU, then the mobile"
telephone
vue dspcon; phase 3
camp 120; phase 1; sleep 3

vue main; phase 1
clear; moniteur
say "DSP ON: the running DSP, read without stopping it"
run "harvard.sh dsp"
sleep 3
clear
say "Call to 600, the echo test: Asterisk's announcement, decoded by the TI ROM's vocoder"
say "Right: the DSP's state and frame, and the level of the voice, live"
# the echo test's words, spoken into the phone's microphone once the announcement is over
sox $(for d in 1 2 3 4 5 6 7 8; do printf '/usr/share/asterisk/sounds/en/digits/%s.gsm ' $d; done) -r 8000 -c 1 "$W/chiffres.wav" pad 0 0.4 2>/dev/null \
  || sox /usr/share/asterisk/sounds/en/digits/{1,2,3,4,5,6,7,8}.gsm "$W/chiffres.wav"
appel_600
sleep 3
say "DSP OFF: pause at a frame boundary. The ARM waits for the DSP: the whole chain stops"
run "harvard.sh stop"
sleep 4
say "DSP ON again: go. The announcement goes on, then the echo test sends back what the mic hears"
run "harvard.sh go"
sleep 19
say "Into the phone's mic: one to eight. Back through the echo"
PULSE_SERVER=$PULSE_SERVER paplay --device=gsm_mic "$W/chiffres.wav"
sleep 4
say "The pause, in the DSP's log"
run "grep -a -E 'PAUSE|RESUME' dspcon.log | tail -2 | cut -c1-140"
sleep 4
raccroche
sleep 2
phase end

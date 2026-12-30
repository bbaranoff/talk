#!/usr/bin/env bash
# DSP demo: during a call, the DSP (TI mask ROM on c54x_exe) runs, is paused, then resumed.
. /demo/lib.sh
stack
rec_start
call || { rec_stop; exit 1; }
python3 -I /demo/voice.py /tmp/demo/call.raw 40
sleep 4
say "DSP ON: snapshot of the running DSP, without stopping it"
run $H dsp
say "DSP OFF: pause at a frame boundary (the ARM waits for the DSP: the whole chain stops)"
run $H stop
sleep 6
say "DSP ON again: resume"
run $H go
sleep 12
say "Echo test: 1 kHz into the phone's microphone, it must come back"
pacat --playback --device=gsm_mic --format=s16le --rate=8000 --channels=1 --raw < /demo/tone1k.raw
sleep 5
up && echo "call still up after DSP off/on" || echo "call dropped"
hangup; sleep 2; rec_stop

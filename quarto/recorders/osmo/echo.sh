#!/usr/bin/env bash
# Echo test with your voice (rec.sh with PULSE=1): call to the 600, then you say "hello 40c3" into
# the microphone; it goes up through the TI ROM vocoder (uplink), Asterisk echoes it, it comes back
# down (downlink). echotest.py shows SPEAK (mic) and ECHO (return). Sound of the MP4: the GSM downlink only.
. /demo/lib.sh
stack
rec_start
say "Echo test: call the 600, then say hello 40c3 into the microphone"
run python3 /demo/echotest.py --duree ${ECHO_SECS:-25}
sleep 2; rec_stop
say "Checks"
grep -a -c 'new state MO_CALL_PROC -> ACTIVE' $L/mobile.log | sed 's/^/mobile.log, calls ACTIVE: /'

#!/usr/bin/env bash
# FFT demo: the whole operator, then the phone's location update, an SMS sent by the network
# (osmo-msc VTY; the phone stores it in ~/.osmocom/bb/sms.txt) and a call to the 600, while the bridge's I/Q is captured live
# (iqcap.py: uplink = bursts of the TI ROM, downlink = the BTS) for the spectrum and waterfall.
. /demo/lib.sh
mkdir -p /tmp/demo
nice -n 19 python3 -I /demo/iqcap.py /tmp/demo > /tmp/demo/iqcap.log 2>&1 &
echo $! > /tmp/demo/iqcap.pid
stack
say "Location update: done, the phone is camped and registered"
grep -a -E 'LOCATION UPDATING (REQUEST|ACCEPT)|-> MM IDLE, normal service' $L/mobile.log | cut -c1-110 | tail -3
say "SMS from the network: the MSC sends hello 40c3 to the phone (MT), the phone stores it"
printf '\033[1;33m$ telnet 127.0.0.1 4254   (msc)# %s\033[0m\n' "subscriber msisdn 100101 sms sender msisdn 10001 send hello 40c3"
python3 -I /demo/msc.py "subscriber msisdn 100101 sms sender msisdn 10001 send hello 40c3"
for _ in $(seq 90); do grep -aq 'hello 40c3' /root/.osmocom/bb/sms.txt 2>/dev/null && break; sleep 1; done
run cat /root/.osmocom/bb/sms.txt
sleep 8   # back to MM IDLE before the call
rec_start
call || { rec_stop; exit 1; }
sleep 20
hangup; sleep 3; rec_stop
kill "$(cat /tmp/demo/iqcap.pid)" 2>/dev/null
say "Checks"
printf 'I/Q frames captured: uplink %s, downlink %s\n' $(( $(stat -c %s /tmp/demo/iq_ul.t) / 8 )) $(( $(stat -c %s /tmp/demo/iq_dl.t) / 8 ))
printf 'SMS stored by the phone: %s\n' "$(grep -ac 'hello 40c3' /root/.osmocom/bb/sms.txt 2>/dev/null)"

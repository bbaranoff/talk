#!/usr/bin/env bash
# uplink-live.sh [CONTAINER] [echotest.py args]: from the host, runs echotest.py in the container (same display), and right after
# Ctrl-C (or --duree) builds the MP4 with the sound: <demos>/uplink/videos/uplink.mp4 (uplink-mp4.sh).
# Extra arguments go to echotest.py (ex: --duree 25).
# CONTAINER: by default the running osmo-minioperator container (the most recent one); arguments that
# start with "-" go to echotest.py (ex: uplink-live.sh --duree 25).
if [ $# -gt 0 ] && [ "${1#-}" = "$1" ]; then C=$1; shift
else C=$(docker ps -q --filter ancestor=osmo-minioperator | head -1); fi
[ -n "$C" ] || { echo "no running osmo-minioperator container (sudo ./docker-run.sh, then ./run-dsp.sh inside)"; exit 1; }
docker exec "$C" test -e /tmp/c54x-pont/mobile.log || { echo "$C: the stack is not running (INSNS=120000 ./run-dsp.sh inside)"; exit 1; }
echo "container: $C ($(docker inspect -f '{{.Name}}' "$C"))"
HERE="$(cd "$(dirname "$0")" && pwd)"
docker cp "$HERE/echotest.py" "$C:/root/echotest.py"
docker exec "$C" rm -rf /root/echo
trap ':' INT          # Ctrl-C is for echotest.py (it gets it through the tty), not for this script
docker exec -it -e ECHO_LIVE=1 "$C" python3 /root/echotest.py --rec /root/echo "$@"
trap - INT
docker exec "$C" test -s /root/echo/echo.wav || { echo "no recording in $C:/root/echo"; exit 1; }
echo "building the MP4 ..."
exec "$HERE/uplink-mp4.sh" "$C" /root/echo

#!/usr/bin/env bash
# grgsm-iq: the gr-gsm mode, live, on the bench host (not in Docker: it is the bench, installed from
# the PPA, network and bridge started by  osmo-all --no-rom pbx). Slide « Demo: the I/Q, live ».
#   ./run.sh                 videos/grgsm-iq.mp4, logs/ (run.log, phases, qosmocon.log, mobile.log)
#   ./run.sh --mp4-only      the video again from videos/raw.mkv and logs/phases
# A screencast, not an asciinema cast: a virtual X screen (Xvfb :77, 1920x1080) holds an xterm with
# the recording tmux (scene.sh in « main », qosmocon and mobile in their windows) and the two
# grgsm_livemon windows; scene.sh switches between them. ffmpeg records the screen (x11grab) and the
# phone's loudspeaker (gsm_audio.monitor) together: the sound is in sync by construction. Then each
# stretch is sped up as scene.sh asked (logs/phases), the call in real time.
# The phone of osmo-all (qosmocon, mobile) is stopped for the recording and started again after it.
# Sound: two null sinks in the desktop's sound server, gsm_audio (the mobile's loudspeaker, gapk
# through /etc/asound.conf gsm_out) and gsm_mic (its microphone, gsm_in), unloaded at the end.
# No RF: the radio is the interface's rtl_tcp server (127.0.0.1:1234), the air of the bench as I/Q.
# Needs interface cc662b8 or later (the radio kept 3 frames back and dropped the gr-gsm uplink).
# Needs: Xvfb, xterm, xdotool, ffmpeg, tmux, gr-gsm (grgsm_livemon, grgsm_capture, grgsm_decode).
set -euo pipefail
HERE="$(cd "$(dirname "$0")" && pwd)"
SOCK=grgsmiq; DPY=:77; FS=${FS:-17}
mkdir -p "$HERE/logs" "$HERE/videos"

montage() { python3 -I "$HERE/../commun/montage.py" "$HERE"; }   # videos/raw.mkv + logs/phases -> videos/grgsm-iq.mp4
[ "${1:-}" = --mp4-only ] && { montage; exit; }

pgrep -f 'pont/pont.py' >/dev/null || { echo "run.sh: the bridge is not pont.py: osmo-all --no-rom pbx (or interface --grgsm)" >&2; exit 1; }
# Asterisk is asked itself: osmo-all may start it outside systemd
systemctl is-active -q osmo-msc && asterisk -rx "core show uptime" >/dev/null 2>&1 || { echo "run.sh: network or Asterisk down: osmo-all --no-rom pbx" >&2; exit 1; }
command -v Xvfb xterm xdotool ffmpeg tmux grgsm_livemon grgsm_capture grgsm_decode >/dev/null
W=$(mktemp -d -p /var/tmp grgsm-iq.XXXXXX)

PS=${PULSE_SERVER:-}; for s in ${PS#unix:} /run/user/*/pulse/native; do [ -S "$s" ] && PULSE_SERVER="unix:$s" pactl info >/dev/null 2>&1 && { export PULSE_SERVER="unix:$s"; break; }; done
[ -n "${PULSE_SERVER:-}" ] || { echo "run.sh: no sound server" >&2; exit 1; }
MODS=""
for k in gsm_audio gsm_mic; do pactl list short sinks | grep -qw "$k" || MODS="$MODS $(pactl load-module module-null-sink sink_name=$k rate=8000 channels=1)"; done
# the sound server remembers a sink's mute and volume by name: gsm_audio muted once comes back muted, and
# its monitor, which is what we record, gives only zeros
for k in gsm_audio gsm_mic; do pactl set-sink-mute "$k" 0; pactl set-sink-volume "$k" 100%; done

arret_tel() { for n in mobile qosmocon qemu-system-arm; do pkill -x "$n" 2>/dev/null || true; done
              for i in $(seq 25); do pgrep -x 'mobile|qosmocon|qemu-system-arm' >/dev/null || break; sleep 0.2; done; rm -f /tmp/osmocom_l2; }
# a window of osmo-all closes when its program is killed and its final « read » fails: then a new one
fenetre_tel() { tmux respawn-window -k -t "osmo-all:$1" "$2" 2>/dev/null || tmux new-window -d -t osmo-all: -n "$1" "$2" \
                || echo "run.sh: window osmo-all:$1 not restored" >&2; }
XPID=""; FPID=""
fin() {
  [ -n "$FPID" ] && kill -TERM "$FPID" 2>/dev/null && wait "$FPID" 2>/dev/null
  tmux -L "$SOCK" kill-server 2>/dev/null || true
  pkill -f "grgsm_livemon --args=rtl_tcp=127.0.0.1:1234" 2>/dev/null || true
  [ -n "$XPID" ] && kill "$XPID" 2>/dev/null
  arret_tel
  # the evidence first: under set -e, whatever fails below would end the trap before it
  cp "$W/qosmocon.log" "$W/mobile.log" "$W/phases" "$W/grgsm-decode.out" "$HERE/logs/" 2>/dev/null || true
  for m in $MODS; do pactl unload-module "$m" 2>/dev/null || true; done
  if tmux has-session -t osmo-all 2>/dev/null; then
    fenetre_tel qosmocon "bash -c 'qosmocon -D none 2>&1 | tee /tmp/osmo-all/qosmocon.log; read _'"
    fenetre_tel mobile "bash -c 'until ss -lxH | grep -qw /tmp/osmocom_l2; do sleep 0.2; done; sleep 1; mobile -c /root/.osmocom/bb/mobile_grgsm.cfg 2>&1 | tee /tmp/osmo-all/mobile.log; read _'"
  fi
  rm -rf "$W"
}
trap fin EXIT
arret_tel
cp /root/.osmocom/bb/mobile_grgsm.cfg "$W/mobile.cfg"
{ echo "date_utc: $(date -u +%Y-%m-%dT%H:%M:%SZ)  host: $(hostname -s) ($(. /etc/os-release; echo "$PRETTY_NAME"))"
  dpkg-query -W qosmo osmo-banc-interface gr-gsm osmo-bts-trx 2>/dev/null || true
  echo "interface: $(git -C /home/nirvana/interface rev-parse --short HEAD 2>/dev/null) (pont.py, radio.py)"
  echo "sound: $PULSE_SERVER, null sinks gsm_audio gsm_mic; screen: Xvfb $DPY 1920x1080, xterm DejaVu Sans Mono $FS"; } > "$HERE/logs/run.log"

Xvfb "$DPY" -screen 0 1920x1080x24 -nolisten tcp >/dev/null 2>&1 & XPID=$!
export DISPLAY=$DPY; for _ in $(seq 50); do xdotool getdisplaygeometry >/dev/null 2>&1 && break; sleep 0.1; done
tmux -L "$SOCK" kill-server 2>/dev/null || true
cat > "$W/main.sh" <<M
#!/usr/bin/env bash
W=$W HERE=$HERE SOCK=$SOCK PULSE_SERVER=$PULSE_SERVER DISPLAY=$DPY bash $HERE/scene.sh; echo \$? > $W/rc
tmux -L $SOCK kill-server
M
cat > "$W/tmux.sh" <<T
#!/usr/bin/env bash
t() { tmux -L $SOCK "\$@"; }
t -f /dev/null new-session -d -s rec -n main "$W/main.sh"
t set -g status off; t set -g allow-rename off; t set -g automatic-rename off
exec tmux -L $SOCK attach -t rec
T
chmod +x "$W/main.sh" "$W/tmux.sh"
: > "$W/phases"
ffmpeg -v error -y -f x11grab -framerate 25 -video_size 1920x1080 -i "$DPY" -f pulse -i gsm_audio.monitor \
  -c:v libx264 -preset ultrafast -crf 18 -c:a pcm_s16le "$HERE/videos/raw.mkv" </dev/null & FPID=$!
date +%s.%N > "$HERE/logs/raw.t0"
TERM=xterm-256color xterm -geometry 150x45+0+0 -fa 'DejaVu Sans Mono' -fs "$FS" -bg '#001300' -fg '#ebedf0' \
  -b 0 -bw 0 +sb -T grgsm-iq -e "$W/tmux.sh" & XT=$!
id=""; for _ in $(seq 50); do id=$(xdotool search --name '^grgsm-iq$' 2>/dev/null | head -1 || true); [ -n "$id" ] && break; sleep 0.1; done
[ -n "$id" ] && xdotool windowsize "$id" 1920 1080 windowmove "$id" 0 0
wait "$XT" || true
sleep 1; kill -TERM "$FPID"; wait "$FPID" 2>/dev/null || true; FPID=""
echo "scene exit status: $(cat "$W/rc" 2>/dev/null || echo none)" | tee -a "$HERE/logs/run.log"
cp "$W/phases" "$HERE/logs/phases"
montage
exit 0

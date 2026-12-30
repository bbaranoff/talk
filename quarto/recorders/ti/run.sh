#!/usr/bin/env bash
# ti/run.sh NAME: records a demo of the bench in TI mode (the DSP: c54x_exe on TI's mask ROM, dspcon)
# or, with DSPCON_ROM pointing at the free ROM's images, in free mode (osmo-all --rom-free pbx).
# Scene NAME/scene.sh, video NAME/videos/NAME.mp4. Demos: arm, dsp-onoff, dsp-dump (TI); chaos, fake-cell (free).
#   ti/run.sh NAME               record, then the MP4
#   ti/run.sh NAME --mp4-only    the MP4 again from NAME/videos/raw.mkv and NAME/logs/phases
# The bench is up in TI mode: osmo-all pbx (interface with pont_dsp.py, Osmocom network, Asterisk).
# The phone of osmo-all (dspcon, qosmocon, mobile) is stopped for the recording: the scene starts its
# own, in the recording's tmux, with the colours of the bench logs, and QEMU's gdbstub open for
# gdb-telnet (the "demo" of harvard.sh). After it, osmo-all's windows are started again.
# A screencast: Xvfb :77 1920x1080, an xterm with the recording tmux; ffmpeg records the screen and
# the phone's loudspeaker (gsm_audio.monitor: the voice port of the DSP, TI ROM vocoder) together.
# Then each stretch is sped up as the scene asked (logs/phases): commun/montage.py.
# Needs: Xvfb xterm xdotool ffmpeg tmux gdb-multiarch, harvard.sh of c54x_exe ($HARVARD).
set -euo pipefail
NAME=${1:?NAME (arm, dsp-onoff, dsp-dump, chaos, fake-cell)}
BASE="$(cd "$(dirname "$0")/.." && pwd)"; HERE="$BASE/$NAME"; TI="$BASE/ti"
[ -f "$HERE/scene.sh" ] || { echo "ti/run.sh: no $HERE/scene.sh" >&2; exit 1; }
SOCK=ti-$NAME; DPY=:77; FS=${FS:-17}
mkdir -p "$HERE/logs" "$HERE/videos"
[ "${2:-}" = --mp4-only ] && exec python3 -I "$BASE/commun/montage.py" "$HERE"

export HARVARD=${HARVARD:-/home/nirvana/c54x_exe/harvard.sh}
pgrep -f 'pont/pont_dsp.py' >/dev/null || { echo "ti/run.sh: the bridge is not pont_dsp.py: osmo-all pbx (TI mode)" >&2; exit 1; }
[ "${SANS_RESEAU:-}" = 1 ] || systemctl is-active -q osmo-msc || { echo "ti/run.sh: the network is down: osmo-all pbx" >&2; exit 1; }
[ -x "$HARVARD" ] || { echo "ti/run.sh: no harvard.sh ($HARVARD)" >&2; exit 1; }
for c in Xvfb xterm xdotool ffmpeg tmux gdb-multiarch dspcon qosmocon mobile; do command -v $c >/dev/null || { echo "ti/run.sh: $c missing" >&2; exit 1; }; done
W=$(mktemp -d -p /var/tmp "ti-$NAME.XXXXXX")

PS=${PULSE_SERVER:-}; for s in ${PS#unix:} /run/user/*/pulse/native; do [ -S "$s" ] && PULSE_SERVER="unix:$s" pactl info >/dev/null 2>&1 && { export PULSE_SERVER="unix:$s"; break; }; done
[ -n "${PULSE_SERVER:-}" ] || { echo "ti/run.sh: no sound server" >&2; exit 1; }
pactl list short sinks | grep -qw gsm_audio || { echo "ti/run.sh: no gsm_audio sink (interface makes it)" >&2; exit 1; }
# the sound server remembers a sink's mute and volume by name: gsm_audio muted once comes back muted, and
# its monitor, which is what we record, gives only zeros
for k in gsm_audio gsm_mic; do pactl list short sinks | grep -qw "$k" || continue; pactl set-sink-mute "$k" 0; pactl set-sink-volume "$k" 100%; done

# osmo-all's phone windows, to start them again as they were
declare -A AVANT=()
if tmux has-session -t osmo-all 2>/dev/null; then
  while IFS=$'\t' read -r n c; do case $n in dspcon|qosmocon|mobile) AVANT[$n]=$c ;; esac
  done < <(tmux list-windows -t osmo-all -F $'#{window_name}\t#{pane_start_command}')
fi
arret_tel() { for n in mobile qosmocon qemu-system-arm dspcon c54x_exe; do pkill -x "$n" 2>/dev/null || true; done
              for i in $(seq 25); do pgrep -x 'mobile|qosmocon|qemu-system-arm|dspcon|c54x_exe' >/dev/null || break; sleep 0.2; done
              rm -f /tmp/osmocom_l2; }
# tmux gives the command back quoted ("bash -c '...'"): unquoted here, or the window starts a program of
# that whole name, dies, and the phone stays off for the next demo. A window already closed: a new one
fenetre_tel() { local c=$2
  case $c in \"*\") c=${c#\"}; c=${c%\"}; c=$(printf '%s\n' "$c" | sed 's/\\\\\$/$/g; s/\\\(["\\$`]\)/\1/g') ;; esac   # nothing expanded: it holds $(seq ...)
  tmux respawn-window -k -t "osmo-all:$1" "$c" 2>/dev/null || tmux new-window -d -t osmo-all: -n "$1" "$c" \
    || echo "ti/run.sh: window osmo-all:$1 not restored" >&2; }
XPID=""; FPID=""
fin() {
  [ -n "$FPID" ] && kill -TERM "$FPID" 2>/dev/null && wait "$FPID" 2>/dev/null
  tmux -L "$SOCK" kill-server 2>/dev/null || true
  [ -n "$XPID" ] && kill "$XPID" 2>/dev/null
  arret_tel
  # the logs first: set -e also rules this trap, and a respawn can fail (a window of osmo-all gone)
  for f in dspcon.log qosmocon.log mobile.log harvard.log harvard-before.log after.txt captions phases; do cp "$W/$f" "$HERE/logs/" 2>/dev/null || true; done
  for n in dspcon qosmocon mobile; do                 # the order osmo-all starts them in
    [ -z "${AVANT[$n]:-}" ] || fenetre_tel "$n" "${AVANT[$n]}" || true
  done
  rm -rf "$W"
}
trap fin EXIT
arret_tel
{ echo "date_utc: $(date -u +%Y-%m-%dT%H:%M:%SZ)  host: $(hostname -s) ($(. /etc/os-release; echo "$PRETTY_NAME"))"
  dpkg-query -W qosmo c54x-exe osmo-banc-interface osmo-bts-trx 2>/dev/null || true
  echo "harvard.sh: $HARVARD ($(git -C "$(dirname "$HARVARD")" rev-parse --short HEAD 2>/dev/null))"
  ROMD=${DSPCON_ROM:-/root/.cache/dspcon/rom}; case $ROMD in *rom-libre*) r="free ROM ($ROMD)" ;; *) r="TI 3606" ;; esac
  echo "ROM: $r, $(sha256sum "$ROMD/calypso_dsp.PROM0.bin" 2>/dev/null | cut -c1-16) PROM0"
  echo "sound: $PULSE_SERVER, gsm_audio.monitor; screen: Xvfb $DPY 1920x1080, xterm DejaVu Sans Mono $FS"; } > "$HERE/logs/run.log"

Xvfb "$DPY" -screen 0 1920x1080x24 -nolisten tcp >/dev/null 2>&1 & XPID=$!
export DISPLAY=$DPY; for _ in $(seq 50); do xdotool getdisplaygeometry >/dev/null 2>&1 && break; sleep 0.1; done
tmux -L "$SOCK" kill-server 2>/dev/null || true
cat > "$W/main.sh" <<M
#!/usr/bin/env bash
W=$W HERE=$HERE BASE=$BASE TI=$TI SOCK=$SOCK HARVARD=$HARVARD DSPCON_ROM=${DSPCON_ROM:-} PULSE_SERVER=$PULSE_SERVER DISPLAY=$DPY bash $HERE/scene.sh; echo \$? > $W/rc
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
  -b 0 -bw 0 +sb -T "ti-$NAME" -e "$W/tmux.sh" & XT=$!
id=""; for _ in $(seq 50); do id=$(xdotool search --name "^ti-$NAME\$" 2>/dev/null | head -1 || true); [ -n "$id" ] && break; sleep 0.1; done
[ -n "$id" ] && xdotool windowsize "$id" 1920 1080 windowmove "$id" 0 0
wait "$XT" || true
sleep 1; kill -TERM "$FPID"; wait "$FPID" 2>/dev/null || true; FPID=""
echo "scene exit status: $(cat "$W/rc" 2>/dev/null || echo none)" | tee -a "$HERE/logs/run.log"
cp "$W/phases" "$HERE/logs/phases"
# the take's sound, real time, 8 kHz mono s16 (the deck measures the pause on it: tools/excerpts.sh)
ffmpeg -v error -y -i "$HERE/videos/raw.mkv" -vn -ac 1 -ar 8000 -f s16le "$HERE/logs/son.raw" || true
python3 -I "$BASE/commun/montage.py" "$HERE"
exit 0

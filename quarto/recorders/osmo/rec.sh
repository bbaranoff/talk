#!/usr/bin/env bash
# rec.sh NAME SCENARIO: records an osmo-minioperator demo with asciinema, split screen in tmux.
#   left : /demo/SCENARIO.sh in the container (arm.sh, dsp.sh), which starts the stack itself
#   right: tail -F osmocon.log (colours kept), qemu.log (ARM, QEMU), dsp.log (c54x_exe, TI ROM)
# Outputs in <demos>/NAME: casts/NAME.cast, logs/ (full logs, run.log, times.env), audio/call.raw
# SYS_PTRACE: harvard.sh stop/go/dsp read the DSP registers in /proc/<pid>/mem (not in docker-run.sh).
# No host PulseAudio (nothing is loaded into the host's sound server): run-dsp.sh starts a local
# one; the scenario records gsm_audio.monitor (ROM vocoder output) and writes its start time.
set -euo pipefail
NAME=${1:?NAME}; SCEN=${2:?SCENARIO}
HERE="$(cd "$(dirname "$0")" && pwd)"; BASE=$(cd "$HERE/.." && pwd); OUT=$BASE/$NAME
. "$BASE/need.sh"; need_rec
IMG="${IMG:-osmo-minioperator:latest}"; [ "$IMG" = osmo-minioperator:latest ] && need_image_omo
C=omo-$NAME; SOCK=omo-$NAME; COLS=${COLS:-80}; ROWS=${ROWS:-24}   # 80x24: readable from the back of a big room
mkdir -p "$OUT"/{casts,logs,audio,videos}
docker rm -f "$C" >/dev/null 2>&1 || true; tmux -L "$SOCK" kill-server 2>/dev/null || true
docker image inspect "$IMG" --format "image: $IMG {{.Id}} created {{.Created}}" | tee "$OUT/logs/run.log"
# PULSE=1: the host's PulseAudio, as docker-run.sh mounts it (your microphone into gsm_mic, gsm_audio
# on your speakers). Needed by echo.sh (you speak). Stop any other osmo-minioperator container first:
# run-dsp.sh unloads the gsm_audio / gsm_mic modules of the server it uses.
PA=()
if [ "${PULSE:-0}" = 1 ]; then
  u=${SUDO_UID:-$(id -u)}
  for s in ${PULSE_SOCK:-} /run/pulse/native /var/run/pulse/native "/run/user/$u/pulse/native"; do
    [ -S "$s" ] && { PA+=(-v "$(readlink -f "$s"):/run/pulse/native"); echo "audio: host PulseAudio via $s" | tee -a "$OUT/logs/run.log"; break; }
  done
  [ ${#PA[@]} -gt 0 ] || { echo "PULSE=1: no PulseAudio socket on the host" >&2; exit 1; }
  hh=$(getent passwd "${SUDO_USER:-$(id -un)}" | cut -d: -f6)
  [ -r "$hh/.config/pulse/cookie" ] && PA+=(-v "$hh/.config/pulse/cookie:/root/.config/pulse/cookie:ro")
fi
docker run -d --name "$C" --init --cap-add NET_ADMIN --cap-add SYS_NICE --cap-add SYS_PTRACE --device /dev/net/tun "${PA[@]}" "$IMG" sleep infinity >/dev/null
docker cp "$HERE/." "$C:/demo"
# harvard.sh disassembles with binutils tic54x objdump, absent from the image: the one built on the
# host from binutils 2.21.1 (c54x_exe tools/toa23/reproduce.sh, same Ubuntu 24.04 libc) is copied in.
OBJ=/opt/GSM/c54x_exe/build-tic54x/binutils/objdump
if [ -x "$OBJ" ]; then docker exec "$C" mkdir -p "$(dirname "$OBJ")"; docker cp "$OBJ" "$C:$OBJ"; fi

# Demo tools of the host, when they differ from the image's (qosmo .deb cc9c9c02, c54x-exe .deb 0097a4b):
# demo-layer1.py (the "demo" gdb command) and harvard.sh. Each copied file is logged with its commit.
for DL in /opt/GSM/qosmo/tools/demo-layer1.py /opt/GSM/c54x_exe/harvard.sh; do
  if [ -f "$DL" ] && ! docker exec -i "$C" cmp -s "$DL" - < "$DL"; then
    docker cp "$DL" "$C:$DL"
    r=$(git -c safe.directory='*' -C "$(dirname "$DL")" describe --always --dirty 2>/dev/null)
    echo "$(basename "$DL") from host ($r) sha256 $(sha256sum < "$DL" | cut -c1-16)" | tee -a "$OUT/logs/run.log"
  fi
done

P="$OUT/logs"
cat > "$P/.main.sh" <<M
#!/usr/bin/env bash
# WINDOWS: the scenario switches the screen by writing a window name (main, osmocon...) to /tmp/demo/view
[ -n "${WINDOWS-}" ] && ( v=main; while sleep 0.3; do n=\$(docker exec $C cat /tmp/demo/view 2>/dev/null) || continue
  [ -n "\$n" ] && [ "\$n" != "\$v" ] && tmux -L $SOCK select-window -t "rec:\$n" && v=\$n; done ) & SW=\$!
docker exec -it $C bash -c 'bash /demo/$SCEN.sh; echo \$? > /tmp/demo/rc'
sleep $([ -n "${WINDOWS-}" ] && echo 0 || echo 6)   # with WINDOWS the scenario holds its last view itself
[ -n "\${SW-}" ] && kill \$SW 2>/dev/null
tmux -L $SOCK kill-server
M
cat > "$P/.tail.sh" <<'M'
#!/usr/bin/env bash
# $1 container, $2 log, $3: "cut" cuts lines to the pane width; "quiet" hides the periodic
# L1CTL_DATA_REQ / L1CTL_PARAM_REQ / measurement-report lines (osmocon: keeps the colours)
w=$(( $(tput cols) - 1 )); c=cat
[ "${3:-}" = cut ] && c="cut -c1-$w"
[ "${3:-}" = quiet ] && c="grep -a --line-buffered -v -E \"L1CTL_(DATA|PARAM)_REQ|^updating measurement report\""
[ "${3:-}" = console ] && c="grep -a --line-buffered -v -E \"L1CTL_(DATA|PARAM)_REQ|^updating measurement report|^BAT-ADC|^[[:space:]]|TOA AVG\""
[ "${3:-}" = mobile ] && c="grep -a --line-buffered -E \"LOCATION UPDATING|-> MM IDLE|SMS|CM SERVICE|Call is answered|CONNECT|DISCONNECT|ASSIGNMENT|CIPHERING\" | cut -c1-$w"
# "hello": waits until the scenario shows this window, then the full log (unfiltered) from 6 lines before
# the first "40c3" line, as much as fits on the screen: the firmware's console around hello a 40c3
[ "${3:-}" = hello ] && exec docker exec -t "$1" bash -c "until [ \"\$(cat /tmp/demo/view 2>/dev/null)\" = ${2%.log} ]; do sleep 0.2; done; f=/tmp/c54x-pont/$2; n=\$(grep -an 40c3 \$f | head -1 | cut -d: -f1); n=\${n:-1}; a=\$(( n > 6 ? n - 6 : 1 )); sed -n \"\${a},\$(( a + \$(tput lines) - 8 ))p\" \$f; exec sleep infinity"
exec docker exec -t "$1" bash -c "f=/tmp/c54x-pont/$2; until [ -e \$f ]; do sleep 0.3; done; tail -n +1 -F \$f 2>/dev/null | $c"
M
cat > "$P/.tmux.sh" <<T
#!/usr/bin/env bash
t() { tmux -L $SOCK "\$@"; }
t -f /dev/null new-session -d -s rec -x $COLS -y $ROWS "$P/.main.sh"
t set -g status off; t set -g pane-border-status top; t set -g pane-border-format ' #{pane_title} '
t select-pane -t rec:0.0 -T 'demo: $SCEN.sh  (osmo-minioperator, DSP mode)'
$(i=0; for tl in ${TAILS-}; do   # no side panes by default (TAILS="osmocon.log:quiet qemu.log:cut ..." to add them)
  f=${tl%%:*}; m=${tl#*:}
  case $f in
    osmocon.log) ti='tail -F osmocon.log  (layer1 console; L1CTL_*_REQ and measurement lines hidden)' ;;
    qemu.log)    ti='tail -F qemu.log  (ARM, QEMU)' ;;
    dsp.log)     ti='tail -F dsp.log  (c54x_exe, TI ROM)' ;;
    mobile.log)  ti='tail -F mobile.log  (the phone: MM, SMS, call control; only those lines)' ;;
    *)           ti="tail -F $f" ;;
  esac
  if [ $i = 0 ]; then echo "t split-window -h -t rec:0.0 \"$P/.tail.sh $C $f $m\"; t select-pane -T '$ti'"
  else echo "t split-window -v -t rec:0.$i \"$P/.tail.sh $C $f $m\"; t select-pane -T '$ti'"; fi
  i=$((i + 1))
done)
$(for w in ${WINDOWS-}; do   # WINDOWS="osmocon.log:console": one full-screen window per log, shown on demand
  f=${w%%:*}; m=${w#*:}; n=${f%.log}
  echo "t new-window -d -t rec -n $n \"$P/.tail.sh $C $f $m\"; t select-pane -t rec:$n.0 -T '$f  (in the container)'"
done)
t rename-window -t rec:0 main
t set -g main-pane-width ${MAINW:-92}
t select-layout -t rec main-vertical
t select-window -t rec:main; t select-pane -t rec:main.0
exec tmux -L $SOCK attach -t rec
T
chmod +x "$P"/.main.sh "$P"/.tail.sh "$P"/.tmux.sh

T_REC0=$(date +%s.%N)
TERM=xterm-256color COLUMNS=$COLS LINES=$ROWS asciinema rec -q --overwrite --cols $COLS --rows $ROWS \
  -t "osmo-minioperator, DSP mode: $SCEN demo" -c "$P/.tmux.sh" "$OUT/casts/$NAME.cast" </dev/null || true

RC=$(docker exec "$C" cat /tmp/demo/rc 2>/dev/null || echo none)
T_CALL0=$(docker exec "$C" cat /tmp/demo/rec.t0 2>/dev/null || echo "")
for f in dsp.log qemu.log osmocon.log mobile.log; do docker cp "$C:/tmp/c54x-pont/$f" "$P/$f" 2>/dev/null || true; done
docker cp "$C:/tmp/demo/call.raw" "$OUT/audio/call.raw" 2>/dev/null || true
docker cp "$C:/tmp/demo/mic.raw" "$OUT/audio/mic.raw" 2>/dev/null || true
if docker exec "$C" test -s /tmp/demo/iq_ul.t; then mkdir -p "$OUT/iq"; for f in iq_ul.t iq_ul.f16 iq_dl.t iq_dl.f16 iqcap.log; do docker cp "$C:/tmp/demo/$f" "$OUT/iq/$f" 2>/dev/null || true; done; fi
docker rm -f "$C" >/dev/null
printf 'T_REC0=%s\nT_CALL0=%s\nRC=%s\n' "$T_REC0" "$T_CALL0" "$RC" > "$P/times.env"
echo "scenario exit status: $RC" | tee -a "$P/run.log"; cat "$P/times.env"
owner "$OUT"

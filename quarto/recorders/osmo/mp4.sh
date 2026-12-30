#!/usr/bin/env bash
# mp4.sh NAME: MP4 of a rec.sh demo. Phases start at each "### " heading of the scenario (MARK);
# the call, from the start of the gsm_audio recording to its end, plays in real time (KEEP) with
# that recording as sound (ROM vocoder output, decoded, not a microphone), silence elsewhere.
set -euo pipefail
NAME=${1:?NAME}; HERE="$(cd "$(dirname "$0")" && pwd)"; BASE=$(cd "$HERE/.." && pwd); OUT=$BASE/$NAME
. "$BASE/need.sh"; need_py
. "$OUT/logs/times.env"
# mp4.conf in the demo folder (optional): per-demo settings, e.g. KEEP_FROM_RX
[ -f "$OUT/mp4.conf" ] && . "$OUT/mp4.conf"
# KEEP_FROM_RX (regex): real time (and the call's sound) only from 2 s before the first cast line matching it,
# after the start of the recording; before it, the call setup is sped up like the rest
export KEEP_FROM_RX="${KEEP_FROM_RX-}" KEEP_FROM_SOUND="${KEEP_FROM_SOUND-}"   # KEEP_FROM_SOUND=1: then from the first sound
python3 -I - "$OUT" <<'E'
import json, re, sys, wave, os
out = sys.argv[1]; env = dict(l.strip().split("=", 1) for l in open(out + "/logs/times.env") if "=" in l)
ev = [json.loads(l) for l in open(out + "/casts/" + os.path.basename(out) + ".cast").read().splitlines()[1:]]
marks = sorted({round(t, 3) for t, k, d in ev if "### " in re.sub(r"\x1b\[[0-9;?]*[a-zA-Z]", "", d)})
if not os.path.exists(out + "/audio/call.raw") or not env.get("T_CALL0"):   # demo without a call: no sound
    open(out + "/logs/mp4.env", "w").write('MARK="%s"\nAT=\nKEEP=\n' % ",".join(map(str, marks))); print("marks", marks, "(no call, no sound)"); sys.exit(0)
raw = open(out + "/audio/call.raw", "rb").read()
if os.path.exists(out + "/audio/mic.raw"):   # echo.sh: your voice (mic, uplink) mixed with what comes back (downlink)
    import array
    a = array.array("h", raw[: len(raw) // 2 * 2]); m = array.array("h", open(out + "/audio/mic.raw", "rb").read()[: len(raw) // 2 * 2])
    for i in range(min(len(a), len(m))): a[i] = max(-32768, min(32767, a[i] + m[i]))
    raw = a.tobytes(); print("audio: call.raw (downlink) + mic.raw (microphone) mixed")
at = float(env["T_CALL0"]) - float(env["T_REC0"])
rx = os.environ.get("KEEP_FROM_RX")
if rx:
    ta = next((t for t, k, d in ev if t > at and re.search(rx, re.sub(r"\x1b\[[0-9;?]*[a-zA-Z]", "", d))), None)
    if ta is not None and ta - 2 > at:
        skip = int((ta - 2 - at) * 8000) * 2
        print("KEEP_FROM_RX %r at %.2f s: sound and real time from %.2f s (%.1f s of call setup sped up)" % (rx, ta, ta - 2, ta - 2 - at))
        raw = raw[skip:]; at = ta - 2
if os.environ.get("KEEP_FROM_SOUND") == "1":   # real time from 0.5 s before the first sound of the call (RMS over 0.1 s)
    import array, math
    a = array.array("h", raw[: len(raw) // 2 * 2]); b = 800
    r = [math.sqrt(sum(x * x for x in a[i:i + b]) / b) for i in range(0, len(a) - b, b)]
    thr = max(300.0, 4 * sorted(r)[len(r) // 2]) if r else 0
    first = next((i for i, x in enumerate(r) if x > thr), None)
    if first is not None and first * 0.1 > 0.5:
        cut = first * 0.1 - 0.5; raw = raw[int(cut * 8000) * 2:]; at += cut
        print("KEEP_FROM_SOUND: first sound %.1f s into the track, real time from %.2f s (%.1f s of silence sped up)" % (first * 0.1, at, cut))
dur = len(raw) / 16000
w = wave.open(out + "/audio/call.wav", "wb"); w.setnchannels(1); w.setsampwidth(2); w.setframerate(8000); w.writeframes(raw); w.close()
open(out + "/logs/mp4.env", "w").write('MARK="%s"\nAT=%.3f\nKEEP="%.3f:%.3f"\n' % (",".join(map(str, marks)), at, at, at + dur))
print("marks", marks); print("call audio at %.2f s, %.1f s long" % (at, dur))
E
. "$OUT/logs/mp4.env"
cd "$BASE"
# Teardown: when the scenario's docker exec ends, the stack gets SIGHUP and qemu.log prints
# "terminating on signal", and tmux clears the screen ("[server exited]"). After the demo, not part of it: the cast is cut just before.
CAST="$OUT/casts/$NAME.cast"
CUT=$(python3 -I -c 'import json,sys
for l in open(sys.argv[1]).read().splitlines()[1:]:
    e = json.loads(l)
    if "terminating on signal" in e[2] or "[server exited]" in e[2] or "\x1b[?1049l" in e[2]: print(e[0]); break   # tmux leaves its screen: cleared' "$CAST")
if [ -n "$CUT" ]; then
  T=$(mktemp --suffix=.cast); python3 -I -c 'import json,sys
L = open(sys.argv[1]).read().splitlines(); cut = float(sys.argv[2])
print(L[0]); [print(l) for l in L[1:] if json.loads(l)[0] < cut]' "$CAST" "$CUT" > "$T"
  echo "cast cut at ${CUT}s (teardown)"; CAST=$T
fi
if [ -n "$AT" ]; then set -- AUDIO="$OUT/audio/call.wav" AUDIO_AT="$AT"; else set --; fi
# subs.srt in the demo folder (times from the start of the call audio): burned into the video
[ -n "$AT" ] && [ -f "$OUT/subs.srt" ] && set -- "$@" SUBS="$OUT/subs.srt"
# callouts.tsv in the demo folder: key lines and translated headings shown large (cast2mp4.sh CALLOUTS)
[ -f "$OUT/callouts.tsv" ] && set -- "$@" CALLOUTS="$OUT/callouts.tsv"
EVM=$(mktemp)
C2M=$(mktemp)
env LC_ALL=C.UTF-8 MARK="$MARK" KEEP="$KEEP" EVMAP="$EVM" "$@" ./cast2mp4.sh "$CAST" "$OUT/videos/$NAME.mp4" | tee "$C2M"
# View switch (rec.sh WINDOWS): the first line matching VIEW_FADE_RX (pane title of the extra window) starts
# a fade from the last frame of the previous view to the new one, VIEW_FADE_DUR s, same total length.
TS=$(python3 -I - "$CAST" "$EVM" "${VIEW_FADE_RX:-\(in the container\)}" <<'PY3'
import json, re, sys
cast, evm, rx = sys.argv[1], sys.argv[2], re.compile(sys.argv[3])
ev = [json.loads(l) for l in open(cast).read().splitlines()[1:]]; to = [float(l.split()[1]) for l in open(evm)]
strip = re.compile(r"\x1b\[[0-9;?]*[A-Za-z]")
print(next(("%.3f" % o for (t, k, d), o in zip(ev, to) if rx.search(strip.sub("", d))), ""))
PY3
)
if [ -n "$TS" ]; then
  V="$OUT/videos/$NAME.mp4"; V2=$(mktemp --suffix=.mp4); FD=${VIEW_FADE_DUR:-1}
  ffmpeg -hide_banner -loglevel error -y -i "$V" -filter_complex \
    "[0:v]split[x][y];[x]trim=0:$TS,setpts=PTS-STARTPTS,tpad=stop_mode=clone:stop_duration=$FD[a];[y]trim=start=$TS,setpts=PTS-STARTPTS[b];[a][b]xfade=transition=fade:duration=$FD:offset=$TS,format=yuv420p[v]" \
    -map "[v]" -map "0:a?" -c:v libx264 -preset slow -crf 18 -c:a copy -movflags +faststart "$V2"
  mv "$V2" "$V"; echo "view switch at ${TS}s: ${FD}s fade"
fi
# I/Q captured (iqcap.py): the spectrum / waterfall panel, on the same time line (same speed-ups).
# IQ_LAYOUT=focus (default): the terminal full screen while the stack starts (the services scroll with [ OK ]),
#   then, at the first LOCATION UPDATING ACCEPT line (IQ_FADE_RX, + IQ_FADE_AFTER s), a short fade to the I/Q panel full frame,
#   with the key lines (callouts.tsv K rules) and the sped-up badges in a band below it, at their real moment.
# IQ_LAYOUT=side: terminal and panel side by side for the whole video.
if [ -s "$OUT/iq/iq_ul.t" ]; then
  need_pyplot
  V="$OUT/videos/$NAME.mp4"; PANEL=$(mktemp --suffix=.mp4); V2=$(mktemp --suffix=.mp4)
  IFS=x read -r WV HV < <(ffprobe -v error -select_streams v:0 -show_entries stream=width,height -of csv=p=0:s=x "$V")
  DUR=$(ffprobe -v error -show_entries format=duration -of csv=p=0 "$V")
  FONT=${FONT:-/usr/share/fonts/truetype/dejavu/DejaVuSansMono-Bold.ttf}
  if [ "${IQ_LAYOUT:-focus}" = side ]; then
    FFT_PHASES="$OUT/callouts.tsv" python3 -I "$HERE/fftvideo.py" "$OUT/iq" "$CAST" "$EVM" "$T_REC0" "$DUR" "${PANEL_W:-1100}" "$HV" "$PANEL"
    ffmpeg -hide_banner -loglevel error -y -i "$V" -i "$PANEL" -filter_complex "[0:v][1:v]hstack=inputs=2,pad=w='max(iw,ceil(ih*16/9/2)*2)':h='max(ih,ceil(iw*9/16/2)*2)':x='(ow-iw)/2':y='(oh-ih)/2':color=0x272822[v]" \
      -map "[v]" -map "0:a?" -c:v libx264 -preset slow -crf 18 -pix_fmt yuv420p -c:a copy -movflags +faststart "$V2"
  else
    # fade time (output time line): first cast event matching IQ_FADE_RX, mapped by the event map, + IQ_FADE_AFTER
    TF=$(python3 -I - "$CAST" "$EVM" "${IQ_FADE_RX:-LOCATION UPDATING ACCEPT \\(lai}" "${IQ_FADE_AFTER:-0}" <<'PY2'
import json, re, sys
cast, evm, rx, after = sys.argv[1], sys.argv[2], re.compile(sys.argv[3]), float(sys.argv[4])
ev = [json.loads(l) for l in open(cast).read().splitlines()[1:]]; to = [float(l.split()[1]) for l in open(evm)]
strip = re.compile(r"\x1b\[[0-9;?]*[A-Za-z]")
print("%.3f" % next(o + after for (t, k, d), o in zip(ev, to) if rx.search(strip.sub("", d))))
PY2
)
    BAND=$(( HV * 22 / 100 / 2 * 2 )); PH=$(( HV - BAND ))
    FFT_PHASES="$OUT/callouts.tsv" python3 -I "$HERE/fftvideo.py" "$OUT/iq" "$CAST" "$EVM" "$T_REC0" "$DUR" "$WV" "$PH" "$PANEL"
    # the band: K callouts only (the panel already shows the phase headings), same times as in the terminal
    KT=$(mktemp -d); grep -P '^K\t' "$OUT/callouts.tsv" > "$KT/k.tsv" || true
    BVF="pad=$WV:$HV:0:0:color=0x0b1a0f"   # band in the panel background
    [ -s "$KT/k.tsv" ] && { CV=$(python3 -I "$BASE/callouts.py" "$CAST" "$EVM" "$KT/k.tsv" "${WV}x${HV}" "$KT" "$FONT" 2>/dev/null); [ -n "$CV" ] && BVF+=",$CV"; }
    # the sped-up badges of cast2mp4.sh, top right of the panel
    while read -r a b f; do BVF+=",drawtext=fontfile=$FONT:text='>> sped up x$f':fontsize=26:fontcolor=white:box=1:boxcolor=0xC0392B@0.85:boxborderw=10:x=w-tw-24:y=20:enable='between(t,$a,$b)'"
    done < <(sed -n 's/^  sped up x\([0-9.]*\) from \([0-9.]*\)s to \([0-9.]*\)s$/\2 \3 \1/p' "$C2M")
    ffmpeg -hide_banner -loglevel error -y -i "$V" -i "$PANEL" -filter_complex \
      "[0:v]fps=30,format=yuv420p,setsar=1[a];[1:v]$BVF,fps=30,format=yuv420p,setsar=1,trim=start=$TF,setpts=PTS-STARTPTS[b];[a][b]xfade=transition=fade:duration=${IQ_FADE_DUR:-0.8}:offset=$TF[v]" \
      -map "[v]" -map "0:a?" -c:v libx264 -preset slow -crf 18 -pix_fmt yuv420p -c:a copy -movflags +faststart "$V2"
    rm -rf "$KT"; echo "I/Q focus: terminal until ${TF}s, fade to the panel (${WV}x${PH}) + callout band (${BAND}px)"
  fi
  mv "$V2" "$V"; rm -f "$PANEL"; echo "I/Q panel added: $V"
fi
rm -f "$C2M"
rm -f "$EVM"
owner "$OUT"

#!/usr/bin/env bash
# uplink-mp4.sh [CONTAINER|LOCAL_DIR] [DIR]: MP4 of an "echotest.py --rec DIR" recording (default: the running osmo-minioperator container, /root/echo).
# Copies echo.cast + the GSM tracks (dl.wav, ul.wav, echo.wav = both) into <demos>/uplink, builds videos/uplink.mp4 (the cast and
# the wavs share one clock, t=0 = start of the cast): announcement at x2, the echo in real time, then copies it all into the talk repo.
set -euo pipefail
C=${1:-$(docker ps -q --filter ancestor=osmo-minioperator | head -1)}; SRC=${2:-/root/echo}
[ -n "$C" ] || { echo "no running osmo-minioperator container: give it (or a local directory) as argument"; exit 1; }
BASE=$(cd "$(dirname "$0")/.." && pwd); . "$BASE/need.sh"
OUT=$BASE/uplink
# a copy elsewhere too when TALK_DEMOS names another demos tree (none by default: this repository is the demos)
TALK=${TALK_DEMOS:+$TALK_DEMOS/uplink}; [ -n "$TALK" ] && [ "$(readlink -f "$TALK/..")" = "$BASE" ] && TALK=
mkdir -p "$OUT"/{casts,audio,videos}
# CONTAINER may also be a local directory holding echo.cast + echo.wav
T=$(mktemp -d); if [ -d "$C" ]; then cp "$C"/echo.cast "$C"/*.wav "$T/"; else docker cp "$C:$SRC/." "$T/"; fi
cp "$T/echo.cast" "$OUT/casts/"; rm -f "$OUT"/audio/*.wav; cp "$T"/*.wav "$OUT/audio/"; rm -rf "$T"
# Sound of the video: PISTE=ul (default: the GSM uplink alone, what Asterisk receives from the phone), dl (the
# downlink: announcement and echo) or mix (both, echo.wav).
PISTE=${PISTE:-ul}; case $PISTE in ul) WAV=ul.wav ;; dl) WAV=dl.wav ;; mix) WAV=echo.wav ;; *) echo "PISTE=ul|dl|mix"; exit 1 ;; esac
[ -s "$OUT/audio/$WAV" ] || { echo "no $WAV in this recording"; exit 1; }
python3 -I -c 'import wave,array,sys
w = wave.open(sys.argv[1]); a = array.array("h", w.readframes(w.getnframes()))
sys.exit(0 if any(a) else 1)' "$OUT/audio/$WAV" || { echo "$WAV is silent from start to end: no video built (PISTE=dl for the downlink)"; exit 1; }
echo "sound of the video: $WAV"
D=$(python3 -I -c 'import wave,sys; w=wave.open(sys.argv[1]); print("%.2f" % (w.getnframes()/w.getframerate()))' "$OUT/audio/$WAV")
# MODE=hello (default): only the seconds of "hello 40c3": the first utterance after Asterisk's Echo() (read from
# the cast), found in the sound track (RMS over 0.1 s above max(600, 4 x its median)), from 0.6 s before to
# 0.8 s after, in real time. MODE=full: the whole call, call setup and announcement at x2 (SPEED), then real time.
MODE=${MODE:-hello}; SPEED=${SPEED:-2}
TE=$(python3 -I -c 'import json, sys
t = next((json.loads(l)[0] for l in open(sys.argv[1]).read().splitlines()[1:] if "Asterisk: Echo" in json.loads(l)[2]), 1.0)
print("%.2f" % t)' "$OUT/casts/echo.cast")
RT=$(mktemp --suffix=.mp4)
cd "$BASE"
# the recording terminal (103x41) is mostly empty: a copy of the cast is replayed at CAST_COLS x CAST_ROWS
# (default 88x12: its longest line on screen, 87 chars, and the ~11 lines it uses; echotest.py only moves the
# cursor up and erases lines), so the text fills the 16:9 frame. The recorded cast is not changed.
RC=$(mktemp --suffix=.cast)
python3 -I -c 'import json,sys
L = open(sys.argv[1]).read().splitlines(); h = json.loads(L[0]); h["width"], h["height"] = int(sys.argv[2]), int(sys.argv[3])
print(json.dumps(h)); [print(l) for l in L[1:]]' "$OUT/casts/echo.cast" "${CAST_COLS:-88}" "${CAST_ROWS:-12}" > "$RC"
AUDIO="$OUT/audio/$WAV" AUDIO_AT=0 KEEP="0:$D" ./cast2mp4.sh "$RC" "$RT"; rm -f "$RC"
F=/usr/share/fonts/truetype/dejavu/DejaVuSansMono-Bold.ttf
if [ "$MODE" = hello ]; then
  read -r A B < <(python3 -I - "$OUT/audio/$WAV" "$TE" <<'E'
import array, math, sys, wave
w = wave.open(sys.argv[1]); n = w.getframerate(); a = array.array("h", w.readframes(w.getnframes())); te = float(sys.argv[2])
b = n // 10; r = [math.sqrt(sum(x * x for x in a[i:i + b]) / b) for i in range(0, len(a) - b, b)]
seuil = max(600.0, 4 * sorted(r)[len(r) // 2])
on = [i for i, x in enumerate(r) if x > seuil and i * 0.1 >= te]
if not on: sys.exit("no utterance after Echo() (%.1f s) above %.0f" % (te, seuil))
d = f = on[0]
for i in on[1:]:
    if (i - f) * 0.1 > 0.8: break
    f = i
print("%.2f %.2f" % (max(0.0, d * 0.1 - 0.6), min(len(a) / n, (f + 1) * 0.1 + 0.8)))
E
  ) || { echo "hello not found in $WAV: MODE=full for the whole call"; rm -f "$RT"; exit 1; }
  echo "hello 40c3: ${A} s to ${B} s of the recording (Echo() at ${TE} s)"
  ffmpeg -hide_banner -loglevel error -y -ss "$A" -to "$B" -i "$RT" -c:v libx264 -preset slow -crf 18 -pix_fmt yuv420p \
    -c:a aac -b:a 96k -movflags +faststart "$OUT/videos/uplink.mp4"
else
  TK=$(python3 -I -c 'import sys; print("%.2f" % max(0.0, float(sys.argv[1]) - 1.0))' "$TE")
  echo "x$SPEED from 0 to ${TK} s (Echo() - 1 s), then real time to ${D} s"
  ffmpeg -hide_banner -loglevel error -y -i "$RT" -filter_complex "\
[0:v]trim=0:$TK,setpts=(PTS-STARTPTS)/$SPEED,drawtext=fontfile=$F:text='>> sped up x$SPEED':fontsize=26:fontcolor=white:box=1:boxcolor=0xC0392B@0.85:boxborderw=10:x=w-tw-24:y=20[v1];\
[0:a]atrim=0:$TK,asetpts=PTS-STARTPTS,atempo=$SPEED[a1];\
[0:v]trim=start=$TK,setpts=PTS-STARTPTS[v2];[0:a]atrim=start=$TK,asetpts=PTS-STARTPTS[a2];\
[v1][a1][v2][a2]concat=n=2:v=1:a=1[v][a]" -map "[v]" -map "[a]" \
    -c:v libx264 -preset slow -crf 18 -pix_fmt yuv420p -c:a aac -b:a 96k -movflags +faststart "$OUT/videos/uplink.mp4"
fi
rm -f "$RT" "$OUT/audio/echo-keep.wav"
if [ -n "$TALK" ] && [ -d "$(dirname "$TALK")" ]; then mkdir -p "$TALK"; rm -rf "$TALK/audio"; cp -r "$OUT"/{casts,audio,videos} "$TALK/"; else TALK=; fi
owner "$OUT"; [ -n "$TALK" ] && owner "$TALK"
echo "OK: $OUT/videos/uplink.mp4 ($D s of sound)${TALK:+, copied to $TALK}"

#!/usr/bin/env bash
# Converts an asciinema cast to MP4, with waiting moments sped up.
# Usage: cast2mp4.sh IN.cast [OUT.mp4]   (default: <cast folder>/../videos/<name>.mp4)
# CALLOUTS=file (optional): large overlays readable in the room. One rule per line, "TYPE<TAB>regex<TAB>text":
#   K = key line, box at the bottom for 4 s; H = heading, banner at the top until the next heading (8 s max).
#   text: {0} = the text matched by the regex, {1} = its first group. First occurrence only.
# Requirements: python3, agg (asciinema gif generator), ffmpeg with drawtext.
# Sound (optional): AUDIO=file.wav AUDIO_AT=<s, original cast time where the audio starts>
#   KEEP="a:b[,c:d]" (original time): ranges played in real time, so the sound stays in sync.
#   MARK="t1,t2" (original time): phase starts, for casts without a visible prompt (tmux).
#   SUBS=file.srt (with AUDIO): burned-in subtitles, times relative to the start of the audio.
set -euo pipefail
IN=${1:?usage: cast2mp4.sh IN.cast [OUT.mp4]}
TARGET=${TARGET:-6}    # max duration of a long command, in seconds
IDLE=${IDLE:-1.5}      # max silence, in seconds
FONT=${FONT:-/usr/share/fonts/truetype/dejavu/DejaVuSansMono-Bold.ttf}
HERE=$(cd "$(dirname "$0")" && pwd)
. "$HERE/need.sh"; need_py; need_ffmpeg; need_agg
OUT=${2:-$(cd "$(dirname "$IN")/.." && pwd)/videos/$(basename "${IN%.cast}").mp4}; mkdir -p "$(dirname "$OUT")"
TMP=$(mktemp -d -p "${CAST2MP4_TMP:-/var/tmp}")   # on disk: the intermediate GIF quickly outgrows a tmpfs /tmp
trap 'rm -rf "$TMP"' EXIT

SPEED_ARGS=()
IFS=, read -ra _keeps <<< "${KEEP:-}"; for k in "${_keeps[@]}"; do [ -n "$k" ] && SPEED_ARGS+=(--keep "$k"); done
IFS=, read -ra _marks <<< "${MARK:-}"; for m in "${_marks[@]}"; do [ -n "$m" ] && SPEED_ARGS+=(--mark "$m"); done
[ -n "${CALLOUTS:-}" ] && [ -z "${EVMAP:-}" ] && EVMAP="$TMP/evmap"   # callouts need the event time map
[ -n "${EVMAP:-}" ] && SPEED_ARGS+=(--evmap "$EVMAP")   # EVMAP=f: t_origin t_output of every event
[ -n "${AUDIO:-}" ] && SPEED_ARGS+=(--at "${AUDIO_AT:?AUDIO_AT required with AUDIO}" --mapout "$TMP/map")
python3 -I "$HERE/cast_speedup.py" "$IN" "$TMP/fast.cast" --target "$TARGET" --idle "$IDLE" --cmd-hold "${CMD_HOLD:-0.5}" "${SPEED_ARGS[@]}" > "$TMP/spans"

agg --font-size "${FONT_SIZE:-32}" --theme monokai --idle-time-limit 1000 \
    --last-frame-duration 4 --no-loop "$TMP/fast.cast" "$TMP/out.gif" \
    >/dev/null 2>"$TMP/agg.err" || { cat "$TMP/agg.err" >&2; exit 1; }

# "sped up xN" banner during the sped-up spans.
VF="fps=30,scale=trunc(iw/2)*2:trunc(ih/2)*2"   # fps first: a still GIF frame lasts seconds, overlays must be evaluated on every output frame
while read -r s e f; do
  [ "$f" = 1 ] && continue   # a span not actually sped up: no banner
  VF+=",drawtext=fontfile=$FONT:text='>> sped up x$f':fontsize=26:fontcolor=white:box=1:boxcolor=0xC0392B@0.85:boxborderw=10:x=w-tw-24:y=20:enable='between(t,$s,$e)'"
done < "$TMP/spans"

if [ -n "${CALLOUTS:-}" ]; then
  WHC=$(ffprobe -v error -select_streams v:0 -show_entries stream=width,height -of csv=p=0:s=x "$TMP/out.gif")
  python3 -I "$HERE/callouts.py" "$IN" "$EVMAP" "$CALLOUTS" "$WHC" "$TMP" "$FONT" > "$TMP/callouts.vf"
  [ -s "$TMP/callouts.vf" ] && VF+=",$(cat "$TMP/callouts.vf")"
fi

if [ -n "${SUBS:-}" ]; then
  # .srt relative to the start of the audio -> .ass shifted by AT_OUT, at the video size (bottom band, dark background)
  : "${AUDIO:?SUBS needs AUDIO}"
  AT_SUB=$(awk '{print $2; exit}' "$TMP/map")
  WH=$(ffprobe -v error -select_streams v:0 -show_entries stream=width,height -of csv=p=0:s=x "$TMP/out.gif")
  # band under the picture (terminal colour) for the subtitles: they do not hide the terminal
  H0=${WH#*x}; BAND=$(( (H0 / 34) * 4 )); BAND=$(( BAND + BAND % 2 )); WH="${WH%x*}x$(( H0 + BAND ))"
  python3 -I - "$SUBS" "$AT_SUB" "$WH" "$TMP/subs.ass" <<'PY'
import re, sys
src, at, wh, dst = sys.argv[1], float(sys.argv[2]), sys.argv[3], sys.argv[4]
w, h = (int(v) for v in wh.split("x"))
def t(s):
    hh, mm, rest = s.split(":"); ss, ms = rest.split(",")
    return int(hh) * 3600 + int(mm) * 60 + int(ss) + int(ms) / 1000 + at
def a(x):
    return "%d:%02d:%05.2f" % (x // 3600, x % 3600 // 60, x % 60)
out = ["[Script Info]", "ScriptType: v4.00+", "PlayResX: %d" % w, "PlayResY: %d" % h, "WrapStyle: 0", "",
       "[V4+ Styles]",
       "Format: Name, Fontname, Fontsize, PrimaryColour, SecondaryColour, OutlineColour, BackColour, Bold, Italic, Underline, StrikeOut, ScaleX, ScaleY, Spacing, Angle, BorderStyle, Outline, Shadow, Alignment, MarginL, MarginR, MarginV, Encoding",
       "Style: S,DejaVu Sans,%d,&H00FFFFFF,&H00FFFFFF,&H00000000,&H00000000,1,0,0,0,100,100,0,0,1,0,0,2,60,60,%d,1" % (max(24, h // 38), max(12, h // 120)),
       "", "[Events]", "Format: Layer, Start, End, Style, Name, MarginL, MarginR, MarginV, Effect, Text"]
for blk in re.split(r"\n\s*\n", open(src, encoding="utf-8").read().strip()):
    lines = blk.strip().splitlines()
    s, e = (x.strip() for x in lines[1].split("-->"))
    out.append("Dialogue: 0,%s,%s,S,,0,0,0,,%s" % (a(t(s)), a(t(e)), "\\N".join(lines[2:])))
open(dst, "w", encoding="utf-8").write("\n".join(out) + "\n")
PY
  VF+=",pad=iw:ih+$BAND:0:0:0x272822,subtitles=$TMP/subs.ass"
fi

# pad to 16:9 with the terminal background (monokai #272822): the video fills a 16:9 slide frame, no black bars
VF+=",pad=w='max(iw,ceil(ih*16/9/2)*2)':h='max(ih,ceil(iw*9/16/2)*2)':x='(ow-iw)/2':y='(oh-ih)/2':color=0x272822"

if [ -n "${AUDIO:-}" ]; then
  # the audio starts at the output time matching AUDIO_AT; padded with silence to the end
  AT_OUT=$(awk '{print $2; exit}' "$TMP/map"); MS=$(awk -v t="$AT_OUT" 'BEGIN{printf "%d", t*1000}')
  # exact video duration (last event + agg's last-frame-duration): the audio is padded
  # up to there by apad=whole_dur, without -shortest (which, with apad, ends in "No space left on device")
  VDUR=$(python3 -I -c 'import json,sys; print(json.loads(open(sys.argv[1]).read().splitlines()[-1])[0] + 4)' "$TMP/fast.cast")
  ffmpeg -hide_banner -loglevel error -y -i "$TMP/out.gif" -i "$AUDIO" \
    -filter_complex "[0:v]$VF[v];[1:a]aresample=48000,adelay=${MS}:all=1,apad=whole_dur=${VDUR},atrim=0:${VDUR}[a]" -map "[v]" -map "[a]" \
    -c:v libx264 -preset slow -crf 18 -pix_fmt yuv420p -r 30 -c:a aac -b:a 128k -movflags +faststart "$OUT"
  echo "  sound: $(basename "$AUDIO") at ${AT_OUT}s in the video (original time ${AUDIO_AT}s)"
else
  ffmpeg -hide_banner -loglevel error -y -i "$TMP/out.gif" -vf "$VF" \
    -c:v libx264 -preset slow -crf 18 -pix_fmt yuv420p -movflags +faststart -r 30 "$OUT"
fi
echo "$OUT"; awk '$3 != 1' "$TMP/spans" | awk '{printf "  sped up x%s from %ss to %ss\n",$3,$1,$2}'

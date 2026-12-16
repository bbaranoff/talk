#!/bin/bash
# tools/videos-zoom.sh - zoom 1.5x on every video of hosted/videos/v/ (center crop to 1/1.5 of the frame, scaled
# back to the original size: the content fills more of the player, the resolution does not change). Keeps the sound.
# Idempotent by a marker next to each file (<id>.zoom1.5): a file already zoomed is left alone, so it can be re-run
# after new videos are fetched. Re-does the thumbnail from the zoomed video. Run from quarto/, then tools/videos.py.
set -euo pipefail
cd "$(dirname "$0")/../hosted/videos/v"
Z=1.5
for f in ./*.mp4; do          # ./ : two ids begin with « - », which ffmpeg would take for an option
  id="${f#./}"; id="${id%.mp4}"; m="./$id.zoom$Z"
  case "$id" in *.zoomtmp) continue ;; esac
  [ -e "$m" ] && continue
  read w h < <(ffprobe -v error -select_streams v:0 -show_entries stream=width,height -of csv=p=0 "$f" | tr ',' ' ')
  [ -n "${w:-}" ] && [ -n "${h:-}" ] || { echo "skip (no video stream): $f"; continue; }
  tmp="./$id.zoomtmp.mp4"
  # crop the centre (iw/Z x ih/Z, even sizes), then scale back to the original w x h
  if ffmpeg -v error -y -i "$f" \
       -vf "crop=trunc(iw/$Z/2)*2:trunc(ih/$Z/2)*2,scale=$w:$h:flags=lanczos,setsar=1" \
       -c:v libx264 -crf 22 -preset veryfast -pix_fmt yuv420p \
       -c:a copy -movflags +faststart "$tmp" </dev/null; then
    mv "$tmp" "$f"; : > "$m"
    ffmpeg -v error -y -ss 3 -i "$f" -frames:v 1 -q:v 3 "./$id.jpg" </dev/null || true
    echo "zoomed: $f (${w}x${h})"
  else
    rm -f "$tmp"; echo "FAILED: $f"
  fi
done
echo "done"

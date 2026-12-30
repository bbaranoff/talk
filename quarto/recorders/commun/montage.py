#!/usr/bin/env python3
"""montage.py DIR: DIR/videos/raw.mkv + DIR/logs/raw.t0 + DIR/logs/phases -> DIR/videos/NAME.mp4
(NAME = the folder's name). phases: one line per stretch, "wall_time speed", and "wall_time end".
Each stretch is cut and encoded on its own, then joined by the concat demuxer: a single filter graph
with one trim per stretch buffered the whole decoded screencast (13.6 GB, OOM-killed). The sound is
kept only in the stretches played at speed 1; the others get silence."""
import os, subprocess, sys, tempfile
h = sys.argv[1]
t0 = float(open(h + "/logs/raw.t0").read())
L = [l.split() for l in open(h + "/logs/phases") if l.strip()]
end = next((float(a) - t0 for a, b in L if b == "end"), None)        # the scene's end: what follows is teardown
ph = [(float(a) - t0, float(b)) for a, b in L if b != "end"]
dur = float(subprocess.check_output(["ffprobe", "-v", "error", "-show_entries", "format=duration", "-of", "csv=p=0", h + "/videos/raw.mkv"]))
dur = min(dur, end) if end else dur
seg = [(max(0.0, s), (ph[i + 1][0] if i + 1 < len(ph) else dur), v) for i, (s, v) in enumerate(ph)]
seg = [(a, b, v) for a, b, v in seg if b - a > 0.05]
# One ffmpeg per stretch, then the concat demuxer without re-encoding: a single filter graph with
# one trim per stretch on the same input buffered the whole decoded screencast (13.6 GB, OOM-killed).
raw = h + "/videos/raw.mkv"
enc = ["-c:v", "libx264", "-crf", "21", "-preset", "medium", "-pix_fmt", "yuv420p", "-r", "25",
       "-c:a", "aac", "-b:a", "96k", "-ar", "48000", "-ac", "1"]
n = len(seg)
with tempfile.TemporaryDirectory(dir="/var/tmp") as tmp:
    parts = []
    for i, (a, b, v) in enumerate(seg):
        p = f"{tmp}/{i:02d}.mp4"
        cmd = ["ffmpeg", "-v", "error", "-y", "-ss", f"{a:.3f}", "-to", f"{b:.3f}", "-i", raw]
        if v == 1:
            cmd += ["-map", "0:v", "-map", "0:a", "-af", "asetpts=PTS-STARTPTS"]
        else:
            cmd += ["-f", "lavfi", "-i", f"anullsrc=r=48000:cl=mono", "-map", "0:v", "-map", "1:a",
                    "-vf", f"setpts=(PTS-STARTPTS)/{v}", "-t", f"{(b - a) / v:.3f}"]
        subprocess.check_call(cmd + enc + [p])
        parts.append(p)
    with open(tmp + "/list.txt", "w") as l:
        l.writelines(f"file '{p}'\n" for p in parts)
    subprocess.check_call(["ffmpeg", "-v", "error", "-y", "-f", "concat", "-safe", "0", "-i", tmp + "/list.txt",
                           "-c", "copy", "-movflags", "+faststart", f"{h}/videos/{os.path.basename(os.path.normpath(h))}.mp4"])
out = float(subprocess.check_output(["ffprobe", "-v", "error", "-show_entries", "format=duration", "-of", "csv=p=0", f"{h}/videos/{os.path.basename(os.path.normpath(h))}.mp4"]))
print("raw %.1f s -> video %.1f s (%d stretches)" % (dur, out, n))

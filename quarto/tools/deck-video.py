#!/usr/bin/env python3
"""deck-video.py OUT.mp4 [SECONDS_PER_STEP]: video of the whole deck, in its navigation order (Reveal.next():
each chapter, down its vertical slides, then the next chapter; every fragment is one step).
Each step is a screenshot shown SECONDS (default 5); a slide with a demo video shows its title 1.5 s, then fades
to that video, full frame, in full with its sound (as includes/demofade.html does in the browser). Needs playwright
(python) with chromium, and ffmpeg. Run from quarto/ after quarto render (it serves talk.html itself)."""
import functools, http.server, json, os, subprocess, sys, tempfile, threading
from playwright.sync_api import sync_playwright

OUT = os.path.abspath(sys.argv[1]); SEC = float(sys.argv[2]) if len(sys.argv) > 2 else 5.0
HERE = os.getcwd(); TMP = tempfile.mkdtemp(prefix="deckvid-")
srv = http.server.ThreadingHTTPServer(("127.0.0.1", 0), functools.partial(http.server.SimpleHTTPRequestHandler, directory=HERE))
srv.RequestHandlerClass.log_message = lambda *a: None
srv.handle_error = lambda *a: None   # the browser closes connections while videos load: not an error
threading.Thread(target=srv.serve_forever, daemon=True).start()
url = "http://127.0.0.1:%d/talk.html" % srv.server_address[1]

steps = []
with sync_playwright() as pw:
    b = pw.chromium.launch(args=["--autoplay-policy=user-gesture-required"])
    pg = b.new_page(viewport={"width": 1920, "height": 1080})
    pg.goto(url); pg.wait_for_function("window.Reveal && Reveal.isReady()")
    pg.evaluate("Reveal.configure({transition:'none', backgroundTransition:'none', controls:false, autoSlide:0}); Reveal.slide(0,0,-1); window.DEMO_FADE_OFF = true")
    pg.evaluate("document.fonts.ready")
    i = 0
    while True:
        pg.wait_for_timeout(400)
        st = pg.evaluate("""() => {
          document.querySelectorAll('video').forEach(v => { v.pause(); v.currentTime = 0; v.autoplay = false; v.controls = false; });
          document.querySelectorAll('section.demo').forEach(d => d.classList.remove('demo-on'));
          const s = Reveal.getCurrentSlide(), v = s.querySelector('video.demo-video');
          let r = null;
          if (v) { const b = v.getBoundingClientRect(), vw = v.videoWidth || 16, vh = v.videoHeight || 9;
                   const k = Math.min(b.width / vw, b.height / vh), w = vw * k, h = vh * k;
                   r = {src: v.getAttribute('src'), x: b.left + (b.width - w) / 2, y: b.top + (b.height - h) / 2, w: w, h: h}; }
          return {idx: Reveal.getIndices(), title: (s.querySelector('h1,h2,h3') || {}).textContent || '', video: r};
        }""")
        png = os.path.join(TMP, "s%03d.png" % i); pg.screenshot(path=png)
        st["png"] = png; steps.append(st)
        print("%3d %s %s%s" % (i, json.dumps(st["idx"]), st["title"][:60], "  [video %s]" % st["video"]["src"] if st["video"] else ""), file=sys.stderr)
        before = json.dumps(st["idx"])
        pg.evaluate("Reveal.next()")
        if json.dumps(pg.evaluate("Reveal.getIndices()")) == before or i > 400:
            break
        i += 1
    b.close()
srv.shutdown()

def run(*c):
    subprocess.run(c, check=True)
segs = []
vf_common = "fps=30,format=yuv420p"
for i, st in enumerate(steps):
    seg = os.path.join(TMP, "g%03d.mp4" % i)
    v = st["video"]
    if v and os.path.exists(os.path.join(HERE, v["src"])):
        src = os.path.join(HERE, v["src"])
        has_a = subprocess.run(["ffprobe", "-v", "error", "-select_streams", "a", "-show_entries", "stream=index", "-of", "csv=p=0", src],
                               capture_output=True, text=True).stdout.strip() != ""
        # as includes/demofade.html: the title alone TITLE s, then a FADE s fade to the video, full frame (1920x1080), from its start
        TITLE, FADE = 1.5, 0.8
        vd = float(subprocess.run(["ffprobe", "-v", "error", "-show_entries", "format=duration", "-of", "csv=p=0", src],
                                  capture_output=True, text=True).stdout.strip())
        fc = ("[0:v]fps=30,format=yuv420p,setsar=1[t];[1:v]scale=1920:1080:force_original_aspect_ratio=decrease,"
              "pad=1920:1080:(ow-iw)/2:(oh-ih)/2:color=0x272822,fps=30,format=yuv420p,setsar=1[d];"
              "[t][d]xfade=transition=fade:duration=%g:offset=%g,format=yuv420p[v]" % (FADE, TITLE))   # 4:2:0 like the still segments (VLC cannot follow a 4:4:4 switch)
        cmd = ["ffmpeg", "-hide_banner", "-loglevel", "error", "-y", "-loop", "1", "-t", str(TITLE + FADE), "-i", st["png"], "-i", src]
        if has_a:
            fc += ";[1:a]aresample=48000,aformat=channel_layouts=stereo,adelay=%d:all=1[a]" % int(TITLE * 1000)
        else:
            cmd += ["-f", "lavfi", "-t", str(TITLE + vd), "-i", "anullsrc=r=48000:cl=stereo"]
        cmd += ["-filter_complex", fc, "-map", "[v]", "-map", "[a]" if has_a else "2:a", "-t", str(TITLE + vd),
                "-c:v", "libx264", "-preset", "veryfast", "-crf", "20", "-c:a", "aac", "-b:a", "128k", "-ar", "48000", seg]
        run(*cmd)
    else:
        run("ffmpeg", "-hide_banner", "-loglevel", "error", "-y", "-loop", "1", "-t", str(SEC), "-i", st["png"],
            "-f", "lavfi", "-t", str(SEC), "-i", "anullsrc=r=48000:cl=stereo", "-vf", vf_common,
            "-c:v", "libx264", "-preset", "veryfast", "-crf", "20", "-tune", "stillimage", "-c:a", "aac", "-b:a", "128k", "-shortest", seg)
    segs.append(seg)
lst = os.path.join(TMP, "list.txt")
open(lst, "w").write("".join("file '%s'\n" % s for s in segs))
# re-encoded, not -c copy: the demo segments (title + fade + video) and the still ones get one continuous time line
# (with -c copy some players play the sound and freeze the picture on the faded segments)
run("ffmpeg", "-hide_banner", "-loglevel", "error", "-y", "-f", "concat", "-safe", "0", "-i", lst,
    "-vf", "fps=30,format=yuv420p,setsar=1", "-c:v", "libx264", "-preset", "veryfast", "-crf", "20", "-g", "60",
    "-c:a", "aac", "-b:a", "128k", "-ar", "48000", "-movflags", "+faststart", OUT)
d = subprocess.run(["ffprobe", "-v", "error", "-show_entries", "format=duration", "-of", "csv=p=0", OUT], capture_output=True, text=True).stdout.strip()
print("OK: %s, %d steps, %s s (%s)" % (OUT, len(steps), d, TMP), file=sys.stderr)

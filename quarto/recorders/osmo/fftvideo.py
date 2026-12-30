#!/usr/bin/env python3
# fftvideo.py: the spectrum / waterfall panel of a demo, frame by frame in sync with its terminal video.
#   fftvideo.py IQDIR CAST EVMAP T_REC0 DURATION WIDTH HEIGHT OUT.mp4
# IQDIR: iqcap.py output (iq_ul.*, iq_dl.*: per TDMA frame, wall time + 512-bin spectrum + 200-bin envelope).
# CAST: the original cast (its "### " headings name the phase); EVMAP: t_origin t_output of every event
# (cast_speedup.py --evmap), so the panel follows the same speed-ups as the terminal.
import os, json, os, re, subprocess, sys
import numpy as np
import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt

iqdir, cast, evmap, t0, dur, W, H, out = sys.argv[1:9]
t0, dur, W, H = float(t0), float(dur), int(W), int(H)
FPS = 25
FS = 1625000 / 6 * 4            # 4 samples per symbol: 1.0833 MHz
N = 512
f_khz = (np.arange(N) - N // 2) * FS / N / 1000
ZOOM = 300                      # kHz shown on each side
sel = np.abs(f_khz) <= ZOOM

def load(d):
    t = np.fromfile(f"{iqdir}/iq_{d}.t")
    r = np.fromfile(f"{iqdir}/iq_{d}.f16", dtype=np.float16).reshape(-1, N + 200)[:len(t)].astype(np.float32)
    return t[:len(r)], r[:, :N][:, sel], r[:, N:]
ul_t, ul_s, ul_e = load("ul")
dl_t, dl_s, dl_e = load("dl")

ev = np.loadtxt(evmap)
o_out, o_org = ev[:, 1], ev[:, 0]
def orig(T):
    if T <= o_out[-1]:
        return float(np.interp(T, o_out, o_org))
    return float(o_org[-1] + (T - o_out[-1]))

# FFT_PHASES=callouts.tsv (optional): its H rules translate the headings shown as the phase
trad = []
if os.environ.get("FFT_PHASES") and os.path.exists(os.environ["FFT_PHASES"]):
    for l in open(os.environ["FFT_PHASES"], encoding="utf-8"):
        c = l.rstrip("\n").split("\t")
        if len(c) == 3 and c[0] == "H":
            trad.append((re.compile(c[1].replace("### ", "", 1)), c[2]))
def traduit(x):
    for rx, txt in trad:
        if rx.search(x):
            return txt
    return x
heads = []
for l in open(cast, encoding="utf-8").read().splitlines()[1:]:
    t, k, d = json.loads(l)
    for m in re.finditer(r"### ([^\x1b\r\n]+)", re.sub(r"\x1b\[[0-9;?]*[a-zA-Z]", "", d)):
        heads.append((t, traduit(m.group(1).strip().rstrip(","))))
def phase(tw):
    h = [x for t, x in heads if t <= tw]
    return h[-1] if h else ""

def lvl(s):
    v = s[s > -100]
    return (np.percentile(v, 99.7), np.percentile(v, 99.7) - 55) if v.size else (0, -55)
vmax, vmin = lvl(np.concatenate([ul_s.ravel(), dl_s.ravel()]))

WF_S, WF_ROWS = 8.0, 200        # waterfall: the last 8 s of real time, 200 rows
def window(t, s, a, b):
    i, j = np.searchsorted(t, a), np.searchsorted(t, b)
    return s[i:j]
def spec_at(t, s, w):
    x = window(t, s, w - 0.12, w)
    return 10 * np.log10(np.mean(10 ** (x / 10), axis=0)) if len(x) else np.full(sel.sum(), -120.0)
def wf_at(t, s, w):
    img = np.full((WF_ROWS, sel.sum()), -120.0)
    edges = np.linspace(w - WF_S, w, WF_ROWS + 1)
    i = np.searchsorted(t, edges)
    for r in range(WF_ROWS):
        if i[r + 1] > i[r]:
            img[WF_ROWS - 1 - r] = s[i[r]:i[r + 1]].max(axis=0)
    return img
def ts_at(t, e, w):
    x = window(t, e, w - 0.25, w)
    if not len(x):
        return np.full(8, -120.0)
    return x.reshape(len(x), 8, 25).max(axis=(0, 2))

BG, FG, GR, OR = "#0b1a0f", "#e8ffe8", "#39ff88", "#ffb347"
plt.rcParams.update({"font.family": "DejaVu Sans", "font.size": 15, "text.color": FG, "axes.labelcolor": FG,
                     "xtick.color": FG, "ytick.color": FG, "axes.edgecolor": "#2d5a3a", "axes.facecolor": BG})
fig = plt.figure(figsize=(W / 100, H / 100), dpi=100, facecolor=BG)
gs = fig.add_gridspec(5, 1, height_ratios=[0.5, 2.2, 2.6, 2.6, 1.3], left=0.11, right=0.97, top=0.97, bottom=0.05, hspace=0.42)
ax_t = fig.add_subplot(gs[0]); ax_t.axis("off")
title = ax_t.text(0, 0.9, os.environ.get("FFT_TITLE", "Live I/Q of the bridge: uplink = TI ROM bursts, downlink = BTS"), fontsize=19, weight="bold", va="top")
ph = ax_t.text(0, 0.1, "", fontsize=17, color=GR, va="top")
ax_s = fig.add_subplot(gs[1])
l_ul, = ax_s.plot(f_khz[sel], np.full(sel.sum(), -120.0), color=GR, lw=1.6, label=os.environ.get("FFT_UL", "uplink (phone, TI ROM)"))
l_dl, = ax_s.plot(f_khz[sel], np.full(sel.sum(), -120.0), color=OR, lw=1.0, alpha=0.75, label="downlink (BTS)")
ax_s.set_xlim(-ZOOM, ZOOM); ax_s.set_ylim(vmin, vmax + 5); ax_s.set_ylabel("dB"); ax_s.set_title("Spectrum (FFT 512, 120 ms)", loc="left", fontsize=15)
ax_s.legend(loc="upper right", fontsize=12, facecolor=BG, edgecolor="#2d5a3a", labelcolor=FG); ax_s.grid(color="#1d3a26", lw=0.6)
ims = []
CMAP = os.environ.get("FFT_CMAP", "turbo")   # blue -> green -> yellow -> orange -> red, weak to strong
for k, (lab, cmap) in enumerate((("Waterfall, uplink (phone): last 8 s", CMAP), ("Waterfall, downlink (BTS): last 8 s", CMAP))):
    a = fig.add_subplot(gs[2 + k])
    im = a.imshow(np.full((WF_ROWS, sel.sum()), -120.0), aspect="auto", cmap=cmap, vmin=vmin, vmax=vmax,
                  extent=[-ZOOM, ZOOM, -WF_S, 0], interpolation="nearest")
    a.set_ylabel("s"); a.set_title(lab, loc="left", fontsize=15); ims.append(im)
    if k == 1: a.set_xlabel("kHz from the carrier")
ax_b = fig.add_subplot(gs[4])
xs = np.arange(8)
b_ul = ax_b.bar(xs - 0.2, np.zeros(8), 0.4, color=GR, label="uplink"); b_dl = ax_b.bar(xs + 0.2, np.zeros(8), 0.4, color=OR, label="downlink")
ax_b.set_xticks(xs, [f"TS{i}" for i in xs]); ax_b.set_ylim(0, 60); ax_b.set_yticks([])
ax_b.set_title("Burst power per timeslot (250 ms)", loc="left", fontsize=15)
foot = fig.text(0.11, 0.008, os.environ.get("FFT_FOOT", "GMSK modulation of the burst bits: by the bridge (pont/record.py), not by the ROM"), fontsize=11, color="#9fc9a8")

ff = subprocess.Popen(["ffmpeg", "-hide_banner", "-loglevel", "error", "-y", "-f", "rawvideo", "-pix_fmt", "rgba",
                       "-s", f"{W}x{H}", "-r", str(FPS), "-i", "-", "-c:v", "libx264", "-preset", "medium", "-crf", "20",
                       "-pix_fmt", "yuv420p", out], stdin=subprocess.PIPE)
nfr = int(dur * FPS)
for k in range(nfr):
    T = k / FPS; tc = orig(T); w = t0 + tc
    ph.set_text(phase(tc))
    l_ul.set_ydata(spec_at(ul_t, ul_s, w)); l_dl.set_ydata(spec_at(dl_t, dl_s, w))
    ims[0].set_data(wf_at(ul_t, ul_s, w)); ims[1].set_data(wf_at(dl_t, dl_s, w))
    for bars, (t, e) in ((b_ul, (ul_t, ul_e)), (b_dl, (dl_t, dl_e))):
        v = np.clip(ts_at(t, e, w) + 50, 0, 60)
        for b, h in zip(bars, v): b.set_height(h)
    fig.canvas.draw()
    ff.stdin.write(fig.canvas.buffer_rgba())
    if k % 250 == 0:
        print(f"fftvideo: {k}/{nfr}", flush=True)
ff.stdin.close(); ff.wait()
print(out)

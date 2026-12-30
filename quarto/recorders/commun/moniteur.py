#!/usr/bin/env python3
"""moniteur.py DSPCON_LOG: the live panel of the dsp-onoff demo, beside harvard.sh's commands.
Four times a second, on a terminal:
  - the DSP: PAUSED (red) while /dev/shm/calypso_dsp_pause says « ETAT pause » (written by c54x_exe's
    pont.c on SIGUSR1, « reprise » on SIGUSR2), RUNNING (green) otherwise;
  - its frame number, the last « fn= » of dspcon.log (frozen while the DSP is paused);
  - the voice: the level of the call's sound (PulseAudio gsm_audio.monitor, what the phone plays),
    as a bar, with the seconds of silence when it stops.
Needs parec (pulseaudio-utils) and PULSE_SERVER."""
import os, re, subprocess, sys, time, array, math

LOG = sys.argv[1]
PAUSE = "/dev/shm/calypso_dsp_pause"
R, G, Y, D, B, Z = "\033[1;31m", "\033[1;32m", "\033[1;33m", "\033[2m", "\033[1m", "\033[0m"
W = 30                                   # width of the level bar
T0 = __import__("time").time()          # a pause file older than this panel is a previous run's

def etat():
    try:
        if os.path.getmtime(PAUSE) < T0:
            return "running"
        for l in open(PAUSE):
            if l.startswith("ETAT "):
                return l.split()[1]
    except OSError:
        pass
    return "running"

def dernier_fn():
    try:
        with open(LOG, "rb") as f:
            f.seek(0, 2); n = f.tell(); f.seek(max(0, n - 8192))
            m = re.findall(rb"fn=(\d+)", f.read())
            return int(m[-1]) if m else None
    except OSError:
        return None

rec = subprocess.Popen(["parec", "-d", "gsm_audio.monitor", "--raw", "--format=s16le", "--rate=8000",
                        "--channels=1", "--latency-msec=50"], stdout=subprocess.PIPE, stderr=subprocess.DEVNULL)
os.set_blocking(rec.stdout.fileno(), False)
buf = b""; silence_depuis = None
sys.stdout.write("\033[?25l\033[2J")
while True:
    try:
        d = rec.stdout.read()
        if d: buf = (buf + d)[-4000:]                    # the last 0.25 s at 8 kHz, 16 bit
    except (BlockingIOError, TypeError):
        pass
    s = array.array("h", buf[: len(buf) // 2 * 2])
    rms = math.sqrt(sum(x * x for x in s) / len(s)) if len(s) else 0.0
    now = time.time()
    voix = rms >= 300
    if voix: silence_depuis = None
    elif silence_depuis is None: silence_depuis = now
    e = etat(); fn = dernier_fn()
    plein = min(W, int(W * min(1.0, math.log10(1 + rms) / 4.0)))
    out = ["\033[H", "\n", f"  {B}THE DSP{Z}  {D}c54x_exe, TI's mask ROM{Z}\n\n"]
    if e == "pause":
        out.append(f"     {R}██ PAUSED ██{Z}  {D}SIGUSR1, frame boundary{Z}\n\n")
    else:
        out.append(f"     {G}▶  RUNNING  {Z}   {D}{'resumed (SIGUSR2)' if e == 'reprise' else ''}{Z}\n\n")
    out.append(f"     frame  {B}{fn if fn is not None else '-':>7}{Z}   {D}{'frozen' if e == 'pause' else ''}{Z}\n\n\n")
    out.append(f"  {B}THE VOICE{Z}  {D}call to 600, TI ROM's vocoder{Z}\n\n")
    col = G if voix else D
    out.append(f"     {col}{'█' * plein}{Z}{D}{'·' * (W - plein)}{Z}\n\n")
    if voix:
        out.append(f"     {G}voice{Z}                      \n")
    else:
        out.append(f"     {Y}silence{Z} {D}{now - silence_depuis:4.1f} s{Z}          \n")
    sys.stdout.write("".join(out).replace("\n", "\033[K\n")); sys.stdout.flush()   # \033[K: nothing left of the previous text
    time.sleep(0.25)

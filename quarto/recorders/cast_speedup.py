#!/usr/bin/env python3
"""Speeds up the waiting moments of an asciinema v2 cast.

- Each command (found by the prompt printed by install_steps.sh) that lasts
  more than --target seconds is compressed linearly to last --target s.
- The remaining silences are capped at --idle seconds.
- Writes the modified cast and, on stdout, the sped-up spans
  (start end factor) in output time, for the video banner.
- --keep A:B (original time, repeatable): range played in real time, with no speed-up
  and no silence cap (e.g. a call whose sound is mixed in).
- --at T (repeatable): writes the mapping "T_origin T_output" into --mapout.
- --mark T (original time, repeatable): phase start added to those of the prompts (casts without
  a visible prompt, e.g. a tmux session).
Usage: cast_speedup.py IN.cast OUT.cast [--target 6] [--idle 1.5] [--keep A:B]... [--at T]... [--mapout F]
"""
import argparse, json, re

ap = argparse.ArgumentParser()
ap.add_argument("inp"); ap.add_argument("out")
ap.add_argument("--target", type=float, default=6.0)
ap.add_argument("--idle", type=float, default=1.5)
ap.add_argument("--keep", action="append", default=[])
ap.add_argument("--at", action="append", type=float, default=[])
ap.add_argument("--mapout")
ap.add_argument("--evmap", help="every event: t_origin t_output (for overlays synced to the video)")
ap.add_argument("--mark", action="append", type=float, default=[])
ap.add_argument("--cmd-hold", type=float, default=0.5,
                help="each typed command stays at least this long on screen before the next output (0 = off)")
a = ap.parse_args()
# A command line: a shell prompt followed by its command ("...#\x1b[0m cmd"), or the scenarios' "$ cmd" (yellow).
# First time each command text is seen only (tmux repaints the panes); never inside a --keep range (sound).
CMD = re.compile(r"#\x1b\[0m ([^\x1b\r\n]{2,})|\x1b\[(?:1;)?33m(?:\x1b\[1m)?(?:\r\n|\r)?\$ ([^\x1b\r\n]{2,})")
keeps = [tuple(map(float, k.split(":"))) for k in a.keep]
def kept(t):
    return any(k0 <= t <= k1 for k0, k1 in keeps)

lines = open(a.inp, encoding="utf-8").read().splitlines()
header, ev = lines[0], [json.loads(l) for l in lines[1:]]
end = ev[-1][0]

# Command starts: a prompt "...#\x1b[0m " in the output.
starts = sorted({0.0} | {t for t, k, d in ev if k == "o" and re.search(r"#\x1b\[0m ", d)} | set(a.mark))
bounds = starts + [end]
factors = []  # (start, end, factor) in original time
for s, e in zip(bounds, bounds[1:]):
    dur = e - s
    factors.append((s, e, dur / a.target if dur > a.target else 1.0))

def factor_at(t):
    if kept(t):
        return 1.0
    for s, e, f in factors:
        if s <= t < e:
            return f
    return 1.0

out, spans, maps = [], [], []
t_out, prev, cur = 0.0, 0.0, None
hold_until, vus, holds = 0.0, set(), 0
pending = sorted(a.at)
def advance(t_from, t_to):
    """output duration between two consecutive original times: the part of the interval
    that overlaps a --keep range stays in real time, the rest is sped up then capped"""
    gap = t_to - t_from
    real = sum(max(0.0, min(t_to, k1) - max(t_from, k0)) for k0, k1 in keeps)
    rest = max(0.0, gap - real)
    return real + min(rest / factor_at(t_from), a.idle)
for t, k, d in ev:
    while pending and pending[0] <= t:
        T0 = pending.pop(0); maps.append((T0, t_out + advance(prev, T0)))
    t_out += advance(prev, t)
    if t_out < hold_until and not kept(t):
        t_out = hold_until                  # the previous command is still being read
    prev = t
    f = factor_at(t)
    # Sped-up spans expressed in output time.
    if f > 1.0:
        if cur and cur[2] == f:
            cur[1] = t_out
        else:
            cur = [t_out, t_out, f]; spans.append(cur)
    else:
        cur = None
    out.append([round(t_out, 6), k, d])
    if a.cmd_hold > 0 and k == "o" and not kept(t):
        for m in CMD.finditer(d):
            c = (m.group(1) or m.group(2)).strip()
            if c and c not in vus:
                vus.add(c); hold_until = t_out + a.cmd_hold; holds += 1

with open(a.out, "w", encoding="utf-8") as fh:
    fh.write(header + "\n")
    for e in out:
        fh.write(json.dumps(e, ensure_ascii=False) + "\n")

for T0 in pending:
    maps.append((T0, t_out + advance(prev, T0)))
if a.evmap:
    with open(a.evmap, "w") as fh:
        for (t, k, d), e in zip(ev, out):
            fh.write(f"{t:.4f} {e[0]:.4f}\n")
if a.mapout:
    with open(a.mapout, "w") as fh:
        for T0, To in maps:
            fh.write(f"{T0:.3f} {To:.3f}\n")

import sys
print("commands held %.1f s on screen: %d" % (a.cmd_hold, holds), file=sys.stderr)
for s, e, f in spans:
    if e - s > 0.5:
        print(f"{s:.2f} {e:.2f} {f:.0f}")

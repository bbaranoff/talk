#!/usr/bin/env python3
"""callouts.py CAST EVMAP RULES WxH TMPDIR FONT: ffmpeg drawtext filters (on stdout) that show, large and at
the right moment of the video, the key lines of a cast (K, box at the bottom, 4 s) and translated headings
(H, banner at the top until the next one, 8 s max). EVMAP: "t_origin t_output" per cast event
(cast_speedup.py --evmap). RULES: "TYPE<TAB>regex<TAB>text", {0} = matched text, {1} = first group;
first occurrence only. The text goes through a file (textfile=): no escaping."""
import json, re, sys
cast, evmap, rules, wh, tmp, font = sys.argv[1:7]
w, h = (int(v) for v in wh.split("x"))
ev = [json.loads(l) for l in open(cast, encoding="utf-8").read().splitlines()[1:]]
tout = [float(l.split()[1]) for l in open(evmap)]
R = []
for l in open(rules, encoding="utf-8"):
    if l.strip() and not l.startswith("#"):
        k, rx, txt = l.rstrip("\n").split("\t")
        R.append([k, re.compile(rx), txt, None])
strip = re.compile(r"\x1b\[[0-9;?]*[A-Za-z]|\x1b\([AB0]")
for (t, kind, d), to in zip(ev, tout):
    if kind != "o":
        continue
    x = strip.sub("", d)
    for r in R:
        if r[3] is None:
            m = r[1].search(x)
            if m:
                r[3] = (to, r[2].format(m.group(0), *(m.groups() or ("",))))
for r in R:
    if r[3] is None:
        print("  callout NOT FOUND: %s" % r[1].pattern, file=sys.stderr)
hits = sorted((r[3][0], r[0], r[3][1]) for r in R if r[3])
out = []
rows = []                                   # K boxes on screen: (end, row); a new one stacks above
for i, (to, k, txt) in enumerate(hits):
    f = "%s/callout%d.txt" % (tmp, i)
    open(f, "w", encoding="utf-8").write(txt)
    size = int(min(h / (20 if k == "K" else 26), w * 0.92 / (0.62 * max(1, len(txt)))))
    if k == "H":
        nxt = [t2 for t2, k2, _ in hits[i + 1:] if k2 == "H"]
        end = min(to + 8.0, nxt[0] - 0.05) if nxt else to + 8.0
        pos = "x=(w-tw)/2:y=24:fontcolor=white:box=1:boxcolor=0x1F4E79@0.92:boxborderw=14"
    else:
        end = to + 4.0                          # each key line: 4 s, never cut by the next one
        rows = [(e, r) for e, r in rows if e > to]
        row = min(set(range(len(rows) + 1)) - {r for _, r in rows})
        rows.append((end, row))
        y = "h-th-50-%d" % int(row * h / 20 * 1.9)
        pos = "x=(w-tw)/2:y=%s:fontcolor=0xFFE066:box=1:boxcolor=0x000000@0.88:boxborderw=18" % y
    out.append("drawtext=fontfile=%s:textfile=%s:fontsize=%d:%s:enable='between(t,%.2f,%.2f)'" % (font, f, size, pos, to, end))
    print("  callout %s %.1f-%.1f s: %s" % (k, to, end, txt), file=sys.stderr)
print(",".join(out))

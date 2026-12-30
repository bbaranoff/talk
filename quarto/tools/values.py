#!/usr/bin/env python3
"""values.py: the numbers of talk.qmd, read again from the logs of the takes (demos/*/logs), never typed by hand:
results, log lines, cycles, the commit and the date of each source line, and the same numbers in the speaker notes
and in texte-fr.md. Run from quarto/, before tools/script.py: python3 -I tools/values.py
What a number cannot fix (a sentence the new take makes false) stops it: nothing is written, the sentence is named."""
import datetime, json, os, re, sys

s = avant = open("talk.qmd", encoding="utf-8").read()
fr = fr_avant = open("texte-fr.md", encoding="utf-8").read()
ecrits, faux = {}, []                                     # files to write, sentences to look at

def lire(p):
    p = "demos/" + p
    return open(p, encoding="utf-8", errors="replace").read() if os.path.isfile(p) and os.path.getsize(p) else None
def sub(motif, par, n=1):                                 # MOTIF must be there exactly N times: the deck may have changed
    global s
    s, k = re.subn(motif, par, s)
    if k != n: sys.exit("values.py: talk.qmd has changed, found %d times instead of %d: %s" % (k, n, motif))
def vrai(ok, phrase):
    if not ok: faux.append(phrase)
def clip(l):                                              # as tools/excerpts.sh
    if len(l) <= 118: return l
    l = l[:117]; m = re.search(r" [^ ]*$", l)
    return (l[:m.start()] if m and m.start() >= 40 else l) + " …"
def cast(p):                                              # date, seconds, text of a cast
    t = lire(p)
    if not t: return None
    L = [json.loads(l) for l in t.splitlines() if l.strip()]
    jour = datetime.datetime.fromtimestamp(L[0]["timestamp"], datetime.timezone.utc).strftime("%Y-%m-%d")
    return jour, L[-1][0], re.sub(r"\x1b\[[0-9;]*m", "", "".join(e[2] for e in L[1:]))
def mots(n):
    u = "zero one two three four five six seven eight nine ten eleven twelve thirteen fourteen fifteen sixteen seventeen eighteen nineteen".split()
    d = "twenty thirty forty fifty sixty seventy eighty ninety".split()
    return u[n] if n < 20 else d[n // 10 - 2] + ("-" + u[n % 10] if n % 10 else "") if n < 100 else str(n)
def sources(cle, jour, remplace):                         # the source lines that quote CLE: commits and date of a newer take
    global s
    L = s.split("\n")
    for i, l in enumerate(L):
        d = re.search(r"(\d{4}-\d\d-\d\d)</p>", l)
        if 'class="src"' not in l or cle not in l or not d or d.group(1) >= jour: continue
        for motif, par in remplace: l = re.sub(motif, par, l)
        L[i] = re.sub(r"\d{4}-\d\d-\d\d</p>", jour + "</p>", l)
    s = "\n".join(L)

# rom-libre: dsp_tester on the free ROM, and the price in cycles
T, C, R = lire("rom-libre/logs/tester.log"), lire("rom-libre/logs/cycles.txt"), cast("rom-libre/casts/rom-libre.cast")
if T and C and R:
    b = re.search(r"^bilan : (\d+) PASS, (\d+) FAIL, (\d+) NON-IMPL$", T, re.M)
    if not b: sys.exit("values.py: no « bilan » in demos/rom-libre/logs/tester.log")
    ok, ko, ni = map(int, b.groups()); tout = ok + ko + ni
    ligne = lambda n: next((l for l in T.splitlines() if re.match(r"\[[^]]*\] %s " % n, l)), None) or sys.exit("values.py: no test %s in tester.log" % n)
    choix = [ligne(n) for n in ("sb", "nb", "tx-sdcch-a5", "rx-tch-fr", "tx-tch-fr", "tx-tch-efr")]
    ecrits["logs/rom-libre.md"] = "```{.log}\n" + "\n".join([clip(l) for l in choix] + [b.group(0)]) + "\n```\n"
    rates = re.findall(r"^\[(?!PASS)[^]]*\] (\S+)", T, re.M)
    vrai(rates == ["tx-tch-efr"], "« Not yet: EFR speech uplink, the one FAIL » and its note: the tests that do not pass are now: %s" % (", ".join(rates) or "none"))
    vrai(all(l.startswith("[PASS") for l in choix[:5]), "« Same bench, other ROM »: a test quoted as PASS does not pass any more")
    just, blocs = re.search(r"\d+ decodes justes", choix[0]), re.search(r"\d+/\d+(?= blocs decodes justes)", choix[1])
    if not just or not blocs: sys.exit("values.py: the sb or nb line of tester.log has changed")
    sub(r'mark="\d+ PASS, \d+ FAIL\|[^"|]*\|[^"|]*\|tx-tch-efr"', 'mark="%d PASS, %d FAIL|%s|%s|tx-tch-efr"' % (ok, ko, just.group(0), blocs.group(0)))
    sub(r"(the same inputs as for TI's ROM\. )\d+ of \d+", r"\g<1>%d of %d" % (ok, tout))
    sub(r"(A free DSP ROM: )\d+ of \d+", r"\g<1>%d of %d" % (ok, tout))
    sub(r"(A free ROM passes )\d+ of \d+", r"\g<1>%d of %d" % (ok, tout))
    sub(r"(Look at the last line: )\d+ pass, \d+ fails?", r"\g<1>%d pass, %d fail%s" % (ok, ko, "s" if ko == 1 else ""))
    c = re.search(r"^bbaranoff/c54x_exe ([0-9a-f]{7,})", R[2], re.M)
    ref = re.search(r"\bfetch bbaranoff/c54x_exe c54x_exe (\S+)", R[2])
    if not c: sys.exit("values.py: no commit of c54x_exe in the rom-libre cast")
    tag = "" if not ref or re.fullmatch(r"[0-9a-f]{40}", ref.group(1)) else " (tag %s)" % ref.group(1)
    # the three source lines that quote this take: the slide of the bench, the price, the state of the art
    sub(r"(demos/rom-libre/logs/[^·\n]* · c54x_exe )[0-9a-f]{7,}(?: \(tag [^)]*\))?((?:, the free ROM built from source · [^·\n]*)? · )\d{4}-\d\d-\d\d",
        r"\g<1>%s%s\g<2>%s" % (c.group(1), tag, R[0]), 3)
    cyc = {m.group(1): int(m.group(2)) for m in re.finditer(r"^(sb|nb) +\d+ +(\d+)", C, re.M)}
    if len(cyc) != 2: sys.exit("values.py: sb and nb are not both in demos/rom-libre/logs/cycles.txt")
    sub(r"(Sync burst: )[\d,]+( cycles per frame at most, TI's ROM 27,650\. )\d+ %", r"\g<1>{:,}\g<2>{} %".format(cyc["sb"], round(cyc["sb"] / 4800)))
    sub(r"(Normal bursts: )[\d,]+( cycles, a third of the frame)", r"\g<1>{:,}\g<2>".format(cyc["nb"]))
    B = lire("rom-libre/logs/rx-bruit.csv")               # the blocks decoded under noise (TI's 98 and 57: c54x_exe tests/vecteurs)
    if B:
        L = [l.split(",") for l in B.split()]; i, j, k = (L[0].index(x) for x in ("sigma", "blocs", "rom_blocs_ok"))
        n = {l[i]: l for l in L[1:]}                     # sigma 12000: 4.95 dB, 15000: 3.01 dB
        if any(x not in n or n[x][j] != "100" for x in ("12000", "15000")): sys.exit("values.py: rx-bruit.csv has no 100 blocks at 4.9 and 3.0 dB")
        a, b = n["12000"][k], n["15000"][k]
        sub(r"(at 4\.9 dB, )\d+( blocks of 100 against TI's 98; at 3\.0 dB, )\d+( against 57)", r"\g<1>%s\g<2>%s\g<3>" % (a, b))
        sub(r"(At 4\.9 dB, )\d+( blocks of 100 against 98\. At 3 dB, )\d+( against 57)", r"\g<1>%s\g<2>%s\g<3>" % (a, b))
        vrai(int(a) < 98 and int(b) < 57, "« Under noise, hard decisions cost »: %s and %s blocks, TI's ROM 98 and 57" % (a, b))
    vrai(0.30 <= cyc["nb"] / 480000 <= 0.37, "« a third of the frame »: normal bursts take %d %% of it" % round(cyc["nb"] / 4800))
    vrai(3.5 <= cyc["sb"] / 27650 <= 4.5 and cyc["sb"] / 480000 <= 0.28, "« four times slower …, a quarter of the frame »: %.1f times, %d %%" % (cyc["sb"] / 27650, round(cyc["sb"] / 4800)))

# toa23: the date, the commit and the duration (its lines come from tools/excerpts.sh)
R, J = cast("toa23/casts/toa23.cast"), lire("toa23/logs/run.log") or ""
if R:
    c = re.search(r"^c54x_exe: ([0-9a-f]{7,})", J, re.M)
    r = [(r"(c54x_exe )[0-9a-f]{7,}( preuves/tools/toa23)", r"\g<1>%s\g<2>" % c.group(1))] if c else []
    for cle in ("preuves/tools/toa23/reproduce.sh",): sources(cle, R[0], r)
    s = re.sub(r"(tools/toa23/reproduce\.sh, run )(\d{4}-\d\d-\d\d)", lambda m: m.group(1) + max(R[0], m.group(2)), s)
    sub(r"(casts/toa23\.cast \(exit status, )[\d.]+ s", r"\g<1>%.1f s" % R[1])
    n = round(R[1])
    sub(r"(One command, a blank Ubuntu 24\.04, )\d+ seconds", r"\g<1>%d seconds" % n)
    sub(r"(One command, a blank Ubuntu, )[a-z0-9-]+ seconds", r"\g<1>%s seconds" % mots(n))

# dsp-onoff: the frame and the PC of the pause
L = lire("dsp-onoff/logs/dspcon.log")
if L:
    p, r = re.search(r"PAUSE \(SIGUSR1\) fn=(\d+) pc=([0-9a-f]+)", L), re.search(r"RESUME fn=(\d+) pc=([0-9a-f]+)", L)
    if not p or not r: sys.exit("values.py: no pause and resume in demos/dsp-onoff/logs/dspcon.log")
    vrai(p.groups() == r.groups(), "« resumes at the same frame and PC »: paused at %s %s, resumed at %s %s" % (p.groups() + r.groups()))
    f, pc = p.groups()
    sub(r'mark="fn=\d+\|pc=[0-9a-f]+"', 'mark="fn=%s|pc=%s"' % (f, pc))
    sub(r"(The DSP pauses at frame )\d+, PC [0-9a-f]+", r"\g<1>%s, PC %s" % (f, pc))
    sub(r"Look at pc: [0-9a-f]+ at pause, [0-9a-f]+ at resume", "Look at pc: %s at pause, %s at resume" % (pc, pc))
    fr, k = re.subn(r"pause à la trame \d+\. Reprise à la trame \d+\. Même adresse : [0-9A-F]+", "pause à la trame %s. Reprise à la trame %s. Même adresse : %s" % (f, f, pc.upper()), fr)
    if k != 1: sys.exit("values.py: texte-fr.md has changed: the sentence of the pause")

# free-call: the verdict of the whole phone on the free ROM
L = lire("free-call/logs/verdict.log")
if L and "logs/free-verdict.md" in s and re.search(r"^VERDICT: OK", L, re.M):
    garde = [l for l in L.splitlines() if re.match(r"registered: |call \d+: |VERDICT: ", l)]
    ecrits["logs/free-verdict.md"] = "```{.log}\n" + "\n".join(garde) + "\n```\n"
    n = int(re.search(r"(\d+) calls? out of", garde[-1]).group(1))
    d = re.search(r"^date_utc: (\d{4}-\d\d-\d\d)", L, re.M)
    v = dict(re.findall(r"^(\S+)\s+\S*git\d+\.([0-9a-f]+)", L, re.M))
    if not d or "c54x-exe" not in v or "qosmo" not in v: sys.exit("values.py: no date or no packages in demos/free-call/logs/verdict.log")
    sub(r"(demos/free-call/logs/verdict\.log · [^\n]*?c54x-exe )[0-9a-f]{7,}, qosmo [0-9a-f]{7,}( · (?:talk\.sh demo free-call · )?)\d{4}-\d\d-\d\d",
        r"\g<1>%s, qosmo %s\g<2>%s" % (v["c54x-exe"], v["qosmo"], d.group(1)), 2)
    sub(r"(only the ROM changes: location update, )\w+ calls?", r"\g<1>%s call%s" % (mots(n), "s" if n > 1 else ""))

# the bench takes: the packages (commit) and the date that each one wrote in its own log
for nom, log, cles in (("grgsm-iq", "run.log", ("demos/grgsm-iq/",)), ("arm", "run.log", ("demos/arm/",)), ("dsp-onoff", "run.log", ("demos/dsp-onoff/",)),
                       ("dsp-dump", "run.log", ("demos/dsp-dump/videos/",)), ("chaos", "run.log", ("demos/chaos/",)), ("fake-cell", "run.log", ("demos/fake-cell/",))):
    L = lire(nom + "/logs/" + log)
    d = L and re.search(r"^date_utc: (\d{4}-\d\d-\d\d)", L, re.M)
    if not d: continue
    v = dict(re.findall(r"^(\S+)\s+\S*git\d+\.([0-9a-f]+)", L, re.M)); r = []
    for paquet in ("qosmo", "c54x-exe", "gr-gsm"):
        if paquet in v: r.append((r"(\b%s )[0-9a-f]{7,}" % paquet, r"\g<1>" + v[paquet]))
    if nom == "dsp-dump" and "c54x-exe" in v: r.append((r"c54x_exe [0-9a-f]{7,}", "c54x-exe " + v["c54x-exe"]))
    m = re.search(r"^interface: ([0-9a-f]{7,})", L, re.M)
    if m: r.append((r"(\binterface )[0-9a-f]{7,}", r"\g<1>" + m.group(1)))
    m = re.search(r"^harvard\.sh: \S+ \(([0-9a-f]{7,})\)", L, re.M)
    if m: r.append((r"(harvard\.sh )[0-9a-f]{7,}(, c54x_exe [0-9a-f]{7,})?", r"\g<1>" + m.group(1)))
    if m: r.append((r"harvard\.sh demo arm hello", "harvard.sh gdb demo hello"))   # what the scene types now
    for cle in cles: sources(cle, d.group(1), r)

if faux:
    sys.exit("values.py: nothing written, the new takes make these sentences of talk.qmd false:\n  - " + "\n  - ".join(faux))
def ecrire(p, t):
    with open(p, "w", encoding="utf-8") as f: f.write(t)
for p, t in ecrits.items(): ecrire(p, t)
if s != avant: ecrire("talk.qmd", s)
if fr != fr_avant: ecrire("texte-fr.md", fr)
A, B = avant.splitlines(), s.splitlines()
n = [(i + 1, b) for i, (a, b) in enumerate(zip(A, B)) if a != b]
print("values.py: %d lines of talk.qmd follow the takes" % len(n))
for i, b in n: print("  %d: %s" % (i, b if len(b) < 150 else b[:149] + "…"))

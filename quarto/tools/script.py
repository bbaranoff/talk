#!/usr/bin/env python3
"""script.py: ../script.txt, the talk as it is spoken, read from talk.qmd (never written by hand):
slide number (as the deck shows it, chapter.slide), title, what to say (the speaker notes), what is
highlighted on screen (the .hl / .hl-img marks). Run from quarto/: python3 -I tools/script.py"""
import re

src = open("talk.qmd", encoding="utf-8").read()
src = src[src.index("\n---", 3) + 4:]                       # past the YAML header
parts, cur, fence = [], [], False                         # split on headings outside ``` blocks
for line in src.splitlines(keepends=True):
    if line.startswith("```"): fence = not fence
    if not fence and re.match(r"#{1,2} ", line) and cur: parts.append("".join(cur)); cur = []
    cur.append(line)
parts.append("".join(cur))

def title_of(head):
    t = re.sub(r"\s*\{[^}]*\}\s*$", "", head.lstrip("#").strip())
    return t or "(no title)"

def highlights(body):
    out = []
    for m in re.finditer(r'::: \{\.hl( [^}]*)?\}\n(.*?)\n:::', body, re.S):
        a = m.group(1) or ""
        lines = re.search(r'lines="([^"]*)"', a); mark = re.search(r'mark="([^"]*)"', a)
        what = []
        if mark: what.append("marked in amber: " + ", ".join('"%s"' % x for x in mark.group(1).split("|")))
        what.append(("log lines %s bright, the rest greyed" % lines.group(1)) if lines else "all lines bright")
        out.append("; ".join(what))
    for m in re.finditer(r'(?:data-)?what="([^"]*)"', body):
        out.append("amber frame on the screenshot: " + m.group(1))
    return out

h = v = 0
rows = []
for p in parts:
    if not p.startswith("#"): continue
    head, _, body = p.partition("\n")
    if head.startswith("# "): h += 1; v = 1
    else: v += 1
    n = re.search(r"::: \{\.notes\}\n(.*?)\n:::", body, re.S)
    say = n.group(1).strip() if n else ""
    title = title_of(head)
    if title == "(no title)":
        big = re.search(r"\[([^\]]+)\]\{\.(?:statement-big|giant)\}|^### (.+)$", body, re.M)
        cover = re.search(r"\[([^\]]+)\]\{\.cover-title\}", body)
        if ".thanks" in head: title = "(Thank you)"
        elif cover: title = "(cover) " + cover.group(1)
        elif big: title = "(statement) " + re.sub(r"&hellip;", "…", big.group(1) or big.group(2))
        elif not body.strip("\n :{}.notes").strip() or h == 1 and v == 1: title = "(black slide)"
    rows.append(("%d.%d" % (h, v), title, say, highlights(body)))

with open("../script.txt", "w", encoding="utf-8") as f:
    f.write("EMULATING THE BASEBAND - 40C3, 40 min - the spoken script, slide by slide\n")
    f.write("Generated from quarto/talk.qmd by quarto/tools/script.py: do not edit, edit the deck.\n")
    f.write("Rule: on every slide with a log, trace, code or terminal, the first sentence says what to look at,\n")
    f.write("and the screen highlights the same thing. Proofs and sources: discours.txt.\n\n")
    for num, title, say, hl in rows:
        f.write("--- %s - %s ---\n" % (num, title))
        f.write("SAY:\n" + ("\n".join("  " + l for l in say.splitlines()) if say else "  (nothing)") + "\n")
        if hl: f.write("HIGHLIGHTED:\n" + "\n".join("  " + x for x in hl) + "\n")
        f.write("\n")
words = sum(len(re.sub(r"\([^)]*\)", "", r[2]).split()) for r in rows)
print("script.txt: %d slides, %d spoken words (~%.0f min at 140 words/min)" % (len(rows), words, words / 140))

#!/usr/bin/env bash
# Génère les extraits de logs inclus dans talk.qmd, à partir des logs des runs réels.
# Rien n'est recopié à la main : on sélectionne des lignes, on ne les réécrit pas.
set -euo pipefail
cd "$(dirname "$0")/.."
fence() { printf '```{.%s}\n' "$1"; cat; printf '```\n'; }
# clip: a log line longer than 118 characters is cut on a word and ends with …, never in the middle of a word
clip() { awk '{ if (length($0) <= 118) print; else { s = substr($0, 1, 117); n = match(s, / [^ ]*$/); if (n > 40) s = substr(s, 1, n - 1); print s "…" } }'; }
# demo1 : boot de virt_calypso (QEMU calypso-high + hello world OsmocomBB)
grep -E '=== TRX bridge ready ===|TDMA: |DSP done:|QEMU CALYPSO LOADER ALIVE|OsmocomBB Hello World|Device ID code|entering interrupt loop' \
  logs/demo1-boot.log | fence log > logs/boot-excerpt.md
# chapter 2, Proof of I/Q: gr-gsm decodes the downlink captured on the radio of the interface during the grgsm-iq take
# (demos/grgsm-iq: grgsm_capture 8 s at 935.2 MHz, then grgsm_decode on it; its whole output in logs/grgsm-decode.out)
G=demos/grgsm-iq/logs/grgsm-decode.out
[ -s "$G" ] || G=logs/demo2-grgsm.out     # the take of 8 Nov (demo2) if the grgsm-iq take kept no decode
{ if [ "$G" = logs/demo2-grgsm.out ]; then printf '$ grgsm_decode -c snap.cfile -s 1083333 -a 514 -m BCCH_SDCCH4 -t 0 -v\n'
  else printf '$ grgsm_decode -c air.cfile -s 1000000 -a 1 -m BCCH -t 0 -v\n'; fi
  printf 'SCH decoded, BSIC 7: %s\n' "$(grep -c '^SCHBSIC 7 ' "$G")"
  grep -m2 '^SCHBSIC' "$G"
  for t in "19 SI1" "1a SI2" "1b SI3" "1c SI4"; do   # the first block of each system information type the capture holds
    grep -m1 " 06 ${t% *} " "$G" | sed "s/\$/   (${t#* })/" || true; done
} | fence log > logs/grgsm-excerpt.md
echo "extraits : logs/boot-excerpt.md logs/grgsm-excerpt.md"
# demo2 : chronologie, lignes réelles du journal du mobile + état NS du SGSN
{ grep -m1 -E 'gsm48_mm\.c:[0-9]+ LOCATION UPDATING ACCEPT' logs/demo2-mobile.log
  grep -m1 -E 'gsm411_sms\.c:[0-9]+ RX SMS RP-ACK' logs/demo2-mobile.log
  grep -m1 -E 'gsm411_sms\.c:[0-9]+ RX SMS: ' logs/demo2-mobile.log | sed -E 's/MTI.*UserData:/... UserData:/'
  grep -m1 -E 'mnccms\.c:[0-9]+ Call is answered' logs/demo2-mobile.log
  grep -m1 -E 'gsm48_cc\.c:[0-9]+ sending DISCONNECT' logs/demo2-mobile.log
} | cut -c12- | fence log > logs/demo2-timeline.md
echo "extraits : logs/demo2-timeline.md"
# demo2 : état des services au démarrage (lignes réelles de start-direct.sh / run.sh)
{ grep -E '^\[ OK \] (Core — |Base station|Calypso emulator|osmocon gateway|Layer 2 client|Audio bridge)' logs/demo2-start.log
  printf '[FAIL] count: %s\n' "$(grep -c '^\[FAIL\]' logs/demo2-start.log || true)"
} | fence log > logs/services-excerpt.md
echo "extraits : logs/services-excerpt.md"
# demo2 : machine à états de l'appel (CC) côté téléphone, lignes réelles
grep -E 'gsm48_cc\.c:[0-9]+ (new state|received CONNECT|sending CONNECT ACK|received CALL PROC)|mnccms\.c:[0-9]+ (Call is|Make voice call)' \
  logs/demo2-mobile.log | cut -c12- | fence log > logs/demo2-cc.md
echo "extraits : logs/demo2-cc.md"
# demo2 (run de preuve) : l'abonné vu par le MSC et le HLR, sans aucun secret (ni KI, ni Kc, ni RAND/SRES)
{ awk '/== MSC \(VTY/{m=1} /== HLR/{m=0} m' logs/demo2-core.txt \
    | awk '/Subscriber #/{b=$0; next} /IMSI: 001010001000001/{show=1} {buf=buf $0 "\n"} /Use count:/{ if(show) printf "%s", buf; buf=""; show=0 }' \
    | grep -E 'MSISDN:|LAC / cell ID:|IMSI:|TMSI:|IMSI detached:|Location conf. in HLR:|Use count:' | sed 's/^ */MSC  /'
  awk '/== HLR/{m=1} /== MSC : lignes|== MSC: log lines/{m=0} m' logs/demo2-core.txt \
    | grep -E '^\s+(IMSI|MSISDN|VLR number|last LU seen on CS):' | sed -E 's/^ */HLR  /; s/ \([0-9a-z]+ ago\)//'
  grep -m1 -E '^[A-Z][a-z]{2} [A-Z][a-z]{2} .*TMSI-0x[0-9A-F]+\) VLR: update' logs/demo2-core.txt | cut -c12- | sed 's/^/MSC  /'
} | fence log > logs/core-excerpt.md
echo "extraits : logs/core-excerpt.md"
# chapitre 3, « magic 23 » : lignes du log du run à froid de c54x_exe tools/toa23/reproduce.sh (7 nov. 2026)
{ printf '$ git blame -L333,334 -L469,470 168b8c5f -- layer1/prim_fbsb.c\n'
  grep -E '^(cb71b972b|8978ec571) \(Harald Welte 2010-05-(19|20) (333|334|469|470)\)' logs/toa23-toa.log | sed -E 's/\t+/ /g'
} | fence log > logs/toa23-fixme.md
grep -E '^tpu_window\.c:(38|39|40|43|44):' logs/toa23-toa.log | sed -E 's/\t+/ /g' | fence log > logs/toa23-tpu.md
sed -n '3,5p' logs/toa23-summary.txt | fence log > logs/toa23-silicon.md
echo "extraits : logs/toa23-fixme.md logs/toa23-tpu.md logs/toa23-silicon.md"
# chapter 5, the cold run as slides (not its video): steps of reproduce.sh, each from the take's own log
# (logs/toa23-toa.log = demos/toa23/logs/toa.log), tabs to spaces, long lines clipped; the command line is the cast's
T=logs/toa23-toa.log
{ printf '$ preuves/tools/toa23/reproduce.sh\n'
  sed -n '1p' $T; grep -m1 '^## 1\. ' $T
  grep -m1 -A1 '^\$ sha256sum dsp-rom-3606-dump.txt' $T; grep -m1 '^PROM0.bin:' $T
  grep -m1 -E '^  b21d: ' $T; grep -m1 -E '^  b2b1: ' $T
  grep -m1 -E '^  ETS 05.02 ' $T; grep -m1 -E '^  coeff < 0 ' $T; grep -m1 '64/64 bits match' $T
} | sed -E 's/\t+/ /g' | clip | fence log > logs/toa23-cold-rom.md
{ grep -m1 '^## 2\. ' $T; grep -m1 '^building objdump' $T; grep -m1 '^built ' $T
  grep -m1 -A2 'objdump --version' $T; grep -m1 '^full disassembly' $T
  grep -m1 -E '^ +b21d:.*stm' $T; grep -m1 -E '^ +b2b1:.*stm' $T
} | sed -E 's/\t+/  /g' | clip | fence log > logs/toa23-cold-objdump.md
# the real phones: the first frequency burst / sync burst pair of each post, as the phones printed them
{ grep -m1 '^## 4\. ' $T; grep -E '^\[[12]\] https' $T
  for h in hw1 hw2; do
    awk -v h="  --- $h.html" '$0 == h {m = 1; print; next} /^  --- / {m = 0} m' $T \
      | awk 'NR == 1 {print; next} /^  FB1 / {fb = $0; next} /^  =>FB / && fb != "" && !sb {q = $0; next} /^  SB1 / && fb != "" {sb = $0; next} /^  => SB / && sb != "" {print fb; print q; print sb; print; exit}'
  done
} | sed -E 's/\t+/ /g' | clip | fence log > logs/toa23-cold-phones.md
for n in rom objdump phones; do [ "$(wc -l < logs/toa23-cold-$n.md)" -ge 9 ] || { echo "excerpts.sh: logs/toa23-cold-$n.md is short" >&2; exit 1; }; done
# no take in demos/ (talk.sh --no-demos, a demo that failed): the committed logs and excerpts stay. A take that is there must be good
C=demos/toa23/casts/toa23.cast
if [ ! -s $C ]; then echo "excerpts.sh: no $C, logs/toa23-toa.log is the committed one" >&2
else grep -q 'exit status 0' $C || { echo "excerpts.sh: the toa23 cast does not end on exit status 0" >&2; exit 1; }; fi
# the table of « The run, in six lines » quotes the summary: each of its lines must be in talk.qmd as printed
while IFS= read -r l; do grep -qF -- "$l" talk.qmd || { echo "excerpts.sh: talk.qmd does not quote the summary line: $l" >&2; exit 1; }; done < logs/toa23-summary.txt
echo "extraits : logs/toa23-cold-rom.md logs/toa23-cold-objdump.md logs/toa23-cold-phones.md"
# chapter 4: the verdict of the latest DSP-mode run (demos/dsp: run-dsp.sh + verif.sh in tmux), from its cast.
# tmux wraps the lines at the pane width: the pieces are joined, not rewritten.
if [ -s demos/dsp/casts/dsp.cast ]; then
python3 -I - demos/dsp/casts/dsp.cast <<'PY' | fence log > logs/fullrom-verdict.md
import json, re, sys
raw = "".join(json.loads(l)[2] for l in open(sys.argv[1]).read().splitlines()[1:])
raw = re.sub(r"\x1b\[[0-9;?]*[A-Za-z]|\x1b\([AB0]", "", raw)
seen = []
for m in re.finditer(r"(\[(?:verif|run dsp)\] [^\r\n]*)(?:\r\n([^\[\s][^\r\n]{0,40})(?=\r\n))?", raw):
    line = m.group(1) + (m.group(2) or "")      # at most one short piece: the end of a line tmux wrapped
    if re.search(r"c54x_exe --arm|LU ACCEPT|call [0-9]: |VERDICT", line) and line not in seen:
        seen.append(line)
print("\n".join(seen))
PY
echo "extraits : logs/fullrom-verdict.md"
else echo "excerpts.sh: no demos/dsp/casts/dsp.cast, logs/fullrom-verdict.md kept" >&2; fi
# chapitre 4 : ce que la ROM décode, compteurs du dsp.log du run verdict (osmo-minioperator, 8 nov., 2 appels au 600)
{ grep -a 'SB PLAUSIBLE' logs/verdict-dsp.log | tail -1
  grep -a -E '\[a_cd\].* ok L2' logs/verdict-dsp.log | tail -1
  grep -a '\[a_fd\]' logs/verdict-dsp.log | tail -1
  grep -a '\[a_dd\]' logs/verdict-dsp.log | tail -1
  grep -a -E '\[vsp\] fn=.*(crete|peak) UL 8000' logs/verdict-dsp.log | tail -1
} | sed -E 's/^ +//' | clip | fence log > logs/rom-decodes.md
{ grep -a -m1 -E 'DSP boote|DSP booted' logs/verdict-dsp.log
  grep -a -E 'profil PC|PC profile' logs/verdict-dsp.log | awk 'NR==100'
  python3 -I -c 'import re,statistics,sys
L=[l for l in open(sys.argv[1],errors="replace") if re.match(r" *fn=\d+ +page=\d insn=[1-9]\d* +IDLE",l)]
v=lambda l:int(re.search(r"insn=(\d+)",l).group(1)); m=statistics.median(map(v,L))
print(min(L,key=lambda l:abs(v(l)-m)).rstrip())' logs/verdict-dsp.log   # the frame nearest the median
} | sed -E 's/^ +//' | clip | fence log > logs/rom-profile.md
echo "extraits : logs/rom-decodes.md logs/rom-profile.md"
# chapter 3: the DSP's pause in its log (demo dsp-onoff, TI mode, demos/ti/run.sh dsp-onoff) and the level of the
# take's sound (demos/dsp-onoff/logs/son.raw, real time, 8 kHz), second by second from the first second with voice
D=demos/dsp-onoff/logs
if [ -s $D/dspcon.log ] && [ -s $D/son.raw ]; then
{ grep -a -m1 'PAUSE (SIGUSR1)' $D/dspcon.log | sed -E 's/^ +//'
  grep -a -m1 -E 'pont : RESUME' $D/dspcon.log | sed -E 's/^ +//'
  python3 -I - $D/son.raw <<'PY'
import array, math, sys
d = array.array("h", open(sys.argv[1], "rb").read())
lv = [math.sqrt(sum(x * x for x in d[s * 8000:(s + 1) * 8000]) / 8000) for s in range(len(d) // 8000)]
i = next((k for k, v in enumerate(lv) if v >= 1000), 0)
print("sound RMS per second from the call's first voice: " + " ".join("%d" % (v // 100) for v in lv[i:i + 32]) + "  (x100)")
PY
} | clip | fence log > logs/dsp-pause.md
echo "extraits : logs/dsp-pause.md"
else echo "excerpts.sh: no take in $D, logs/dsp-pause.md kept" >&2; fi
# A5/1 : la ROM programme un coprocesseur (ports I/O 0x2800..0x2818) et applique le flux chiffrant.
# logs/rom-a5-ports.log est produit par tools/rom-a5.sh (objdump tic54x sur PROM0 du dump public).
# On sélectionne des lignes ; l'awk ajoute seulement en fin de ligne le port (paN) ou l'immédiat (#N >= 256) en hexadécimal.
hexa() { awk '{ x = ""; if (match($0, /pa[0-9]+/)) x = substr($0, RSTART + 2, RLENGTH - 2);
                else if (match($0, /#[0-9][0-9][0-9]+/)) { v = substr($0, RSTART + 1, RLENGTH - 1); if (v + 0 >= 256) x = v + 0 }
                if (x != "") printf "%s   ; 0x%x\n", $0, x; else print }' | sed -E 's/\t+/  /g; s/^([0-9a-f]+:) +[0-9a-f]{4} +/\1  /'; }   # sans la colonne opcode
sec() { awk -v k="$1" '/^\$ /{f = index($0, k) > 0; next} f' logs/rom-a5-ports.log; }   # lines of one objdump section
at() { sec "$1" | grep -E "^($2):"; }
{ grep -E '^a_kc: ' logs/rom-a5-ports.log
  at "PROM0.bin | grep -E 'port" 'b145|b14e|b151|b154|b167'
  at "grep -E '^ *(" 'b16c'
  at "grep -E '^ *(" 'b1a7'
  at "PROM0.bin | grep -E 'port" 'b1ab|b1c9'
  sec "PROM0.bin | grep -E 'port" | cut -d: -f1 \
    | awk 'NR==1{f=$1} {l=$1} END{printf "PROM0: %d accesses to these ports, all in %s..%s\n", NR, f, l}'
} | hexa | fence log > logs/rom-a5-prog.md
at "grep -E '^ *(" '8183|8185|8187|856c|8575|8577|8578|85cb|85cd|85d1|85d3|85d4|85d5' | hexa | fence log > logs/rom-a5-use.md
echo "extraits : logs/rom-a5-prog.md logs/rom-a5-use.md"
# chapter 5: TI wrote the margin down. l1_time.h (Copyright 2003 Texas Instruments) as imported into FreeCalypso's
# fc-magnetite at 9f96053 (2016-09-25, "chipsetsw import from tcs211-fcmodem"): lines selected from that revision, not
# retyped. Needs the repository ($FC_MAGNETITE, default /opt/GSM/fc-magnetite); without it the committed excerpt stays.
FCM="${FC_MAGNETITE:-/opt/GSM/fc-magnetite}"
# The hg repository of freecalypso.org works too (hg.themyscira.org/fc-magnetite): the same import is 945cf7f506b2 there.
fcm_cat() {   # fcm_cat GIT_REV HG_REV PATH
  if [ -d "$FCM/.git" ]; then git -c safe.directory="$FCM" -C "$FCM" show "$1:$3"; else hg -R "$FCM" cat -r "$2" "$FCM/$3"; fi; }
if [ -d "$FCM/.git" ] || [ -d "$FCM/.hg" ]; then
  fcm_cat 9f96053 945cf7f506b2 src/cs/layer1/include/l1_time.h \
    | grep -E '^#define (SB_MARGIN|NB_MARGIN|SB_BURST_DURATION|NB_BURST_DURATION_DL|SB_ACQUIS_DURATION|NB_ACQUIS_DURATION) |only 1 RX, 151 IQ samples' \
    | sed -E 's/^ +//; s/ {2,}/ /g' | clip | fence log > logs/ti-l1time.md
  # and TI's layer 1 doing the subtraction itself, with its comment (l1_cmplx.c, same revision upstream: hg 8cd8fd15a095 on
  # freecalypso.org; locally the file arrived with 83c5f9f, identical bytes). Lines selected by their number in that file.
  awk 'NR==11016||NR==11018||NR==11171||NR==11172||NR==11379||NR==11381 {gsub(/^ +/,""); gsub(/ +/," "); print "l1_cmplx.c:" NR ": " $0}' \
    <(fcm_cat 83c5f9f 8cd8fd15a095 src/cs/layer1/cfile/l1_cmplx.c) | clip | fence log > logs/ti-l1cmplx.md
  echo "extraits : logs/ti-l1time.md logs/ti-l1cmplx.md"
else echo "excerpts.sh: no $FCM, logs/ti-l1time.md and ti-l1cmplx.md kept"; fi
# chapter 3 (the jump forward) and chapter 5: the ROM lines of the TOA story, from logs/rom-toa.log (tools/rom-toa.sh,
# objdump tic54x on PROM0): the SB window immediate (0xb21d) and the SB TOA chain (0x84a4 starts the correlation at
# sample 39, 0x7cbc-0x7cbf turn the retained index into the TOA; proof_toa_23.md section 2)
grep -E '^b21d:' logs/rom-toa.log | sed -E 's/\t+/  /g' | fence log > logs/rom-win-sb.md
for a in 84a4 7cbc 7cbd 7cbf; do grep -m1 -E "^$a:" logs/rom-toa.log; done | sed -E 's/\t+/  /g' | fence log > logs/rom-toa-sb.md
# chapter 5: what the firmware does with the number, one line per slide, from toa23-toa.log (osmocom-bb 168b8c5f):
# the "+ 75" of sync.c (119 from the log; 120 read in the osmocom-bb
# tree if it is at 168b8c5f), the two subtractions of the FB path (prim_fbsb.c:334, 470)
OBB="${OSMOCOM_BB:-/opt/GSM/osmocom-bb}"
if [ -d "$OBB/.git" ] && [ "$(git -c safe.directory="$OBB" -C "$OBB" rev-parse --short=8 HEAD)" = 168b8c5f ]; then
  { grep -E '^sync\.c:119:' logs/toa23-toa.log | sed -E 's/\t+/ /g'
    sed -n 120p "$OBB/src/target/firmware/layer1/sync.c" | sed -E 's/^\t+//; s/^/sync.c:120: /'
  } | fence log > logs/toa23-75.md
else echo "excerpts.sh: no osmocom-bb tree at 168b8c5f ($OBB), logs/toa23-75.md kept" >&2; fi
grep -E '^prim_fbsb\.c:(334|470):' logs/toa23-toa.log | sed -E 's/\t+/ /g' | fence log > logs/toa23-twice.md
# chapter 5, "Silicon agrees": the real phones' SB blocks (SB1 TOA, then "=> SB ... qbits=S", then "=>FB ... qbits=F"),
# one line "T S F" per distinct block, in log order. Stops if one line breaks S = 4(T-23) or F = 4(T-46) mod 5000.
units=$(awk '
  /^ *SB1 \([^)]*\): TOA= *-?[0-9]+/ { sub(/.*TOA= */, ""); t = $1 + 0; s = ""; have = 1; next }
  have && /^ *=> SB .*qbits=/ { s = $0; sub(/.*qbits=/, "", s); s += 0; next }
  have && s != "" && /^ *=>FB .*qbits=/ { f = $0; sub(/.*qbits=/, "", f); f += 0; have = 0
    k = t " " s " " f; if (!(k in seen)) { seen[k] = 1; printf "%-6d%-14d%d\n", t, s, f } }
' logs/toa23-toa.log)
echo "$units" | awk '{ t = $1; s = $2; f = $3; e = (4 * (t - 46)) % 5000; if (e < 0) e += 5000
  if (s != 4 * (t - 23) || f != e) { print "toa23-units: line breaks the rule: " $0 > "/dev/stderr"; bad = 1 } }
  END { if (NR == 0 || $0 == "") { print "toa23-units: no SB block found" > "/dev/stderr"; bad = 1 }; exit bad }' || exit 1
{ echo "TOA   => SB qbits   =>FB qbits"; echo "$units"; } | fence "log .eq" > logs/toa23-units.md
echo "extraits : logs/rom-win-sb.md logs/rom-toa-sb.md logs/toa23-75.md logs/toa23-twice.md logs/toa23-units.md"
# chapter 4: ROM or host, step by step. The coverage step's table (99-couverture.sh) of the bench campaign of 16 Oct 2026,
# as copied in logs/couverture-20261016.txt: the TRAITEMENT / CHEMIN / rom / hote columns, the note column dropped, and
# the summary line. Lines selected and shortened at a column boundary, not rewritten.
python3 -I - logs/couverture-20261016.txt <<'PY' | fence log > logs/rom-host.md
import re, sys
for l in open(sys.argv[1], encoding="utf-8"):
    l = l.rstrip("\n")
    m = re.match(r"^(  TRAITEMENT\s+CHEMIN\s+rom\s+hote)", l) or re.match(r"^(  .{43}\s*(?:ROM|HOTE|MIXTE|NON OBSERVE)\s+\d+\s+\d+)\s", l)
    if m: print(m.group(1))
    elif l.startswith("chemin : "): print(l)
PY
echo "extraits : logs/rom-host.md"

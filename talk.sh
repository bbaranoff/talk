#!/usr/bin/env bash
# talk.sh - « Emulating the baseband » (40C3): the talk and its demos, reproduced by one command.
#
#   ./talk.sh list              the demos, in the order of the talk (default)
#   ./talk.sh verify            the takes of the repository against their own logs: nothing is run, no root
#   ./talk.sh deck              the talk as given: opens talk.html, no network needed
#   ./talk.sh check             what this machine has, and which demos it can run: nothing is changed
#   ./talk.sh install           the bench, from the PPA (Ubuntu 24.04)
#   ./talk.sh demo NAME...      run these demos again, each one checked on its own logs
#   ./talk.sh cold | bench      all the demos that need only Docker | that need the bench
#   ./talk.sh all               cold, bench, then the slides rendered with the new takes
#   ./talk.sh stop              stops the bench
#   -n, --dry-run               with demo, cold, bench, all: say what would run, run nothing
#
# THE TAKES OF THE REPOSITORY ARE NEVER TOUCHED: everything runs in a copy, TALK_WORK
# (default ~/talk-work). A demo that fails gets its committed take back in the copy.
# A demo is OK when its LOGS prove it, not because a script ended: the recorders exit 0 anyway.
# Exit status: 0 = everything asked is OK, 1 = at least one KO, 3 = no KO but something skipped.
#
# Settings: TALK_WORK, HARVARD (c54x_exe/harvard.sh), FIRMWARE and OSMO_GTK (clones of bbaranoff/firmware,
# bbaranoff/osmo-gtk; cloned into TALK_WORK/src when absent), DEMO_MAX (minutes per demo, default 90).
set -uo pipefail
export LC_ALL=C.UTF-8 GIT_TERMINAL_PROMPT=0
SELF=$(readlink -f "${BASH_SOURCE[0]}"); HERE=$(dirname "$SELF")
GH=https://github.com/bbaranoff
MOI=${SUDO_USER:-$(id -un)}; CHEZ=$(getent passwd "$MOI" | cut -d: -f6); CHEZ=${CHEZ:-$HOME}
WORK=${TALK_WORK:-$CHEZ/talk-work}; DEMO_MAX=${DEMO_MAX:-90}

# name | needs | chapter | what it shows
DEMOS='boot|docker|1. virt_calypso|the Calypso machine of QEMU boots an OsmocomBB firmware
grgsm-iq|grgsm|2. gr-gsm mode|location update, call to 600, and the I/Q decoded by gr-gsm
arm|ti|3. TI mode|gdb stops the ARM, the firmware prints « hello a 40c3 »
dsp-onoff|ti|3. TI mode|the DSP paused in the middle of a call, then resumed
rssi|ti|4. who does the work|the OsmocomBB rssi firmware on the phone screen
magnetite|magnetite|4. who does the work|TI firmware: registers, calls 600, reads an SMS
dsp-dump|ti|4. who does the work|the DSP dumps its own ROM, diffed with a real phone
verdict|docker|4. who does the work|verif.sh: location update, two calls, voice both ways
toa23|docker|5. the magic 23|reproduce.sh, cold, on a blank Ubuntu
rom-libre|docker|6. free mode|the free ROM built from source, dsp_tester, the vocoder
uplink|docker|bonus|« hello 40c3 », from the phone to the network
free-call|free|not in the deck|the slide says OPEN: the whole phone on the free ROM, up to the call'

say()  { printf '\n\033[1;36m== %s\033[0m\n' "$*"; }
err()  { printf 'talk.sh: %s\n' "$*" >&2; }
have() { command -v "$1" >/dev/null 2>&1; }
champ() { printf '%s\n' "$DEMOS" | awk -F'|' -v n="$1" -v c="$2" '$1 == n { print $c }'; }
noms()  { printf '%s\n' "$DEMOS" | awk -F'|' -v k="$1" '$1 != "free-call" && (k == "all" || (k == "cold") == ($2 == "docker")) { print $1 }'; }

# --- the talk: this repository, or a clone when the script was downloaded alone ------------------
SRC=""
trouver_talk() {
  [ -n "$SRC" ] && return 0
  if [ -f "$HERE/quarto/talk.qmd" ]; then SRC=$HERE
  else
    SRC=$WORK/src/talk
    [ -f "$SRC/quarto/talk.qmd" ] || { mkdir -p "$WORK/src"; git clone -q --depth 1 "$GH/talk" "$SRC"; } \
      || { err "cannot clone $GH/talk (private, or no network)"; SRC=""; return 1; }
  fi
  [ -f "$SRC/quarto/demos/make-all.sh" ] || git -C "$SRC" submodule update --init --depth 1 quarto/demos \
    || { err "the demos are missing: $GH/demos (private, or no network)"; return 1; }
}

# --- the proofs: one per demo, read in its own logs. $1 = the demos folder --------------------------
video() { [ -s "$1" ] || { echo "no video ${1##*/}"; return 1; }; }
scene_ok() { grep -q '^scene exit status: 0$' "$1/logs/run.log" 2>/dev/null || { echo "the scene did not end with 0"; return 1; }; }
dump() { grep -a -E '^(DSP dump|[0-9a-f]{5} :)' "$1" | sed -n '/PDROM/,$p' | tr -d '\r'; }
preuve() { # DEMOS_DIR NAME: prints the proof, or what is missing (status 1)
  local d=$1 n=$2 x y
  case $n in
    boot)
      for x in "TRX bridge ready" "QEMU CALYPSO LOADER ALIVE" "entering interrupt loop"; do
        grep -aqF "$x" "$d/demo1/logs/boot.log" 2>/dev/null || { echo "missing in boot.log: $x"; return 1; }; done
      video "$d/demo1/videos/boot.mp4" && echo "the firmware reaches its interrupt loop" ;;
    grgsm-iq)
      scene_ok "$d/$n" || return 1
      grep -aqE 'LOCATION UPDATING ACCEPT|MM idle, normal service' "$d/$n/logs/mobile.log" || { echo "no location update"; return 1; }
      x=$(grep -ac '^SCHBSIC' "$d/$n/logs/grgsm-decode.out"); y=$(grep -acE '^ *[0-9]+ [0-9]+: ' "$d/$n/logs/grgsm-decode.out")
      [ "$x" -gt 0 ] && [ "$y" -gt 0 ] || { echo "gr-gsm decodes nothing"; return 1; }
      video "$d/$n/videos/$n.mp4" && echo "location update; gr-gsm: $x SCH, $y blocks decoded" ;;
    arm)
      scene_ok "$d/$n" || return 1
      sed 's/\x1b\[[0-9;]*m//g' "$d/$n/logs/qosmocon.log" 2>/dev/null | grep -a 'hello a 40c3' >/dev/null || { echo "the line is not in the firmware's console"; return 1; }
      video "$d/$n/videos/$n.mp4" && echo "« hello a 40c3 » in the firmware's console" ;;
    dsp-onoff)
      scene_ok "$d/$n" || return 1
      x=$(grep -a -o 'PAUSE (SIGUSR1) fn=[0-9]*' "$d/$n/logs/dspcon.log" | tail -1 | grep -o '[0-9]*$')
      y=$(grep -a -o 'RESUME fn=[0-9]*' "$d/$n/logs/dspcon.log" | tail -1 | grep -o '[0-9]*$')
      [ -n "$x" ] && [ "$x" = "$y" ] || { echo "pause at frame ${x:-none}, resume at frame ${y:-none}"; return 1; }
      video "$d/$n/videos/$n.mp4" && echo "paused and resumed on the same frame, $x" ;;
    rssi)
      [ -s "$d/screens/rssi.png" ] && grep -q 'OsmocomBB rssi' "$d/screens/rssi.txt" 2>/dev/null \
        && echo "a screenshot: look at it (screens/rssi.png)" || { echo "no screenshot"; return 1; } ;;
    magnetite)
      video "$d/$n/videos/$n.mp4" || return 1
      if [ -f "$d/$n/logs/msc.log" ]; then
        grep -q 'VLR: update for IMSI=001010001000002' "$d/$n/logs/msc.log" && echo "registered (osmo-msc); the call and the SMS: look at the film" \
          || { echo "the MSC never saw its IMSI"; return 1; }
      else echo "a film, without logs: look at it"; fi ;;
    dsp-dump)
      scene_ok "$d/$n" || return 1
      x=$(dump "$d/$n/logs/qosmocon.log" | wc -l); [ "$x" -ge 6917 ] || { echo "the dump stops at line $x of 6917"; return 1; }
      video "$d/$n/videos/$n.mp4" || return 1
      y=${DUMP_REEL:-/root/.cache/dspcon/dsp-rom-3606-dump.txt}
      [ -r "$y" ] || { echo "$x lines dumped (no reference dump here: not compared)"; return 0; }
      cmp -s <(dump "$d/$n/logs/qosmocon.log") <(dump "$y") && echo "$x lines, equal to the real phone's" || { echo "differs from the real phone's dump"; return 1; } ;;
    verdict)
      grep -q '^verif.sh exit status: 0$' "$d/dsp/logs/run.log" 2>/dev/null || { echo "verif.sh: $(grep -m1 'exit status' "$d/dsp/logs/run.log" 2>/dev/null || echo 'no exit status')"; return 1; }
      echo "verif.sh exits 0" ;;
    toa23)
      grep -aqE 'exit status 0' "$d/$n/casts/toa23.cast" 2>/dev/null && [ -s "$d/$n/logs/summary.txt" ] || { echo "reproduce.sh did not exit 0"; return 1; }
      video "$d/$n/videos/$n.mp4" || return 1
      echo "reproduce.sh exits 0; $(head -1 "$d/$n/logs/summary.txt" | cut -d'(' -f1 | sed 's/ *$//')" ;;
    rom-libre)
      x=$(grep -a '^bilan' "$d/$n/logs/tester.log" 2>/dev/null | tail -1); [ -n "$x" ] || { echo "no take: tester.log absent"; return 1; }
      [ "$(printf '%s' "$x" | grep -o '[0-9]* PASS' | cut -d' ' -f1)" -ge 30 ] || { echo "$x"; return 1; }
      video "$d/$n/videos/$n.mp4" && echo "$x" ;;
    uplink) video "$d/$n/videos/$n.mp4" && echo "a sound: listen to it" ;;
    free-call) [ -s "$d/$n/logs/verdict.txt" ] && cat "$d/$n/logs/verdict.txt" && grep -q '^OK' "$d/$n/logs/verdict.txt" ;;
  esac
}

# --- what each demo needs ---------------------------------------------------------------------------
manque() { # NAME: what this machine lacks for it (nothing printed: it can run)
  local c m="" need; need=$(champ "$1" 2)
  case $need in
    docker) have docker || m=" docker" ;;
    *) for c in osmo-all interface osmocom qosmocon mobile asterisk tmux python3; do have "$c" || m+=" $c"; done
       [ "$need" = grgsm ] || have dspcon || m+=" dspcon" ;;
  esac
  case $1 in
    arm|dsp-onoff|dsp-dump|grgsm-iq) for c in Xvfb xterm xdotool ffmpeg pactl; do have "$c" || m+=" $c"; done ;;
    rssi) for c in Xvfb xdotool ffmpeg; do have "$c" || m+=" $c"; done ;;
    magnetite) for c in magnetite-film xdotool xwininfo ffmpeg; do have "$c" || m+=" $c"; done; [ -n "${DISPLAY:-}" ] || m+=" a-desktop(DISPLAY)" ;;
  esac
  case $1 in arm|dsp-onoff|dsp-dump) have gdb-multiarch || m+=" gdb-multiarch"; [ "$1" != dsp-onoff ] || have sox || m+=" sox" ;;
    grgsm-iq) for c in grgsm_livemon grgsm_capture grgsm_decode; do have $c || m+=" $c"; done ;; esac
  case $need in ti|magnetite) [ "$(id -u)" != 0 ] || [ -s "${DSPCON_ROM:-/root/.cache/dspcon/rom}/calypso_dsp.PROM0.bin" ] || m+=" the-DSP-ROM(dspcon --dl-rom-web)" ;;
    free) [ -s "${DSPCON_ROM_LIBRE:-/opt/GSM/c54x_exe/rom-libre/images}/calypso_dsp.PROM0.bin" ] || m+=" the-free-ROM(package c54x-exe)" ;; esac
  printf '%s' "${m# }"
}

# --- the copy everything runs in --------------------------------------------------------------------
D=""
copie() {
  trouver_talk || return 1
  D=$WORK/talk/quarto/demos
  if [ ! -f "$D/make-all.sh" ]; then
    say "the copy: $WORK/talk"; mkdir -p "$WORK/talk"
    (cd "$SRC" && tar cf - --exclude=.git --exclude=./quarto/hosted --exclude=raw.mkv .) | tar xf - -C "$WORK/talk" || return 1
  fi
  # three repairs, in the copy only:
  # rom-libre/run.sh passes its pins with « docker run -e NAME » but never exports them: they arrive empty
  grep -q '^export C54X_EXE_REF' "$D/rom-libre/run.sh" \
    || sed -i '/^mp4() {/i export C54X_EXE_REF QOSMO_REF OSMOCOM_BB_REF OSMO_PPA_REF' "$D/rom-libre/run.sh"
  # and the binutils of Ubuntu do not build without flex (seen on a 24.04 on 2026-12-24)
  grep -q ' flex ' "$D/rom-libre/run.sh" || sed -i 's/binutils-source xz-utils/flex bison &/' "$D/rom-libre/run.sh"
  # gdb-telnet.py: the scenes take it in a qosmo source tree, the package installs it elsewhere
  local p=/usr/local/lib/qosmo/gdb/gdb-telnet.py
  [ -f /opt/GSM/qosmo/tools/gdb-telnet.py ] || [ ! -f $p ] || sed -i "s#/opt/GSM/qosmo/tools/gdb-telnet.py#$p#" "$D/ti/scene-lib.sh"
}
depot() { # REPO CANDIDATE...: a local clone of bbaranoff/REPO, cloned into the work folder when there is none
  local r=$1 c; shift
  for c in "$@" "$WORK/src/$r"; do [ -n "$c" ] && [ -d "$c" ] && { echo "$c"; return 0; }; done
  mkdir -p "$WORK/src"; git clone -q --depth 1 "$GH/$r" "$WORK/src/$r" >&2 && echo "$WORK/src/$r"
}
sources() { # the trees the recorders look for in the author's home
  [ -n "${HARVARD:-}" ] && [ -x "$HARVARD" ] || HARVARD=$(depot c54x_exe "$CHEZ/c54x_exe" /opt/GSM/c54x_exe)/harvard.sh
  [ -x "$HARVARD" ] || HARVARD=$(depot c54x_exe)/harvard.sh      # the package has no harvard.sh
  FIRMWARE=$(depot firmware "${FIRMWARE:-}" "$CHEZ/firmware"); OSMO_GTK=$(depot osmo-gtk "${OSMO_GTK:-}" "$CHEZ/osmo-gtk")
  export HARVARD FIRMWARE OSMO_GTK DUMP_FIRMWARE=${DUMP_FIRMWARE:-$FIRMWARE/board/compal_e88/compal_dsp_dump.highram.bin}
}

# --- the bench, in the mode the demo needs ------------------------------------------------------------
MODE=""
banc() { # ti|grgsm|free
  [ "$MODE" = "$1" ] && return 0
  local o; case $1 in ti) o=--rom-ti ;; grgsm) o=--no-rom ;; free) o=--rom-free ;; esac
  say "the bench: osmo-all $o pbx"
  osmo-all stop >/dev/null 2>&1; sleep 2
  OSMO_ALL_GDB=0 osmo-all "$o" pbx </dev/null || { MODE=""; return 1; }     # gdb: the scenes open their own
  MODE=$1
}
vty() { python3 -I "$D/commun/vty.py" 4247 "$@" 2>/dev/null; }
jusqua() { local n=$1 i; shift; for ((i = 0; i < n; i++)); do "$@" && return 0; sleep 1; done; return 1; }
campe() { grep -q 'MM idle, normal service' <<< "$(vty 'show ms')"; }
canal() { grep -q '!Up!' <<< "$(asterisk -rx 'core show channels concise' 2>/dev/null)"; }
appel_libre() { # the whole phone on the free ROM: camped, a call to 600 held 20 s, hung up, camped again
  local L=$D/free-call/logs v t; mkdir -p "$L"; v=$L/verdict.txt
  { if ! jusqua 180 campe; then echo "KO: not registered after 180 s"
    else
      for t in 1 2 3; do vty 'call 1 600' >/dev/null; jusqua 20 canal && break; sleep 5; done
      if ! canal; then echo "KO: registered, but no call in 3 tries"
      else sleep 20
        if ! canal; then echo "KO: the call dropped before 20 s"
        else vty 'call 1 hangup' >/dev/null
          jusqua 60 campe && echo "OK: registered, call to 600 up for 20 s, hung up, back on the cell" || echo "KO: the phone does not come back after the call"
        fi; fi; fi; } > "$v"
  cp /tmp/osmo-all/{dspcon,qosmocon,mobile}.log "$L/" 2>/dev/null; cat "$v"
}

lancer() { # NAME
  local t0
  case $(champ "$1" 2) in grgsm) banc grgsm || return 1 ;; ti) banc ti || return 1 ;; free) banc free || return 1 ;; esac
  case $1 in
    boot)       (cd "$D/demo1" && ./boot/replay.sh && CMD_HOLD=3 ../cast2mp4.sh casts/boot.cast videos/boot.mp4) ;;
    grgsm-iq)   "$D/grgsm-iq/run.sh" ;;
    arm|dsp-onoff) "$D/ti/run.sh" "$1" ;;
    dsp-dump)   SANS_RESEAU=1 "$D/ti/run.sh" dsp-dump ;;
    rssi)       "$D/screens/c123.sh" rssi ;;
    magnetite)  t0=$(date '+%F %T'); MODE=""; mkdir -p "$D/magnetite/logs" "$D/magnetite/videos"
                OSMO_ALL_MAGNETITE=${OSMO_ALL_MAGNETITE:-$FIRMWARE/magnetite/c139-flash.img} OSMO_C123_GTK=${OSMO_C123_GTK:-$OSMO_GTK/tools/osmo-c123-gtk.py} \
                  magnetite-film -b -a -o "$D/magnetite/videos/magnetite.mp4"
                journalctl -u osmo-msc --since "$t0" --no-pager > "$D/magnetite/logs/msc.log" ;;
    verdict)    "$D/make-all.sh" rec-dsp ;;
    toa23)      "$D/toa23/run.sh" && (cd "$D/toa23" && ../cast2mp4.sh casts/toa23.cast videos/toa23.mp4) ;;
    rom-libre)  "$D/rom-libre/run.sh" --mp4 ;;
    uplink)     "$D/make-all.sh" rec-uplink ;;
    free-call)  appel_libre ;;
  esac
}

# --- run, check, report -------------------------------------------------------------------------------
declare -a BILAN=(); KO=0; SAUT=0
dossier() { case $1 in boot) echo demo1 ;; verdict) echo dsp ;; rssi) echo screens ;; *) echo "$1" ;; esac; }
vider() { # the old evidence out of the way: what is checked afterwards comes from this run
  local x=$D/$1
  case $2 in boot) rm -f "$x/logs/boot.log" "$x/casts/boot.cast" "$x/videos/boot.mp4" ;; rssi) rm -f "$x"/rssi.* ;;
    verdict) rm -f "$x"/logs/*.log "$x/casts/dsp.cast" ;; *) rm -f "$x"/logs/* "$x"/casts/* "$x"/videos/* 2>/dev/null ;; esac
}
faire() { # NAME
  local n=$1 m f p rc log t0=$SECONDS
  m=$(manque "$n"); if [ -n "$m" ]; then BILAN+=("SKIP|$n|missing: $m"); SAUT=1; err "$n: missing: $m"; return; fi
  if [ "$SEC" = 1 ]; then BILAN+=("--|$n|would run ($(champ "$n" 2)), up to $DEMO_MAX min"); return; fi
  say "$n: $(champ "$n" 4)"
  f=$(dossier "$n"); mkdir -p "$D/$f"; rm -rf "$WORK/before"; cp -a "$D/$f" "$WORK/before"; vider "$f" "$n"
  log=$JOURNAL/$n.log
  # 9>&-: the bench outlives this script, it must not keep its lock
  lancer "$n" > >(tee "$log" 9>&-) 2>&1 </dev/null 9>&- &
  local pid=$!; ( sleep $((DEMO_MAX * 60)); echo "talk.sh: $n: more than $DEMO_MAX min, stopped" >> "$log"; pkill -TERM -P $pid; kill $pid ) 2>/dev/null 9>&- & local garde=$!
  wait $pid; rc=$?; pkill -P $garde 2>/dev/null; kill $garde 2>/dev/null; wait $garde 2>/dev/null
  # lancer ran in a subshell: what it did to the bench is read back, not assumed
  MODE=$(mode_reel)
  if p=$(preuve "$D" "$n"); then BILAN+=("OK|$n|$p ($(((SECONDS - t0) / 60)) min)"); rm -rf "$WORK/before"
  else
    KO=1; BILAN+=("KO|$n|$p (status $rc; $log)")
    mkdir -p "$JOURNAL/failed"; rm -rf "$JOURNAL/failed/$n"; mv "$D/$f" "$JOURNAL/failed/$n"; mv "$WORK/before" "$D/$f"
  fi
}
mode_reel() { # the mode the bench is in, empty when unknown
  pgrep -f 'pont/pont.py' >/dev/null 2>&1 && { echo grgsm; return; }
  pgrep -f 'pont/pont_dsp.py' >/dev/null 2>&1 || return 0
  tmux has-session -t osmo-all 2>/dev/null || return 0
  local w; w=$(tmux list-windows -t osmo-all -F '#{window_name} #{pane_start_command}' 2>/dev/null)
  grep -qE '^(gdb|magnetite)' <<< "$w" && return 0         # to be restarted: the scenes open their own gdb
  grep -qE '^dspcon.*rom-libre' <<< "$w" && echo free || echo ti
}
bilan() {
  [ ${#BILAN[@]} -eq 0 ] && return
  say "result"; local l s n t
  for l in "${BILAN[@]}"; do IFS='|' read -r s n t <<< "$l"
    case $s in OK) s=$'\033[1;32mOK  \033[0m' ;; KO) s=$'\033[1;31mKO  \033[0m' ;; SKIP) s=$'\033[1;33mSKIP\033[0m' ;; esac
    printf '%s %-10s %s\n' "$s" "$n" "$t"; done
}
racine() { [ "$(id -u)" = 0 ] || { have sudo || { err "run it as root"; exit 1; }
  exec sudo --preserve-env=DISPLAY,XAUTHORITY,PULSE_SERVER,TALK_WORK,HARVARD,FIRMWARE,OSMO_GTK,DEMO_MAX,DSPCON_ROM,DSPCON_ROM_LIBRE,DUMP_FIRMWARE,DUMP_REEL "$SELF" "$@"; }; }
rendre() { [ "$(id -u)" = 0 ] && [ "$MOI" != root ] && [ -d "$WORK" ] && chown -R "$MOI": "$WORK" 2>/dev/null; return 0; }

demos() { # NAME...
  local n; for n in "$@"; do [ -n "$(champ "$n" 1)" ] || { err "unknown demo: $n (./talk.sh list)"; exit 2; }; done
  if [ "$SEC" = 0 ]; then
    mkdir -p "$WORK" || exit 1; exec 9> "$WORK/.lock"; flock -n 9 || { err "already running (in $WORK)"; exit 1; }
    trap rendre EXIT; trap 'echo; bilan; exit 130' INT TERM
    copie || exit 1
    JOURNAL=$WORK/logs/$(date +%Y%m%d-%H%M%S); mkdir -p "$JOURNAL"
    for n in "$@"; do [ "$(champ "$n" 2)" = docker ] || { sources; MODE=$(mode_reel); break; }; done
  fi
  for n in "$@"; do faire "$n"; done
}
slides() {
  say "the slides, with the new takes"
  if "$D/make-all.sh" sync slides 2>&1 | tee "$JOURNAL/slides.log" && [ -s "$WORK/talk/quarto/talk.html" ]; then
    BILAN+=("OK|slides|file://$WORK/talk/quarto/talk.html")
  else KO=1; BILAN+=("KO|slides|$JOURNAL/slides.log"); fi
}
fin() { bilan; [ $KO = 1 ] && exit 1; [ $SAUT = 1 ] && exit 3; exit 0; }

ARGS=("$@"); SEC=0; A=()
for a in "$@"; do case $a in -n|--dry-run) SEC=1 ;; *) A+=("$a") ;; esac; done
set -- "${A[@]:-list}"; CMD=$1; shift
case $CMD in
  -h|--help|help) sed -n '2,/^set -uo/{/^set -uo/!p}' "$SELF" | sed 's/^# \{0,1\}//' ;;
  list) printf '%-10s  %-10s  %-24s %s\n' NAME NEEDS CHAPTER SHOWS
        printf '%s\n' "$DEMOS" | awk -F'|' '{ printf "%-10s  %-10s  %-24s %s\n", $1, $2, $3, $4 }'
        echo; echo "./talk.sh --help: the commands" ;;
  verify) trouver_talk || exit 1
        for n in $(noms all); do if p=$(preuve "$SRC/quarto/demos" "$n"); then BILAN+=("OK|$n|$p")
          else case $p in "no take"*) SAUT=1; BILAN+=("SKIP|$n|$p") ;; *) KO=1; BILAN+=("KO|$n|$p") ;; esac; fi; done; fin ;;
  deck) trouver_talk || exit 1; H=$SRC/quarto/talk.html; [ -s "$H" ] || { err "no $H"; exit 1; }
        while IFS= read -r f; do [ -s "$SRC/quarto/$f" ] || { err "missing in the deck: $f"; KO=1; }; done \
          < <(grep -oE '(demos|screens)/[A-Za-z0-9/_.-]+\.(mp4|png)' "$H" | sort -u)
        [ $KO = 0 ] || exit 1
        echo "every video and picture is there. The talk: file://$H"
        if [ -n "${DISPLAY:-}${WAYLAND_DISPLAY:-}" ] && have xdg-open && [ "$(id -u)" != 0 ]; then xdg-open "$H" >/dev/null 2>&1 & fi ;;
  check) for n in $(noms all) free-call; do m=$(manque "$n")
          [ -z "$m" ] && BILAN+=("OK|$n|can run") || { SAUT=1; BILAN+=("SKIP|$n|missing: $m"); }; done
        [ "$(id -u)" = 0 ] || echo "(not root: the TI ROM, in /root/.cache, is not looked for)"
        echo "disk: $(df -h --output=avail "$CHEZ" | tail -1 | tr -d ' ') free; $(nproc) cores"; fin ;;
  install) grep -q 'VERSION_ID="24.04"' /etc/os-release || { err "Ubuntu 24.04 only"; exit 1; }
        racine "${ARGS[@]}"; set -e
        apt-get update; apt-get install -y curl software-properties-common git
        add-apt-repository -y ppa:pl4ystore/ppa; apt-get update; apt-get install -y osmo-banc-repo; apt-get update
        apt-get install -y osmo-all osmo-grgsm xvfb xterm xdotool x11-utils ffmpeg tmux gdb-multiarch sox pulseaudio-utils docker.io
        dspcon --dl-rom-web; qosmocon --dl-l1-web; echo "installed: sudo ./talk.sh check" ;;
  demo) [ $# -gt 0 ] || { err "which one? ./talk.sh list"; exit 2; }
        [ $SEC = 1 ] || racine "${ARGS[@]}"; demos "$@"; fin ;;
  cold|bench) [ $SEC = 1 ] || racine "${ARGS[@]}"; demos $(noms $CMD); fin ;;
  all)  [ $SEC = 1 ] || racine "${ARGS[@]}"; demos $(noms cold) $(noms bench); [ $SEC = 1 ] || slides; fin ;;
  stop) racine "${ARGS[@]}"; osmo-all stop ;;
  *) err "unknown command: $CMD (./talk.sh --help)"; exit 2 ;;
esac

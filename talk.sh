#!/usr/bin/env bash
# talk.sh - « Emulating the baseband » (40C3): the talk and its demos, reproduced by one command.
#
#   ./talk.sh list              the demos, in the order of the talk (default)
#   ./talk.sh verify            the takes of the repository against their own logs: nothing is run, no root
#   ./talk.sh deck              the talk as given: opens talk.html, no network needed
#   ./talk.sh create-deck [fr]  the deck built again from talk.qmd (quarto render), then checked and opened as deck does;
#                               fr: talk2.html too, the French text under each slide. Not as root
#   ./talk.sh check             what this machine has, and which demos it can run: nothing is changed
#   ./talk.sh install           the bench, from the PPA (Ubuntu 24.04)
#   ./talk.sh demo NAME...      run these demos again, each one checked on its own logs. The apt packages
#                               they lack are installed first (cold, bench and all do it too)
#   ./talk.sh cold | bench      the demos on a blank Ubuntu (Docker) | the demos on the bench (the PPA)
#   ./talk.sh slides            the slides again, from the takes of the copy; when « demo free-call » is OK, the
#                               deck says it: one more slide with its log, « open » becomes « verified »
#   ./talk.sh all               cold, bench, then the slides rendered with the new takes
#   ./talk.sh stop              stops the bench (and removes the two sound devices if this script made them)
#   -n, --dry-run               with demo, cold, bench, all: say what would run, run nothing
#   --no-demos                  with demo, cold, bench, all: without the submodule quarto/demos (bbaranoff/demos), which is
#                               not asked for: the recorders are the copies in quarto/recorders, and the talk is made
#                               with the takes of this run only, in TALK_WORK/no-demos/talk
#
# THE TAKES OF THE REPOSITORY ARE NEVER TOUCHED: everything runs in a copy, TALK_WORK
# (default ~/talk-work). A demo that fails gets its committed take back in the copy.
# A demo is OK when its LOGS prove it, not because a script ended: the recorders exit 0 anyway.
# THE BENCH IS THE PPA: osmo-all, the packages people install. Docker is only a blank Ubuntu, for what is
# rebuilt from source (boot, toa23, rom-libre). osmo-minioperator is not used any more: the take of the slide
# « The verdict » (demos/dsp, 8 Nov, before the PPA) stays as it is; « demo verdict » writes demos/verdict.
# Exit status: 0 = everything asked is OK, 1 = at least one KO, 3 = no KO but something skipped.
#
# Settings: TALK_WORK, HARVARD (c54x_exe/harvard.sh), FIRMWARE and OSMO_GTK (clones of bbaranoff/firmware,
# bbaranoff/osmo-gtk; cloned into TALK_WORK/src when absent), DEMO_MAX (minutes per demo, default 90).
set -uo pipefail
export LC_ALL=C.UTF-8 GIT_TERMINAL_PROMPT=0
SELF=$(readlink -f "${BASH_SOURCE[0]}"); HERE=$(dirname "$SELF")
GH=https://github.com/bbaranoff
TAG=40c3        # the tag every clone of a bench repository is taken at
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
verdict|ti|4. who does the work|TI ROM: location update, two calls, voice both ways
toa23|docker|5. the magic 23|reproduce.sh, cold, on a blank Ubuntu
rom-libre|docker|6. free mode|the free ROM built from source, dsp_tester, the vocoder
uplink|ti|bonus|« hello 40c3 », from the phone to the network
free-call|free|6. free mode|the whole phone on the free ROM: the same verdict
chaos|free|6. free mode|thirty absurd orders from the DSP during a call; the ROM verified after, the mobile still camped
fake-cell|free|6. free mode|the DSP rewrites the cell identity; the firmware believes it, comes back, then lives on the lie'

say()  { printf '\n\033[1;36m== %s\033[0m\n' "$*"; }
err()  { printf 'talk.sh: %s\n' "$*" >&2; }
have() { command -v "$1" >/dev/null 2>&1; }
champ() { printf '%s\n' "$DEMOS" | awk -F'|' -v n="$1" -v c="$2" '$1 == n { print $c }'; }
noms()  { printf '%s\n' "$DEMOS" | awk -F'|' -v k="$1" 'k == "all" || (k == "cold") == ($2 == "docker") { print $1 }'; }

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
  [ $NODEMOS = 0 ] || return 0      # quarto/recorders is enough
  [ -f "$SRC/quarto/demos/make-all.sh" ] || git -C "$SRC" submodule update --init --depth 1 quarto/demos \
    || { err "the demos are missing: $GH/demos (private, or no network)"; return 1; }
}

# --- the proofs: one per demo, read in its own logs. $1 = the demos folder --------------------------
video() { [ -s "$1" ] || { echo "no video ${1##*/}"; return 1; }; }
scene_ok() { grep -q '^scene exit status: 0$' "$1/logs/run.log" 2>/dev/null || { echo "the scene did not end with 0"; return 1; }; }
dump() { grep -a -E '^(DSP dump|[0-9a-f]{5} :)' "$1" | sed -n '/PDROM/,$p' | tr -d '\r'; }
son_la() { # FILE: the call is heard in it (without ffmpeg: not checked)
  have ffmpeg || return 0
  local m; m=$(ffmpeg -nostdin -hide_banner -i "$1" -vn -af volumedetect -f null - 2>&1 | sed -n 's/.*max_volume: \(-\{0,1\}[0-9]*\).*/\1/p')
  [ -n "$m" ] && [ "$m" -gt -50 ] || { echo "the video is silent (max ${m:-none} dB): gsm_audio muted?"; return 1; }
}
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
      son_la "$d/$n/videos/$n.mp4" || return 1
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
      son_la "$d/$n/videos/$n.mp4" || return 1
      video "$d/$n/videos/$n.mp4" && echo "paused and resumed on the same frame, $x" ;;
    rssi)
      [ -s "$d/screens/rssi.png" ] && grep -q 'OsmocomBB rssi' "$d/screens/rssi.txt" 2>/dev/null \
        && echo "a screenshot: look at it (screens/rssi.png)" || { echo "no screenshot"; return 1; } ;;
    magnetite)
      video "$d/$n/videos/$n.mp4" || return 1
      if [ -f "$d/$n/logs/msc.log" ]; then
        grep -q 'VLR: update for IMSI=001010001000002' "$d/$n/logs/msc.log" || { echo "the MSC never saw its IMSI"; return 1; }
        grep -aq 'MT SMS injected: IMSI=001010001000002' "$d/$n/logs/sms.log" 2>/dev/null || { echo "registered, but no SMS was sent on to it (logs/sms.log)"; return 1; }
        grep -aqE 'instance 2 : TCH TN=[0-9]+ ouvert' "$d/$n/logs/pont.log" 2>/dev/null || { echo "registered, but its call never got a speech channel (logs/pont.log)"; return 1; }
        grep -aq 'MT_FORWARD_SM_RESULT' "$d/$n/logs/sms.log" || { echo "the SMS was sent on, the phone did not acknowledge it (logs/sms.log)"; return 1; }
        grep -q 'encryption a5 0' "$d/$n/logs/a5.log" 2>/dev/null || { echo "the network was not in A5/0 (logs/a5.log)"; return 1; }
        son_la "$d/$n/videos/$n.mp4" || return 1
        echo "registered, the call heard, the SMS received by the phone: that it is read, look at the film"
      else echo "a film, without logs: look at it"; fi ;;
    dsp-dump)
      scene_ok "$d/$n" || return 1
      x=$(dump "$d/$n/logs/qosmocon.log" | wc -l); [ "$x" -ge 6917 ] || { echo "the dump stops at line $x of 6917"; return 1; }
      video "$d/$n/videos/$n.mp4" || return 1
      y=${DUMP_REEL:-/root/.cache/dspcon/dsp-rom-3606-dump.txt}
      [ -r "$y" ] || { echo "$x lines dumped (no reference dump here: not compared)"; return 0; }
      cmp -s <(dump "$d/$n/logs/qosmocon.log") <(dump "$y") && echo "$x lines, equal to the real phone's" || { echo "differs from the real phone's dump"; return 1; } ;;
    verdict|free-call)
      [ -s "$d/$n/logs/verdict.log" ] || { echo "no take: verdict.log absent"; return 1; }
      x=$(grep -a '^VERDICT: ' "$d/$n/logs/verdict.log" 2>/dev/null | tail -1); [ -n "$x" ] || { echo "no verdict (the test did not reach its end)"; return 1; }
      echo "${x#VERDICT: }"; [[ $x = "VERDICT: OK"* ]] ;;
    verdict-deck)  # the take of the slide, 8 Nov, osmo-minioperator
      grep -q '^verif.sh exit status: 0$' "$d/dsp/logs/run.log" 2>/dev/null || { echo "verif.sh: $(grep -m1 'exit status' "$d/dsp/logs/run.log" 2>/dev/null || echo 'no exit status')"; return 1; }
      echo "verif.sh exits 0 (the slide's take, 8 Nov, before the PPA)" ;;
    toa23)
      grep -aqE 'exit status 0' "$d/$n/casts/toa23.cast" 2>/dev/null && [ -s "$d/$n/logs/summary.txt" ] || { echo "reproduce.sh did not exit 0"; return 1; }
      video "$d/$n/videos/$n.mp4" || return 1
      echo "reproduce.sh exits 0; $(head -1 "$d/$n/logs/summary.txt" | cut -d'(' -f1 | sed 's/ *$//')" ;;
    rom-libre)
      x=$(grep -a '^bilan' "$d/$n/logs/tester.log" 2>/dev/null | tail -1); [ -n "$x" ] || { echo "no take: tester.log absent"; return 1; }
      [ "$(printf '%s' "$x" | grep -o '[0-9]* PASS' | cut -d' ' -f1)" -ge 30 ] || { echo "$x"; return 1; }
      video "$d/$n/videos/$n.mp4" && echo "$x" ;;
    uplink) video "$d/$n/videos/$n.mp4" && echo "what Asterisk receives from the phone: listen to it" ;;
    chaos)
      scene_ok "$d/$n" || return 1
      x=$(sed 's/\x1b\[[0-9;]*m//g' "$d/$n/logs/harvard.log" 2>/dev/null)
      y=$(grep -a -c 'words *identical' <<< "$x"); [ "$y" -ge 2 ] || { echo "the ROM after chaos: $y of 2 images identical"; return 1; }
      y=$(grep -a -o '[0-9]* lines written by the phone' <<< "$x" | tail -1); [ -n "$y" ] && [ "${y%% *}" -gt 0 ] || { echo "no lines written by the phone"; return 1; }
      grep -q 'MM idle, normal service' "$d/$n/logs/after.txt" 2>/dev/null || { echo "the mobile is not back in idle"; return 1; }
      son_la "$d/$n/videos/$n.mp4" || return 1
      video "$d/$n/videos/$n.mp4" && echo "PROM0 and PDROM identical after chaos; $y; the mobile back in idle" ;;
    fake-cell)
      scene_ok "$d/$n" || return 1
      x=$(sed 's/\x1b\[[0-9;]*m//g' "$d/$n/logs/harvard.log" 2>/dev/null)
      grep -q 'registered with CGI 001-02-3-4' <<< "$x" || { echo "the mobile never registered on the forced cell"; return 1; }
      grep -q 'back on the real cell: 001-01-1-6001' <<< "$x" || { echo "the mobile did not come back on the real cell"; return 1; }
      y=$(grep -a -c 'CGI=001-02-3-4' "$d/$n/logs/mobile.log" 2>/dev/null); [ "$y" -gt 0 ] || { echo "the forced CGI never shows in the mobile's log"; return 1; }
      grep -q 'CGI=001-02-3-4' "$d/$n/logs/after.txt" 2>/dev/null || { echo "show ms does not end on the forced cell (keep)"; return 1; }
      video "$d/$n/videos/$n.mp4" && echo "registered on 001-02-3-4 (the DSP's lie, $y monitor lines), back on 001-01-1-6001, then kept on the lie" ;;
  esac
}

# --- what each demo needs ---------------------------------------------------------------------------
manque() { # NAME: what this machine lacks for it (nothing printed: it can run)
  local c m="" need; need=$(champ "$1" 2)
  case $need in
    docker) have docker || m=" docker"; docker buildx version >/dev/null 2>&1 || m+=" docker-buildx" ;;      # docker build --output
    *) for c in osmo-all interface osmocom qosmocon mobile asterisk tmux python3; do have "$c" || m+=" $c"; done
       [ "$need" = grgsm ] || have dspcon || m+=" dspcon" ;;
  esac
  case $1 in
    arm|dsp-onoff|dsp-dump|grgsm-iq|chaos|fake-cell) for c in Xvfb xterm xdotool ffmpeg pactl; do have "$c" || m+=" $c"; done ;;
    rssi) for c in Xvfb xdotool ffmpeg; do have "$c" || m+=" $c"; done ;;
    magnetite) for c in magnetite-film xdotool xwininfo ffmpeg; do have "$c" || m+=" $c"; done
      /usr/bin/python3 -I -c 'import gi, cairo; gi.require_version("Gtk", "3.0")' 2>/dev/null || m+=" python3-gi(GTK-3)"
      [ -n "${DISPLAY:-}" ] || m+=" a-desktop(DISPLAY)" ;;
  esac
  case $1 in verdict|free-call|uplink) for c in pactl parec pacat; do have "$c" || m+=" $c"; done; [ "$1" != uplink ] || have ffmpeg || m+=" ffmpeg" ;; esac
  case $1 in chaos|fake-cell) have gdb-multiarch || m+=" gdb-multiarch"; have script || m+=" script(bsdutils)"; have tmux || m+=" tmux" ;; esac
  case $1 in arm|dsp-onoff|dsp-dump) have gdb-multiarch || m+=" gdb-multiarch"; [ "$1" != dsp-onoff ] || have sox || m+=" sox" ;;
    grgsm-iq) for c in grgsm_livemon grgsm_capture grgsm_decode; do have $c || m+=" $c"; done ;; esac
  case $need in ti|magnetite) [ "$(id -u)" != 0 ] || [ -s "${DSPCON_ROM:-/root/.cache/dspcon/rom}/calypso_dsp.PROM0.bin" ] || m+=" the-DSP-ROM(dspcon --dl-rom-web)" ;;
    free) [ -s "${DSPCON_ROM_LIBRE:-/opt/GSM/c54x_exe/rom-libre/images}/calypso_dsp.PROM0.bin" ] || m+=" the-free-ROM(package c54x-exe)" ;; esac
  printf '%s' "${m# }"
}

# --- the packages: what manque() names, installed with apt -------------------------------------------
noble() { grep -q 'VERSION_ID="24.04"' /etc/os-release; }
ppa() { # the PPA and the Osmocom repository, when apt does not know them yet
  [ -n "$(apt-cache madison osmo-all 2>/dev/null)" ] && dpkg -s osmo-banc-repo >/dev/null 2>&1 && return 0
  apt-get install -y curl software-properties-common && add-apt-repository -y ppa:pl4ystore/ppa && apt-get update \
    && apt-get install -y osmo-banc-repo && apt-get update
}
paquets() { # NAME...: the packages these demos lack, one per line
  local n w; for n in "$@"; do for w in $(manque "$n"); do
    case $w in
      docker) echo docker.io ;;
      docker-buildx) echo docker-buildx ;;
      Xvfb) echo xvfb ;;
      xterm) echo xterm; echo fonts-dejavu-core ;;      # the scenes write in DejaVu Sans Mono
      xwininfo) echo x11-utils ;;
      pactl|parec|pacat) echo pulseaudio-utils ;;
      script*) echo bsdutils ;;
      python3-gi*) printf '%s\n' python3-gi python3-gi-cairo python3-cairo gir1.2-gtk-3.0 ;;
      xdotool|ffmpeg|gdb-multiarch|sox|tmux|python3|asterisk) echo "$w" ;;
      osmo-all|interface|osmocom|qosmocon|mobile|dspcon) echo osmo-all ;;
      grgsm_*) echo osmo-grgsm ;;
      the-free-ROM*) echo c54x-exe ;;
    esac; done; done | sort -u      # the rest (TI's ROM, a desktop, magnetite-film) is in no package
}
installer() { # NAME...: apt install what these demos lack. A failure is said; the demo is then skipped
  local p; mapfile -t p < <(paquets "$@"); [ ${#p[@]} -gt 0 ] || return 0
  if [ "$SEC" = 1 ]; then echo "would run: apt-get install -y ${p[*]}"; return 0; fi
  say "apt install ${p[*]}"
  ( export DEBIAN_FRONTEND=noninteractive; apt-get update || err "apt-get update: some lists were not refreshed"
    case " ${p[*]} " in *" osmo-all "*|*" osmo-grgsm "*|*" c54x-exe "*)
      noble || { err "the bench is packaged for Ubuntu 24.04 only"; exit 1; }; ppa || exit 1 ;; esac
    apt-get install -y "${p[@]}" ) </dev/null 9>&- || err "apt install failed: ${p[*]}"
}
MAGNETITE=""
magnetite_la() { # [clone]: magnetite-film is in no package: taken from osmo-ppa, with the osmo-all of the same commit
  have magnetite-film && return 0
  local c; for c in "$CHEZ/osmo-ppa" "$WORK/src/osmo-ppa"; do
    [ -x "$c/osmo-all/magnetite-film" ] && { MAGNETITE=$c/osmo-all; break; }; done
  [ -n "$MAGNETITE" ] || [ "${1:-}" != clone ] || { c=$(depot osmo-ppa) && MAGNETITE=$c/osmo-all; }
  [ -z "$MAGNETITE" ] || export PATH=$PATH:$MAGNETITE
}

# --- the copy everything runs in --------------------------------------------------------------------
D=""
copie() {
  trouver_talk || return 1
  D=$T/quarto/demos
  if [ $NODEMOS = 1 ]; then
    [ -f "$SRC/quarto/recorders/make-all.sh" ] || { err "no $SRC/quarto/recorders: the talk is too old for --no-demos"; return 1; }
    if [ ! -f "$T/quarto/talk.qmd" ]; then
      say "the copy, without the submodule of the demos: $T"; mkdir -p "$T"
      (cd "$SRC" && tar cf - --exclude=.git --exclude=./quarto/demos --exclude=./quarto/hosted --exclude=node_modules .) | tar xf - -C "$T" || return 1
    fi
    mkdir -p "$D" && cp -a "$SRC/quarto/recorders/." "$D/" || return 1
    mkdir -p "$D/toa23/logs" "$D/toa23/casts" || return 1      # its run.sh expects them
  elif [ ! -f "$D/make-all.sh" ]; then
    say "the copy: $T"; mkdir -p "$T"
    (cd "$SRC" && tar cf - --exclude=.git --exclude=./quarto/hosted --exclude=raw.mkv .) | tar xf - -C "$T" || return 1
  elif [ "$SRC" != "$T" ] && [ -d "$SRC/quarto/demos" ]; then
    # a copy made earlier: its scripts follow the talk's, its takes (logs, casts, videos) stay
    (cd "$SRC/quarto/demos" && find . -type f \( -name '*.sh' -o -name '*.py' \) -print0 | tar cf - --null -T -) | tar xf - -C "$D" || return 1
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
depot() { # REPO CANDIDATE...: a local clone of bbaranoff/REPO, cloned at $TAG into the work folder when there is none
  local r=$1 c; shift
  for c in "$@" "$WORK/src/$r"; do [ -n "$c" ] && [ -d "$c" ] && { echo "$c"; return 0; }; done
  mkdir -p "$WORK/src"; git clone -q --depth 1 -b "$TAG" "$GH/$r" "$WORK/src/$r" >&2 && echo "$WORK/src/$r"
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
  if [ "$1" != grgsm ]; then son || return 1; voix_ok || MODE=""; fi
  [ "$MODE" = "$1" ] && return 0
  local o; case $1 in ti) o=--rom-ti ;; grgsm) o=--no-rom ;; free) o=--rom-free ;; esac
  say "the bench, from the PPA: osmo-all $o pbx"
  dpkg-query -W osmo-all osmo-dsp qosmo c54x-exe osmo-banc-interface 2>/dev/null
  osmo-all stop >/dev/null 2>&1; sleep 2
  # gdb: the scenes open their own. The bench outlives this script: it must not keep our files open (3 to 99)
  ( for f in {3..99}; do eval "exec $f>&-"; done; OSMO_ALL_GDB=0 exec osmo-all "$o" pbx </dev/null ) || { MODE=""; return 1; }
  MODE=$1
}
# the sound: gsm_audio is the phone's loudspeaker, gsm_mic its microphone, two null sinks in the sound server
# of the desktop. Without them the bench takes the real loudspeaker and microphone, and nothing can be measured.
son() {
  local s k id ps=${PULSE_SERVER:-}
  if [ -n "$ps" ] || ! pactl info >/dev/null 2>&1; then
    for s in "${ps#unix:}" "/run/user/$(id -u "$MOI")/pulse/native" /run/user/*/pulse/native; do
      [ -S "$s" ] && PULSE_SERVER="unix:$s" pactl info >/dev/null 2>&1 && { export PULSE_SERVER="unix:$s"; break; }; done
  fi
  pactl info >/dev/null 2>&1 || { err "no sound server: open the desktop session, or set PULSE_SERVER"; return 1; }
  for k in gsm_audio gsm_mic; do
    pactl list short sinks | cut -f2 | grep -qx "$k" && continue
    id=$(pactl load-module module-null-sink "sink_name=$k" rate=8000 channels=1) || { err "cannot make the sound device $k"; return 1; }
    echo "$id $k" >> "$WORK/.sinks"; echo "sound device made: $k, for the demos only"
  done
  # heard on the real loudspeaker too, unless a loop does it already
  s=$(pactl get-default-sink 2>/dev/null)
  case $s in ""|gsm_*) ;; *) pactl list short modules | grep -q 'module-loopback.*source=gsm_audio.monitor' \
    || { id=$(pactl load-module module-loopback source=gsm_audio.monitor "sink=$s" latency_msec=60) && echo "$id loop" >> "$WORK/.sinks"; } ;; esac
  # the sound server remembers mute and volume by name: a sink muted once comes back muted, and its monitor gives zeros
  for k in gsm_audio gsm_mic; do
    pactl set-sink-mute "$k" 0 && pactl set-sink-volume "$k" 100% || { err "cannot unmute the sound device $k"; return 1; }
  done
}
son_retire() { # only the devices son() made, if the module is still that one, and the loops that hang on them
  [ -f "$WORK/.sinks" ] || return 0
  local id k n=0; son_serveur_seul || return 0
  while read -r id k; do
    [ "$k" != loop ] && pactl list short modules | grep -qE "^${id}[[:space:]]+module-null-sink[[:space:]].*sink_name=$k( |$)" || continue
    pactl list short modules | awk -v k="$k" '$2 == "module-loopback" && ($0 ~ "sink=" k "([ \t]|$)" || $0 ~ "source=" k ".monitor") { print $1 }' \
      | while read -r l; do pactl unload-module "$l"; done
    pactl unload-module "$id" && n=1
  done < "$WORK/.sinks"
  rm -f "$WORK/.sinks"; [ $n = 0 ] || echo "the sound devices of the demos are removed"
}
son_fin() { # after the demos: the devices go, and the bench that stays up talks to the real loudspeaker and microphone
  [ -f "$WORK/.sinks" ] || return 0
  local r=${INTERFACE_RUN:-/tmp/interface} p="" cwd; local -a e=() c=()
  if voix_ok; then      # its voice port chose its devices when it started: the same one again, on the default ones
    p=$(cat "$r/voix.pid"); cwd=$(readlink "/proc/$p/cwd")
    mapfile -d '' -t e < "/proc/$p/environ"; mapfile -d '' -t c < "/proc/$p/cmdline"
    pkill -P "$p"; kill "$p" 2>/dev/null; jusqua 5 eval "! kill -0 $p 2>/dev/null" || kill -9 "$p" 2>/dev/null
  fi
  son_retire
  [ -n "$p" ] && [ ${#c[@]} -gt 0 ] || return 0
  ( cd "$cwd" || exit; for f in {3..99}; do eval "exec $f>&-"; done
    exec setsid env -i "${e[@]}" VSP_SINK=@DEFAULT_SINK@ VSP_SOURCE=@DEFAULT_SOURCE@ VSP_MICRO_REEL=0 "${c[@]}" ) > "$r/voix.log" 2>&1 </dev/null &
  echo $! > "$r/voix.pid"; echo "the voice of the bench: the real loudspeaker and microphone"
}
son_serveur_seul() { pactl info >/dev/null 2>&1 || { local s="/run/user/$(id -u "$MOI")/pulse/native"; [ -S "$s" ] && export PULSE_SERVER="unix:$s" && pactl info >/dev/null 2>&1; }; }
voix_ok() { # the running voice port plays into gsm_audio (it chooses its devices once, when it starts)
  local r=${INTERFACE_RUN:-/tmp/interface} p; p=$(cat "$r/voix.pid" 2>/dev/null)
  [ -n "$p" ] && kill -0 "$p" 2>/dev/null && grep -aq -- '-> gsm_audio ;' "$r/voix.log" 2>/dev/null
}
vty() { # COMMAND: the answer of the mobile's VTY
  { exec 8<>/dev/tcp/127.0.0.1/4247 && { printf 'enable\n%s\n' "$1" >&8; timeout 2 cat <&8; exec 8>&-; }; } 2>/dev/null | tr -cd '\11\12\40-\176'
}
jusqua() { local n=$1 i; shift; for ((i = 0; i < n; i++)); do "$@" && return 0; sleep 1; done; return 1; }
campe() { grep -q 'MM idle, normal service' <<< "$(vty 'show ms')"; }
# the room's microphone is looped into gsm_mic by the bench: unplugged during a measure, plugged back after
BOUCLES=()
micro_coupe() {
  local id nom args
  while IFS=$'\t' read -r id nom args; do
    [ "$nom" = module-loopback ] && [[ " $args " = *" sink=gsm_mic "* ]] || continue
    pactl unload-module "$id" && BOUCLES+=("$args") && echo "the room's microphone is unplugged for the test"
  done < <(pactl list short modules)
}
micro_rend() { local a; for a in ${BOUCLES[@]+"${BOUCLES[@]}"}; do pactl load-module module-loopback $a >/dev/null; done; BOUCLES=(); }

parole() { # NAME CALLS: registered, CALLS calls to 600, the voice measured both ways -> NAME/logs/verdict.log, NAME/audio
  local d=$D/$1 rc; mkdir -p "$d/logs" "$d/audio"; rm -f "$d"/audio/call*.wav
  trap micro_rend EXIT; trap 'exit 143' TERM
  { echo "date_utc: $(date -u +%Y-%m-%dT%H:%M:%SZ)"; dpkg-query -W osmo-all osmo-dsp qosmo c54x-exe osmo-banc-interface osmo-bts-trx 2>/dev/null
    echo "bench: osmo-all $([ "$1" = free-call ] && echo --rom-free || echo --rom-ti) pbx"; } > "$d/logs/verdict.log"
  if ! jusqua "${LU_MAX:-300}" campe; then echo "VERDICT: FAILED - the phone is not registered after ${LU_MAX:-300} s" | tee -a "$d/logs/verdict.log"; rc=1
  else
    echo "registered: MM idle, normal service" | tee -a "$d/logs/verdict.log"; sleep "${REPOS:-10}"
    micro_coupe
    python3 -I -u <(voix_py) "$d/audio" "$2" 2>&1 | tee -a "$d/logs/verdict.log"; rc=${PIPESTATUS[0]}
    micro_rend
  fi
  cp /tmp/osmo-all/{dspcon,qosmocon,mobile}.log "${INTERFACE_RUN:-/tmp/interface}/voix.log" "$d/logs/" 2>/dev/null
  return "$rc"
}
voix_py() { cat <<'PY'
# The verdict, after verif.sh of osmo-minioperator, on the bench of the PPA. For each call to 600:
#   call     the channel is Up in Asterisk
#   DL voice Asterisk's announcement comes out of the phone (gsm_audio)
#   UL voice 4 s of 1 kHz into the phone's microphone (gsm_mic), once Asterisk is in Echo(), come back
import array, math, os, socket, subprocess, sys, time, wave
OUT, N = sys.argv[1], int(sys.argv[2])
F, SEUIL_DL, SEUIL_TON = 8000, 300.0, 0.4

def vty(c):
    """the answer of the mobile's VTY to one command, empty when it does not answer"""
    out = b""
    try:
        with socket.create_connection(("127.0.0.1", 4247), timeout=5) as s:
            s.sendall(b"enable\n" + c.encode() + b"\n"); fin = time.time() + 2
            while time.time() < fin:
                s.settimeout(max(0.05, fin - time.time())); d = s.recv(4096)
                if not d: break
                out += d
    except OSError: pass
    return out.decode("ascii", "ignore").replace("\r", "")
def ast(c): return subprocess.run(["asterisk", "-rx", c], capture_output=True, text=True).stdout
def canal():
    """(state, application) of the call in Asterisk, or None"""
    for l in ast("core show channels concise").splitlines():
        c = l.split("!")
        if len(c) > 6 and c[4] == "Up": return c[4], c[5]
def attendre(s, f):
    t = time.time()
    while time.time() - t < s:
        if f(): return True
        time.sleep(0.5)
    return False
def raccrocher():
    vty("call 1 hangup")
    if not attendre(10, lambda: not canal()):
        ast("channel request hangup all"); attendre(10, lambda: not canal())
def rms(s): return math.sqrt(sum(x * x for x in s) / len(s)) if s else 0.0
def part_1k(s):
    k = 2 * math.cos(2 * math.pi * 1000 / F); a = b = 0.0
    for x in s: a, b = x + k * a - b, a
    tot = sum(x * x for x in s)
    return 2 * (a * a + b * b - k * a * b) / len(s) / tot if tot else 0.0
def fenetres(s, pas): return (s[i:i + F] for i in range(0, len(s) - F + 1, pas))
TON = array.array("h", (int(8000 * math.sin(2 * math.pi * 1000 * i / F)) for i in range(4 * F))).tobytes()

def appel(i):
    raw = os.path.join(OUT, "call%d.raw" % i)
    def lu(depuis=0):
        with open(raw, "rb") as f:
            f.seek(2 * depuis); b = f.read()
        return array.array("h", b[:len(b) // 2 * 2])
    r = {"up": False, "echo": False, "tenu": False, "dl": 0.0, "ul": 0.0}
    with open(raw, "wb") as f:
        rec = subprocess.Popen(["parec", "--device=gsm_audio.monitor", "--format=s16le", "--rate=%d" % F, "--channels=1", "--raw"], stdout=f)
        try:
            time.sleep(1)
            for essai in range(3):
                vty("call 1 600")
                if attendre(25, canal): r["up"] = True; break
                raccrocher(); time.sleep(8)
            if not r["up"]: return r
            debut = len(lu())
            r["echo"] = attendre(90, lambda: (canal() or ("", ""))[1] == "Echo")
            r["dl"] = max((rms(w) for w in fenetres(lu(debut), F // 2)), default=0.0)
            if not r["echo"]: return r
            time.sleep(2); marque = len(lu())          # the end of the announcement is still in the pipes
            subprocess.run(["pacat", "--playback", "--device=gsm_mic", "--format=s16le", "--rate=%d" % F, "--channels=1", "--raw"], input=TON)
            time.sleep(4)
            # a window of near silence is not a tone: it must also be loud enough
            r["ul"] = max((part_1k(w) for w in fenetres(lu(marque), F // 4) if rms(w) > SEUIL_DL / 3), default=0.0)
            r["tenu"] = canal() is not None
            return r
        finally:
            raccrocher(); rec.terminate(); rec.wait()
            s = lu(); os.remove(raw)
            with wave.open(raw[:-4] + ".wav", "wb") as w:
                w.setnchannels(1); w.setsampwidth(2); w.setframerate(F); w.writeframes(s.tobytes())

on = lambda b: "yes" if b else "NO"
bons = 0; manque = set()
for i in range(1, N + 1):
    print("call %d/%d to 600 ..." % (i, N))
    r = appel(i); dl, ul = r["dl"] > SEUIL_DL, r["ul"] > SEUIL_TON
    for b, m in ((r["up"], "no call"), (dl, "no downlink voice"), (ul, "no uplink voice"), (r["tenu"], "the call did not hold")):
        if not b: manque.add(m)
    ok = r["up"] and dl and ul and r["tenu"]; bons += ok
    print("call %d: %s | established %s | DL voice %s (max RMS %.0f) | UL voice, 1 kHz echo %s (share %.2f) | held %s"
          % (i, "OK" if ok else "FAILED", on(r["up"]), on(dl), r["dl"], on(ul), r["ul"], on(r["tenu"])))
    if not attendre(60, lambda: "MM idle, normal service" in vty("show ms")):
        manque.add("the phone did not come back to the cell"); break
    time.sleep(3)
if bons == N and not manque:
    print("VERDICT: OK - registered, %d calls out of %d, voice down and up, back on the cell" % (bons, N)); sys.exit(0)
print("VERDICT: FAILED - %d calls OK out of %d: %s" % (bons, N, ", ".join(sorted(manque)))); sys.exit(1)
PY
}
montante() { # « hello 40c3 » into the phone's microphone, recorded as Asterisk receives it, then the MP4
  local e=$WORK/echotest.py r=$WORK/echo a=/var/spool/asterisk/monitor
  trap micro_rend EXIT; trap 'exit 143' TERM
  # echotest.py reads the call in the mobile's log of osmo-minioperator: here, in Asterisk
  python3 -I - "$D/osmo/echotest.py" "$e" <<'PY' || return 1
import re, sys
s = open(sys.argv[1]).read()
neuf = """def cc_depuis(pos, vu=[False]):
    # from Asterisk: ACTIVE, NULL once the call is over, None before it is up
    c = canal()
    if c and c[0] == "Up": vu[0] = True; return "ACTIVE"
    return "NULL" if vu[0] and not c else None


"""
s, n = re.subn(r"def cc_depuis\(pos\):.*?(?=def taille\(\))", lambda _: neuf, s, flags=re.S)
if n != 1: sys.exit("talk.sh: osmo/echotest.py has changed, cc_depuis not found")
s = s.replace("/tmp/c54x-pont/mobile.log", "/tmp/osmo-all/mobile.log").replace("the TI ROM (osmo-minioperator)", "the TI ROM (osmo-all, from the PPA)")
open(sys.argv[2], "w").write(s)
PY
  [ -d $a ] || { mkdir -p $a; chown --reference=/var/spool/asterisk $a; }
  jusqua "${LU_MAX:-300}" campe || { err "the phone is not registered"; return 1; }
  sleep "${REPOS:-10}"; micro_coupe; rm -rf "$r"
  COLUMNS=103 LINES=41 ECHO_LIVE=1 timeout 240 python3 -I "$e" -f "$D/osmo/hello40c3.wav" --duree 6 --rec "$r" > "$JOURNAL/uplink-screen.log"
  micro_rend
  [ -s "$r/ul.wav" ] || { err "no uplink recorded: $JOURNAL/uplink-screen.log"; return 1; }
  "$D/osmo/uplink-mp4.sh" "$r"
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
    magnetite)  [ -z "$MAGNETITE" ] || PATH=$MAGNETITE:$PATH      # this demo only: the osmo-all that goes with magnetite-film
                son || return 1; t0=$(date '+%F %T'); MODE=""; mkdir -p "$D/magnetite/logs" "$D/magnetite/videos"
                FILM_SON=${FILM_SON:-gsm_audio.monitor} OSMO_ALL_MAGNETITE=${OSMO_ALL_MAGNETITE:-$FIRMWARE/magnetite/c139-flash.img} OSMO_C123_GTK=${OSMO_C123_GTK:-$OSMO_GTK/tools/osmo-c123-gtk.py} \
                  magnetite-film -b -a -o "$D/magnetite/videos/magnetite.mp4"
                journalctl -u osmo-msc --since "$t0" --no-pager > "$D/magnetite/logs/msc.log"
                cp /tmp/calypso/logs/smsc-op1.log "$D/magnetite/logs/sms.log" 2>/dev/null
                # the ciphering the network ran with: asked to the MSC, still up after the film
                { exec 8<>/dev/tcp/127.0.0.1/4254 && { printf 'enable\nshow running-config\n' >&8; timeout 3 grep -a -m1 'encryption a5' <&8; exec 8>&-; }; } 2>/dev/null | tr -d '\r' > "$D/magnetite/logs/a5.log"
                cp /tmp/interface/pont.log "$D/magnetite/logs/pont.log" 2>/dev/null ;;      # the voice: the next bench overwrites it
    verdict)    parole verdict 2 ;;
    toa23)      "$D/toa23/run.sh" && (cd "$D/toa23" && ../cast2mp4.sh casts/toa23.cast videos/toa23.mp4) ;;
    rom-libre)  "$D/rom-libre/run.sh" --mp4 ;;
    uplink)     montante ;;
    free-call)  parole free-call 2 ;;
    chaos|fake-cell) DSPCON_ROM=${DSPCON_ROM_LIBRE:-/opt/GSM/c54x_exe/rom-libre/images} "$D/ti/run.sh" "$1" ;;
  esac
}

# --- run, check, report -------------------------------------------------------------------------------
declare -a BILAN=(); KO=0; SAUT=0
dossier() { case $1 in boot) echo demo1 ;; rssi) echo screens ;; *) echo "$1" ;; esac; }
vider() { # the old evidence out of the way: what is checked afterwards comes from this run
  local x=$D/$1
  case $2 in boot) rm -f "$x/logs/boot.log" "$x/casts/boot.cast" "$x/videos/boot.mp4" ;; rssi) rm -f "$x"/rssi.* ;;
    *) rm -f "$x"/logs/* "$x"/casts/* "$x"/videos/* 2>/dev/null ;; esac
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
  local pid=$!; ( sleep $((DEMO_MAX * 60)) || exit; echo "talk.sh: $n: more than $DEMO_MAX min, stopped" >> "$log"; pkill -TERM -P $pid; kill $pid ) 2>/dev/null 9>&- & local garde=$!
  wait $pid; rc=$?; pkill -P $garde 2>/dev/null; kill $garde 2>/dev/null; wait $garde 2>/dev/null
  # lancer ran in a subshell: what it did to the bench is read back, not assumed
  MODE=$(mode_reel)
  if p=$(preuve "$D" "$n"); then BILAN+=("OK|$n|$p ($(((SECONDS - t0) / 60)) min)"); rm -rf "$WORK/before"
  else
    KO=1; BILAN+=("KO|$n|$p (status $rc; $log)")
    mkdir -p "$JOURNAL/failed"; rm -rf "$JOURNAL/failed/$n"; mv "$D/$f" "$JOURNAL/failed/$n"; mv "$WORK/before" "$D/$f"
  fi
}
telephone_la() { pgrep -x qosmocon >/dev/null && pgrep -x mobile >/dev/null; }
mode_reel() { # the mode the bench is in, empty when unknown or when a part of it is down: it is then started again
  systemctl is-active -q osmo-msc && asterisk -rx 'core show uptime' >/dev/null 2>&1 || return 0
  jusqua 15 telephone_la || return 0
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
  exec sudo --preserve-env=DISPLAY,XAUTHORITY,PULSE_SERVER,TALK_WORK,LU_MAX,HARVARD,FIRMWARE,OSMO_GTK,DEMO_MAX,DSPCON_ROM,DSPCON_ROM_LIBRE,DUMP_FIRMWARE,DUMP_REEL "$SELF" "$@"; }; }
rendre() { [ "$(id -u)" = 0 ] && [ "$MOI" != root ] && [ -d "$WORK" ] && chown -R "$MOI": "$WORK" 2>/dev/null; return 0; }

demos() { # NAME...
  local n; for n in "$@"; do [ -n "$(champ "$n" 1)" ] || { err "unknown demo: $n (./talk.sh list)"; exit 2; }; done
  if [ "$SEC" = 0 ]; then
    mkdir -p "$WORK" || exit 1; exec 9> "$WORK/.lock"; flock -n 9 || { err "already running (in $WORK)"; exit 1; }
    trap 'son_fin; rendre' EXIT; trap 'echo; bilan; exit 130' INT TERM
    copie || exit 1
    JOURNAL=$WORK/logs/$(date +%Y%m%d-%H%M%S); mkdir -p "$JOURNAL"
    installer "$@"; [[ " $* " != *" magnetite "* ]] || magnetite_la clone
    for n in "$@"; do [ "$(champ "$n" 2)" = docker ] || { sources; MODE=$(mode_reel); break; }; done
  else installer "$@"; magnetite_la; fi
  for n in "$@"; do faire "$n"; done
}
deck_libre() { # the deck follows the take of free-call: nothing is changed without its VERDICT: OK
  local q=$T/quarto l=$D/free-call/logs/verdict.log
  # always from the author's text, and with the author's tools
  [ "$SRC" = "$T" ] || { cp "$SRC"/quarto/{talk.qmd,texte-fr.md} "$q/" && cp -r "$SRC/quarto/tools/." "$q/tools/"; } || return 1
  if ! preuve "$D" free-call >/dev/null; then echo "free-call: no OK take, the deck keeps « open »"; return 0; fi
  python3 -I - "$q/talk.qmd" "$l" "$q/logs/free-verdict.md" <<'PY'
import re, sys
qmd, log, out = sys.argv[1:]
L = open(log, encoding="utf-8", errors="replace").read().splitlines()
garde = [l for l in L if re.match(r"registered: |call \d+: |VERDICT: ", l)]
open(out, "w", encoding="utf-8").write("```{.log}\n" + "\n".join(garde) + "\n```\n")
ver = dict(m.groups() for m in (re.match(r"(\S+)\s+\S*git\d+\.([0-9a-f]+)", l) for l in L) if m)
jour = next((l.split()[1][:10] for l in L if l.startswith("date_utc: ")), "date not recorded")
n = int(re.search(r"(\d+) calls out of", garde[-1]).group(1)); appels = {1: "one call", 2: "two calls", 3: "three calls"}.get(n, "%d calls" % n)
s = open(qmd, encoding="utf-8").read()
if "logs/free-verdict.md" in s: print("the deck already has the slide of the free ROM"); sys.exit(0)
SLIDE = """## The whole phone, on the free ROM

::: {.hl mark="VERDICT: OK"}
{{< include logs/free-verdict.md >}}
:::
<p class="src">demos/free-call/logs/verdict.log · osmo-all &#45;&#45;rom-free pbx, from the PPA: c54x-exe %s, qosmo %s · talk.sh demo free-call · %s</p>

- The same test as for TI's ROM, only the ROM changes: location update, %s, voice down out of the free vocoder, a 1 kHz tone up and back through the echo [VERIFIED]{.tag}
- Full Rate speech. Emulated: the free ROM has not run on a real chip

::: {.notes}
Look at the last line: VERDICT OK.
The same test as in chapter 4, and only the ROM changes. No TI code in the DSP. The phone registers, it calls, and the voice works both ways, on a stock Osmocom network.
It is Full Rate, and it is emulated: I have not run it on a real chip.
You can install it and check it yourself.
:::


""" % (ver.get("c54x-exe", "?"), ver.get("qosmo", "?"), jour, appels)
def une(a, b):
    global s
    if s.count(a) != 1: sys.exit("talk.sh: talk.qmd has changed, found %d times instead of once: %s" % (s.count(a), a))
    s = s.replace(a, b)
une("## The price\n", SLIDE + "## The price\n")
une("On the whole phone, LU and call: [OPEN]{.tag .open}", "On the whole phone, LU, calls, voice both ways [VERIFIED]{.tag}")
une("On the whole phone, a location update and a call: not shown yet.", "And the whole phone runs on it: location update, calls, voice both ways.")
une("dspcon -r /opt/GSM/c54x_exe/rom-libre/images      # free mode: the free ROM, shipped in c54x-exe (whole phone: open)",
    "sudo osmo-all stop; sudo osmo-all --rom-free pbx tmux   # free mode: the whole phone on the free ROM, no TI ROM needed")
# call 1 600 is answered by Asterisk: osmo-all starts it with « pbx » only
une("sudo osmo-all tmux                                # everything, one tmux session", "sudo osmo-all pbx tmux                            # everything, one tmux session (pbx: the 600)")
open(qmd, "w", encoding="utf-8").write(s)
print("the deck: free ROM verified, take of", jour)
PY
}
slides() {
  say "the slides, with the new takes"
  deck_libre || { KO=1; BILAN+=("KO|slides|talk.qmd could not follow the take of free-call"); return; }
  if "$D/make-all.sh" sync slides 2>&1 | tee "$JOURNAL/slides.log" && [ -s "$T/quarto/talk.html" ]; then
    if [ $NODEMOS = 1 ]; then      # the talk made with these takes alone: what has no take yet is said
      local f m=""
      while IFS= read -r f; do [ -s "$T/quarto/$f" ] || m+=" ${f##*/}"; done < <(grep -oE '(demos|screens)/[A-Za-z0-9/_.-]+\.(mp4|png)' "$T/quarto/talk.html" | sort -u)
      [ -z "$m" ] && BILAN+=("OK|slides|file://$T/quarto/talk.html") || { SAUT=1; BILAN+=("SKIP|slides|file://$T/quarto/talk.html, without:$m"); }
      return
    fi
    BILAN+=("OK|slides|file://$T/quarto/talk.html")
    echo; echo "to put it in your repository, once you have looked at it:"
    echo "  cd $T && cp quarto/talk.qmd quarto/talk.html quarto/texte-fr.md $SRC/quarto/ && cp script.txt $SRC/ && cp -rT quarto/logs $SRC/quarto/logs"
    local x; for x in "$D"/*/logs; do x=$(basename "$(dirname "$x")")      # the takes that are not in the repository yet
      diff -rq "$D/$x/logs" "$SRC/quarto/demos/$x/logs" >/dev/null 2>&1 || echo "  cp -rT quarto/demos/$x $SRC/quarto/demos/$x"; done
  else KO=1; BILAN+=("KO|slides|$JOURNAL/slides.log"); fi
}
suivre() { [ $SEC = 1 ] || [[ " ${BILAN[*]}" != *" OK|"* ]] || slides; }      # a good take: the slides follow it
fin() { bilan; [ $KO = 1 ] && exit 1; [ $SAUT = 1 ] && exit 3; exit 0; }

ARGS=("$@"); SEC=0; NODEMOS=0; A=()
for a in "$@"; do case $a in -n|--dry-run) SEC=1 ;; --no-demos) NODEMOS=1 ;; *) A+=("$a") ;; esac; done
set -- "${A[@]:-list}"; CMD=$1; shift
[ $NODEMOS = 0 ] || case $CMD in demo|cold|bench|all) ;; *) err "--no-demos goes with demo, cold, bench or all"; exit 2 ;; esac
T=$WORK/talk; [ $NODEMOS = 0 ] || T=$WORK/no-demos/talk      # the copy of the talk everything runs in
case $CMD in
  -h|--help|help) sed -n '2,/^set -uo/{/^set -uo/!p}' "$SELF" | sed 's/^# \{0,1\}//' ;;
  list) printf '%-10s  %-10s  %-24s %s\n' NAME NEEDS CHAPTER SHOWS
        printf '%s\n' "$DEMOS" | awk -F'|' '{ printf "%-10s  %-10s  %-24s %s\n", $1, $2, $3, $4 }'
        echo; echo "./talk.sh --help: the commands" ;;
  verify) trouver_talk || exit 1
        for n in $(noms all); do k=$n; [ "$n" != verdict ] || [ -d "$SRC/quarto/demos/verdict" ] || k=verdict-deck
          if p=$(preuve "$SRC/quarto/demos" "$k"); then BILAN+=("OK|$n|$p")
          else case $p in "no take"*) SAUT=1; BILAN+=("SKIP|$n|$p") ;; *) KO=1; BILAN+=("KO|$n|$p") ;; esac; fi; done; fin ;;
  deck) trouver_talk || exit 1; H=$SRC/quarto/talk.html; [ -s "$H" ] || { err "no $H"; exit 1; }
        while IFS= read -r f; do [ -s "$SRC/quarto/$f" ] || { err "missing in the deck: $f"; KO=1; }; done \
          < <(grep -oE '(demos|screens)/[A-Za-z0-9/_.-]+\.(mp4|png)' "$H" | sort -u)
        [ $KO = 0 ] || exit 1
        echo "every video and picture is there. The talk: file://$H"
        if [ -n "${DISPLAY:-}${WAYLAND_DISPLAY:-}" ] && have xdg-open && [ "$(id -u)" != 0 ]; then xdg-open "$H" >/dev/null 2>&1 & fi ;;
  create-deck) trouver_talk || exit 1; Q=$SRC/quarto
        [ "$(id -u)" != 0 ] || { err "create-deck: not as root, the rendered files would belong to root"; exit 1; }
        have quarto || { err "quarto is not installed (the deck is rendered with Quarto 1.5): https://quarto.org/docs/get-started/"; exit 1; }
        # the takes: the commit of the demos the talk names. No network: the takes already here are used
        [ ! -e "$SRC/.git" ] || git -C "$SRC" submodule update --init quarto/demos \
          || err "the demos submodule was not updated (no network?): the takes already in $Q/demos are used"
        say "the numbers, read from the logs of the takes"
        ( cd "$Q" && python3 -I tools/values.py ) || { err "tools/values.py stopped: talk.qmd is left as it was"; exit 1; }
        say "the script, read from the notes"
        ( cd "$Q" && python3 -I tools/script.py ) || err "tools/script.py failed: script.txt is left as it was"
        say "the deck, rendered from talk.qmd"
        ( cd "$Q" && quarto render talk.qmd ) || { err "quarto render talk.qmd failed"; exit 1; }
        if [ "${1:-}" = fr ]; then
          say "talk2: the same slides, the French text under each one"
          ( cd "$Q" && python3 -I tools/talk2.py && quarto render talk2.qmd ) \
            || { KO=1; err "talk2 was not rendered: texte-fr.md needs one « ### title » block per slide, in the order of talk.qmd"; }
        fi
        # on stage there is no network: what the page would fetch is said here, not found there
        while IFS= read -r l; do err "the deck fetches this from the network: $l"; KO=1; done \
          < <(grep -oE '<(script|link|img|video|source|iframe)[^>]*(src|href)="https?://[^"]+"' "$Q/talk.html" | grep -oE 'https?://[^"]+' | sort -u)
        "$SELF" deck || KO=1
        [ $KO = 0 ] || exit 1 ;;
  check) magnetite_la; for n in $(noms all); do m=$(manque "$n")
          [ -z "$m" ] && BILAN+=("OK|$n|can run") || { SAUT=1; BILAN+=("SKIP|$n|missing: $m"); }; done
        [ "$(id -u)" = 0 ] || echo "(not root: the TI ROM, in /root/.cache, is not looked for)"
        mapfile -t p < <(paquets $(noms all))
        [ ${#p[@]} -eq 0 ] || echo "to install (demo, cold, bench and all do it themselves): ${p[*]}"
        echo "disk: $(df -h --output=avail "$CHEZ" | tail -1 | tr -d ' ') free; $(nproc) cores"; fin ;;
  install) noble || { err "Ubuntu 24.04 only"; exit 1; }
        racine "${ARGS[@]}"; set -e
        apt-get update; ppa
        apt-get install -y osmo-all osmo-grgsm asterisk git xvfb xterm fonts-dejavu-core xdotool x11-utils ffmpeg tmux gdb-multiarch \
          sox pulseaudio-utils python3-gi python3-gi-cairo python3-cairo gir1.2-gtk-3.0
        have docker || apt-get install -y docker.io      # a docker-ce already there stays
        docker buildx version >/dev/null 2>&1 || apt-get install -y docker-buildx
        dspcon --dl-rom-web; qosmocon --dl-l1-web; echo "installed: sudo ./talk.sh check" ;;
  demo) [ $# -gt 0 ] || { err "which one? ./talk.sh list"; exit 2; }
        [ $SEC = 1 ] || racine "${ARGS[@]}"; demos "$@"; suivre; fin ;;
  cold|bench) [ $SEC = 1 ] || racine "${ARGS[@]}"; demos $(noms $CMD); suivre; fin ;;
  slides) racine "${ARGS[@]}"; demos; slides; fin ;;
  all)  [ $SEC = 1 ] || racine "${ARGS[@]}"; demos $(noms cold) $(noms bench); [ $SEC = 1 ] || slides; fin ;;
  stop) racine "${ARGS[@]}"; osmo-all stop; son_retire ;;
  *) err "unknown command: $CMD (./talk.sh --help)"; exit 2 ;;
esac

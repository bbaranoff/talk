#!/usr/bin/env bash
# make-all.sh: everything the talk shows, rebuilt from the recordings, or re-recorded first.
#   sudo ./make-all.sh                 images from blank, re-record the demos, then MP4s, logs, excerpts, slides, deck video
#   sudo ./make-all-blank.sh [STEP...] the same inside a blank ubuntu:24.04 container (only Docker needed on the host)
#   sudo ./make-all.sh --mp4           no recording: MP4s again from the existing casts and audio, then the rest
#   sudo ./make-all.sh STEP...         only these steps, in this order (images = images-omo + images-demo2)
# TODO [2026-11-09]: the coverage step (ROM or host, step by step) is not run here; the deck uses the 16 Oct 2026 campaign
#   table (quarto/logs/couverture-20261016.txt). It needs /opt/GSM/tests in the image: osmo-operator build, or tests cloned into mini.
# Steps:  images-omo images-demo2 (from blank, no cache)  rec-demo1 rec-demo2 rec-fft-qc rec-toa23 rec-dsp rec-arm rec-dsp-onoff rec-dsp-dump   (recordings, Docker)
#         rec-uplink: not by default; the bonus video is recorded by the speaker (osmo/uplink-live.sh)
#         mp4    every MP4 from its cast + audio: callouts (key lines large, headings in English), each typed
#                command at least 0.5 s on screen (cast_speedup.py --cmd-hold), sound in sync
#         sync   videos, casts, logs, audio and scripts into the talk repo; the logs the slides quote into quarto/logs
#         slides tools/excerpts.sh (tools/rom-a5.sh if the ROM dump is there), tools/values.py (the numbers of the slides, from the takes), tools/script.py, quarto render
#         video  the deck as a video (tools/deck-video.py): 5 s per step, demo videos in full with their sound,
#                in the deck's navigation order -> /opt/GSM/demos/deck/videos/deck.mp4
# Not here: the uplink bonus (the speaker says hello 40c3: osmo/uplink-live.sh), logs/demo2-core.txt (MSC/HLR VTY dump of a second demo2 run).
# Blank Ubuntu 24.04: each step installs only what it needs, when it needs it (need.sh): Docker, asciinema and
# tmux to record, agg and ffmpeg for the MP4s, Quarto for the slides, playwright + chromium for the deck video.
set -euo pipefail
export LC_ALL=C.UTF-8
D=$(cd "$(dirname "$0")" && pwd); . "$D/need.sh"
# the talk repo: the grandparent when this is the talk's submodule (talk/quarto/demos), otherwise TALK
# (default /home/nirvana/talk)
if [ -f "$D/../talk.qmd" ]; then TALK=$(cd "$D/../.." && pwd); else TALK=${TALK:-/home/nirvana/talk}; fi; Q=$TALK/quarto
REC="rec-demo1 rec-demo2 rec-fft-qc rec-toa23 rec-dsp rec-arm rec-dsp-onoff rec-dsp-dump"
case "${1:-}" in
  "") STEPS="images-omo images-demo2 $REC mp4 sync slides video" ;;
  --mp4) STEPS="mp4 sync slides video" ;;
  *) STEPS="$*" ;;
esac
STEPS=$(echo " $STEPS " | sed 's/ images / images-omo images-demo2 /; s/^ //; s/ $//')
say() { printf '\n\033[1;36m===== %s  %s\033[0m\n' "$(date '+%F %T')" "$*"; }
# Everything this run prints (each step, each recorder, ffmpeg, quarto, the deck video) also goes to
# LOGDIR/make-all-<date>-<steps>.log; at the end each demo's own logs are copied next to it.
LOGDIR=${LOGDIR:-$D/worklog}; mkdir -p "$LOGDIR"
RUNLOG="$LOGDIR/make-all-$(date +%Y%m%d-%H%M%S)-$(echo "$STEPS" | tr ' ' '+' | cut -c1-60).log"
exec > >(tee -a "$RUNLOG") 2>&1
echo "make-all.sh $STEPS  (log: $RUNLOG)"
trap 'rc=$?; for d in demo1 demo2 fft-qc toa23 dsp arm dsp-onoff grgsm-iq; do [ -d "$D/$d/logs" ] && mkdir -p "$LOGDIR/demos/$d" && cp -a "$D/$d/logs/." "$LOGDIR/demos/$d/" 2>/dev/null; done; echo "exit $rc; logs: $RUNLOG and $LOGDIR/demos/"; owner "$LOGDIR"; exit $rc' EXIT

mp4_toa23() { (cd "$D/toa23" && ../cast2mp4.sh casts/toa23.cast videos/toa23.mp4); }
mp4_verdict() { # the two calls of verif.sh, on the cast's clock (logs/verdict-times.env: T_CALL1, T_CALL2)
  (cd "$D/dsp" && . logs/verdict-times.env && python3 -I - "$T_CALL1" "$T_CALL2" <<'E'
import array, sys, wave
t1, t2 = float(sys.argv[1]), float(sys.argv[2])
a1 = array.array("h", open("audio/appel1.raw", "rb").read()); a2 = array.array("h", open("audio/appel2.raw", "rb").read())
n = int(round((t2 - t1) * 8000)) + len(a2); o = array.array("h", bytes(2 * n))
o[0:len(a1)] = a1[:n]; d = int(round((t2 - t1) * 8000)); o[d:d + len(a2)] = a2
w = wave.open("audio/verdict-calls.wav", "wb"); w.setnchannels(1); w.setsampwidth(2); w.setframerate(8000); w.writeframes(o.tobytes()); w.close()
E
   D1=$(python3 -I -c 'import wave; w=wave.open("audio/verdict-calls.wav"); print("%.3f" % (w.getnframes()/8000))')
   E=$(awk -v a="$T_CALL1" -v b="$D1" 'BEGIN{printf "%.3f", a+b}')
   KEEP="$T_CALL1:$E" AUDIO=audio/verdict-calls.wav AUDIO_AT="$T_CALL1" ../cast2mp4.sh casts/dsp.cast videos/verdict.mp4)
}
mp4_demo2() {
  (cd "$D/demo2" && . logs/demo2-times.env && rel() { awk -v a="$1" -v b="$T_CAST0" 'BEGIN{printf "%.3f", a-b}'; }
   VOICE=$(ls audio/*.voix.wav | tail -1)
   CALLOUTS=callouts.tsv KEEP="$(rel "$T_VOICE0"):$(rel "$T_VOICE1")" AUDIO="$VOICE" AUDIO_AT="$(rel "$T_VOICE0")" \
     ../cast2mp4.sh casts/demo2.cast videos/demo2.mp4)
}
cpif() { [ -e "$1" ] && cp "$1" "$2" && echo "  $1 -> $2" || echo "  (absent: $1)"; }

for s in $STEPS; do
  case $s in
    images-omo)
      # From blank: no layer from the cache, base images pulled again. osmo-minioperator is built from the
      # public repos (BUILD_DEB=1: qosmo and c54x_exe compiled at QOSMO_REF / C54X_EXE_REF, default: their
      # tag 40c3), calypso-demo2 by its build.sh. demo1 and toa23 start from ubuntu:24.04 in their own scripts.
      say "images from blank (docker build --no-cache --pull)"
      need_docker; need_apt git ca-certificates
      QREF=${QOSMO_REF:-40c3}
      CREF=${C54X_EXE_REF:-40c3}
      OREF=${OMO_REF:-$(git ls-remote https://github.com/bbaranoff/osmo-minioperator HEAD | cut -f1)}
      echo "  osmo-minioperator $OREF, qosmo $QREF, c54x_exe $CREF"
      W=$(mktemp -d); git init -q "$W/omo"; git -C "$W/omo" fetch -q --depth 1 https://github.com/bbaranoff/osmo-minioperator "$OREF"; git -C "$W/omo" checkout -q FETCH_HEAD
      docker build --no-cache --pull -t osmo-minioperator:latest --build-arg BUILD_DEB=1 \
        --build-arg QOSMO_REF="$QREF" --build-arg C54X_EXE_REF="$CREF" "$W/omo"
      rm -rf "$W" ;;
    images-demo2)
      say "image calypso-demo2 from blank (demo2/build/build.sh --no-cache)"
      need_docker; need_apt git python3 ca-certificates
      "$D/demo2/build/build.sh" --no-cache ;;
    rec-demo1)     say "record: demo1 (virt_calypso boot + install)"; "$D/demo1/replay_all.sh" ;;
    rec-demo2)     say "record: demo2 (qemu-calypso, shunt)"; "$D/demo2/run.sh" ;;
    rec-fft-qc)    say "record: fft-qc (shunt + live I/Q)"; "$D/fft-qc/run.sh" ;;
    rec-toa23)     say "record: toa23 (magic 23, cold)"; "$D/toa23/run.sh" ;;
    rec-dsp)       say "record: dsp (verdict, osmo-minioperator)"; "$D/dsp/run.sh" ;;
    rec-arm)       say "record: arm (hello a 40c3 under gdb, TI mode: qosmocon + dspcon)"; "$D/ti/run.sh" arm ;;
    rec-dsp-onoff) say "record: dsp-onoff (the DSP on, off, on: harvard.sh)"; "$D/ti/run.sh" dsp-onoff ;;
    rec-dsp-dump) say "record: dsp-dump (the DSP dumps its ROM, diff with a real phone)"; SANS_RESEAU=1 "$D/ti/run.sh" dsp-dump ;;
    rec-grgsm-iq)  say "record: grgsm-iq (gr-gsm mode, live I/Q)"; "$D/grgsm-iq/run.sh" ;;
    rec-screens)   say "screens: the phone in its skin"; "$D/screens/c123.sh" rssi; "$D/screens/c123.sh" magnetite ;;
    rec-uplink)
      # The uplink bonus with no one at the microphone: osmo/hello40c3.wav (the speaker's own "hello 40c3", 1.8 s,
      # from the first live take) is played into the phone's microphone when Asterisk enters Echo()
      # (echotest.py -f). Then uplink-mp4.sh: the GSM uplink only, cut to the hello.
      say "record: uplink (hello 40c3 played into the phone's microphone)"
      need_rec; need_image_omo
      C=omo-uplink; docker rm -f "$C" >/dev/null 2>&1 || true
      docker run -d --name "$C" --init --cap-add NET_ADMIN --cap-add SYS_NICE --cap-add SYS_PTRACE --device /dev/net/tun osmo-minioperator:latest sleep infinity >/dev/null
      docker cp "$D/osmo/hello40c3.wav" "$C:/root/hello40c3.wav"; docker cp "$D/osmo/echotest.py" "$C:/root/echotest.py"
      # the stack and the test in ONE docker exec session: the local PulseAudio that run-dsp.sh starts does not
      # survive the end of a detached exec (parec: "Connection refused")
      script -qec "docker exec -it $C bash -c 'cd /opt/GSM/osmo-minioperator && INSNS=120000 ./run-dsp.sh > /tmp/run-dsp.out 2>&1 \
        && for i in \$(seq 240); do grep -aq \"LOCATION UPDATING ACCEPT\" /tmp/c54x-pont/mobile.log && break; sleep 1; done \
        && sleep 20 && python3 /root/echotest.py -f /root/hello40c3.wav --duree 6 --rec /root/echo'" /dev/null || true
      TALK_DEMOS=$D "$D/osmo/uplink-mp4.sh" "$C" /root/echo
      docker cp "$C:/tmp/c54x-pont/mobile.log" "$D/uplink/mobile.log" 2>/dev/null || true
      docker rm -f "$C" >/dev/null ;;
    mp4)
      say "MP4s"
      CMD_HOLD=3 "$D/cast2mp4.sh" "$D/demo1/casts/boot.cast" "$D/demo1/videos/boot.mp4"   # boot: each command 3 s on screen
      "$D/cast2mp4.sh" "$D/demo1/casts/install.cast" "$D/demo1/videos/install.mp4"
      mp4_demo2
      "$D/osmo/mp4.sh" fft-qc; mp4_toa23; mp4_verdict; for d in arm dsp-onoff; do "$D/ti/run.sh" "$d" --mp4-only; done ;;
    sync)
      say "sync into $TALK"; need_apt rsync
      cpif "$D/demo1/logs/boot.log" "$Q/logs/demo1-boot.log"
      for f in mobile.log start.log grgsm.out; do cpif "$D/demo2/logs/demo2-$f" "$Q/logs/demo2-$f"; done
      cpif "$D/toa23/logs/toa.log" "$Q/logs/toa23-toa.log"; cpif "$D/toa23/logs/summary.txt" "$Q/logs/toa23-summary.txt"
      cpif "$D/dsp/logs/dsp.log" "$Q/logs/verdict-dsp.log"
      owner "$Q/logs" ;;
    slides)
      say "slides"
      need_quarto; need_py
      (cd "$Q" && { [ -e "${PROM0:-/opt/GSM/calypso_dsp.PROM0.bin}" ] && tools/rom-a5.sh || echo "  rom-a5.sh skipped (no ROM dump here)"; }
       tools/excerpts.sh && { [ ! -f tools/values.py ] || python3 -I tools/values.py; } && python3 -I tools/script.py && quarto render talk.qmd) ;;
    video)
      say "deck video"
      need_playwright; need_ffmpeg
      mkdir -p "$D/deck/videos"
      (cd "$Q" && "$PW_PYTHON" tools/deck-video.py "$D/deck/videos/deck.mp4" 5); owner "$D/deck" ;;
    *) echo "unknown step: $s"; exit 1 ;;
  esac
done
say "done: $STEPS"

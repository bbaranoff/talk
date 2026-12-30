#!/usr/bin/env bash
# record-host.sh: the boot, recorded on the bench host itself (not in Docker), as typed by hand:
#   root@swift:~/virt_calypso# ./boot.sh
# with a pause on each of the two blocks the machine prints: QEMU's TRX bridge up to
# « QEMU CALYPSO LOADER ALIVE », then the firmware's hello world up to « entering interrupt loop ».
#   ./record-host.sh            casts/boot.cast, logs/boot.log, casts/BOOT_VERSIONS.txt, videos/boot.mp4
# PAUSE (default 5 s) on each block; VC (default ~/virt_calypso, its boot.sh, its QEMU in ~/qemu/build).
# The MP4: cast2mp4.sh (agg and ffmpeg through need.sh), all of it in real time (KEEP), pauses included.
set -euo pipefail
HERE=$(cd "$(dirname "$0")" && pwd); D=$(dirname "$HERE")
VC=${VC:-$HOME/virt_calypso}; PAUSE=${PAUSE:-5}
mkdir -p "$D/casts" "$D/logs" "$D/videos"
SC=$(mktemp); trap 'rm -f "$SC"' EXIT
cat > "$SC" <<SCENE
cd "$VC"
sleep 1
printf '\033[1;31mroot@$(hostname -s)\033[0m:\033[1;34m~/virt_calypso\033[0m# '; sleep 1
for c in . / b o o t . s h; do printf %s "\$c"; sleep 0.08; done; echo; sleep 0.5
# the console of the machine, line by line; a pause after each block, then QEMU is stopped
./boot.sh < /dev/null 2>&1 | while IFS= read -r l; do
  printf '%s\n' "\$l"
  case "\$l" in
    *"QEMU CALYPSO LOADER ALIVE"*) sleep $PAUSE ;;
    *"entering interrupt loop"*)   sleep $PAUSE; pkill -x -P \$\$ qemu-system-arm 2>/dev/null; pgrep -f "calypso-high.*hello_world" >/dev/null && kill \$(pgrep -f "calypso-high -cpu arm946 -kernel $VC/compal_e88/hello_world") 2>/dev/null; break ;;
  esac
done
printf '\033[1;31mroot@$(hostname -s)\033[0m:\033[1;34m~/virt_calypso\033[0m# '; sleep 2; echo
SCENE
asciinema rec --overwrite -q --cols 80 --rows 30 -c "bash $SC" "$D/casts/boot.cast"
asciinema cat "$D/casts/boot.cast" | sed 's/\x1b\[[0-9;]*m//g; s/\r$//' > "$D/logs/boot.log"
{
  echo "date_utc:            $(date -u +%Y-%m-%dT%H:%M:%SZ)"
  echo "host:                the bench host ($(. /etc/os-release; echo "$PRETTY_NAME")), not a container"
  echo "virt_calypso:        $(git -C "$VC" remote get-url origin) @ $(git -C "$VC" rev-parse HEAD)"
  echo "qemu:                $(git -C "$HOME/qemu" remote get-url origin 2>/dev/null) @ $(git -C "$HOME/qemu" rev-parse HEAD 2>/dev/null)"
  echo "qemu_version:        $("$HOME/qemu/build/qemu-system-arm" --version | head -1)"
  echo "firmware:            virt_calypso/compal_e88/hello_world.highram.elf sha256=$(sha256sum "$VC/compal_e88/hello_world.highram.elf" | cut -d' ' -f1)"
  echo "asciinema:           $(asciinema --version)"
  echo "command:             ./boot.sh (record-host.sh: a pause of ${PAUSE} s on each block)"
  echo "boot.cast sha256:    $(sha256sum "$D/casts/boot.cast" | cut -d' ' -f1)"
  echo "boot.log sha256:     $(sha256sum "$D/logs/boot.log" | cut -d' ' -f1)"
} > "$D/casts/BOOT_VERSIONS.txt"
rc=0
for s in "TRX bridge ready" "QEMU CALYPSO LOADER ALIVE" "entering interrupt loop"; do
  grep -qF "$s" "$D/logs/boot.log" && echo "OK   $s" || { echo "MISSING $s"; rc=1; }
done
[ $rc = 0 ] && KEEP=0:9999 IDLE=$((PAUSE + 1)) "$D/../cast2mp4.sh" "$D/casts/boot.cast" "$D/videos/boot.mp4"
exit $rc

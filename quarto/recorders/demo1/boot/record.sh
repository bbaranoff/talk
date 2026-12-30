#!/usr/bin/env bash
# Runs in the container: records boot.sh, exports the log, notes the versions.
set -uo pipefail
CASTS=/root/casts LOGS=/root/logs
mkdir -p "$CASTS" "$LOGS"
cd /root/virt_calypso

# The boot command by command (boot-steps.sh: each one shown, 3 s, then run), not ./boot.sh in one go
asciinema rec --overwrite -q --cols 80 --rows 24 \
  -c "/root/boot-steps.sh" "$CASTS/boot.cast"

# Raw output extracted from the cast itself (same run), line endings CRLF -> LF
asciinema cat "$CASTS/boot.cast" | sed 's/\r$//' > "$LOGS/boot.log"

{
  echo "date_utc:            $(date -u +%Y-%m-%dT%H:%M:%SZ)"
  echo "image_id:            ${IMAGE_ID:-unknown}"
  echo "image_tag:           ${IMAGE_TAG:-unknown}"
  echo "base_image:          ubuntu:24.04 (${BASE_DIGEST:-digest unknown})"
  echo "virt_calypso:        $(git -C /root/virt_calypso remote get-url origin) @ $(git -C /root/virt_calypso rev-parse HEAD)"
  echo "qemu:                $(git -C /root/qemu remote get-url origin) @ $(git -C /root/qemu rev-parse HEAD)"
  echo "qemu_version:        $(/root/qemu/build/qemu-system-arm --version | head -1)"
  echo "firmware:            virt_calypso/compal_e88/hello_world.highram.elf (versioned binary) sha256=$(sha256sum compal_e88/hello_world.highram.elf | cut -d' ' -f1)"
  echo "asciinema:           $(asciinema --version)"
  echo "gcc:                 $(gcc --version | head -1)"
  echo "command:             asciinema rec -c /root/boot-steps.sh /root/casts/boot.cast (the qemu-system-arm command of boot.sh, step by step)"
  echo "boot.cast sha256:    $(sha256sum "$CASTS/boot.cast" | cut -d' ' -f1)"
  echo "boot.log sha256:     $(sha256sum "$LOGS/boot.log" | cut -d' ' -f1)"
} > "$CASTS/BOOT_VERSIONS.txt"

rc=0
for s in "TRX bridge ready" "QEMU CALYPSO LOADER ALIVE" "entering interrupt loop"; do
  if grep -qF "$s" "$LOGS/boot.log"; then echo "OK   $s"; else echo "MISSING $s"; rc=1; fi
done
exit $rc

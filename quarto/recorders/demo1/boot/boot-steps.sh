#!/usr/bin/env bash
# boot-steps.sh: the boot, command by command, as typed by hand (recorded by record.sh under asciinema).
# Each command is shown with its prompt, then PAUSE seconds (default 3) before it runs, so it can be read.
cd /root/virt_calypso
PAUSE=${PAUSE:-3}
step() { printf '\033[1;32mroot@virt_calypso:~/virt_calypso#\033[0m %s\n' "$*"; sleep "$PAUSE"; eval "$@"; echo; }
step '~/qemu/build/qemu-system-arm --version | head -1'
step '~/qemu/build/qemu-system-arm -M help | grep calypso'
step 'sha256sum compal_e88/hello_world.highram.elf'
step 'timeout --foreground 30 ~/qemu/build/qemu-system-arm -M calypso-high -cpu arm946 -kernel compal_e88/hello_world.highram.elf -display none -serial stdio -monitor none'

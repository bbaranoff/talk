#!/usr/bin/env bash
# scene.sh: what demos/rom-libre/videos/rom-libre.mp4 shows, run by run.sh inside a blank ubuntu:24.04 under asciinema.
# Every command is printed with a prompt before it runs. Pinned refs come from run.sh (environment).
set -eo pipefail
run() { printf '\033[1;32m$\033[0m %s\n' "$*"; eval "$@"; }
say() { printf '\n\033[1;36m# %s\033[0m\n' "$*"; }
fetch() { git init -q "$2" && git -C "$2" fetch -q --depth 1 "https://github.com/$1" "$3" && git -C "$2" checkout -q FETCH_HEAD \
          && echo "$1 $(git -C "$2" log -1 --format='%h %ad' --date=short)"; }
W=${W:-/w}; mkdir -p "$W"; cd "$W"
say "the sources: public repositories, pinned"
run fetch bbaranoff/c54x_exe c54x_exe "$C54X_EXE_REF"
run fetch bbaranoff/qosmo qosmo "$QOSMO_REF"
run fetch osmocom/osmocom-bb osmocom-bb "$OSMOCOM_BB_REF"
run fetch bbaranoff/osmo-ppa osmo-ppa "$OSMO_PPA_REF"
say "libosmocore: Ubuntu 24.04 has 1.7, too old for TCH/F9.6; the commit of the PPA"
run "read -r _ url sha < <(grep ^libosmocore osmo-ppa/c54x/SOURCES); echo \$sha"
run "git init -q libosmocore && git -C libosmocore fetch -q --depth 1 \$url \$sha && git -C libosmocore checkout -q FETCH_HEAD"
echo 1.12.1 > libosmocore/.tarball-version     # as the PPA does: a shallow clone has no tag to name its version
run "(cd libosmocore && autoreconf -fi && ./configure --disable-doxygen --disable-pcsc --disable-libusb --disable-libmnl --disable-uring --disable-gnutls --disable-systemd-logging --disable-utilities --disable-gb --disable-external-tests && make -j\$(nproc) install && ldconfig) > libosmocore.log 2>&1 || { tail -20 libosmocore.log; false; }"
run pkg-config --modversion libosmocoding
say "GNU binutils for the TI C54x, from Ubuntu's binutils-source (2.42)"
run tar xf /usr/src/binutils/binutils-2.42.tar.xz
run "mkdir tic54x && cd tic54x && ../binutils-2.42/configure --target=tic54x-coff --disable-nls --disable-werror --disable-gdb --disable-sim MAKEINFO=true >/dev/null 2>&1 && make -j\$(nproc) all-gas all-binutils all-ld MAKEINFO=true >/dev/null 2>&1 && cd .."
run "tic54x/gas/as-new --version | head -1"
export TIC54X_BUILD=$W/tic54x
say "the free ROM: assembled from c54x_exe/rom-libre (rom.s, vocodeur.s)"
run wc -l c54x_exe/rom-libre/rom.s c54x_exe/rom-libre/vocodeur.s
run sh c54x_exe/rom-libre/construire.sh rom
run cat rom/SHA256SUMS
run "diff rom/SHA256SUMS osmo-ppa/c54x/rom-libre-images/SHA256SUMS && echo same bytes as the images published in osmo-ppa"
say "the bench: the ARM and the BTS simulated, the free ROM on the C54x interpreter"
M="QOSMO=$W/qosmo OSMOBB=$W/osmocom-bb/src/target/firmware"
run "make -s -C c54x_exe dsp_tester $M 2>&1 | { grep -v lto-wrapper || true; }; test -x c54x_exe/dsp_tester"
run "c54x_exe/dsp_tester --rom-dir rom --all > tester.log || true; grep -E '^\[' tester.log | cut -c1-78; tail -1 tester.log"
say "the vocoder against libgsm, 5000 frames each way"
run "env $M c54x_exe/tests/vocodeur.sh | { grep -E '^\[|^bilan' || true; } | cut -c1-78"
say "the price: cycles per frame, at 104 MHz"
run "c54x_exe/dsp_tester --rom-dir rom --cycles c54x_exe/tests/cycles/c54x_cycles.bin cycles.csv sb nb > /dev/null || true; python3 c54x_exe/tests/cycles/bilan.py cycles.csv 104 | cut -c1-78"

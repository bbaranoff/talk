#!/bin/bash
# install.sh - the GSM bench without radio (Osmocom network, emulated Calypso and DSP), Ubuntu 24.04
#
#   wget -qO- https://c54x.org/install.sh | sudo bash                  # osmo-all, the whole bench
#   wget -qO- https://c54x.org/install.sh | sudo bash -s -- osmo-dsp   # other packages of the PPA instead
#
# The same as by hand: the PPA ppa:pl4ystore/ppa, then osmo-banc-repo (Osmocom's own apt repository),
# then the packages. The apt repository of c54x.org is added behind the PPA: apt takes the highest
# version, so a package comes from there only while Launchpad is late. If it does not answer, all comes
# from Launchpad. The bench is not started. Safe to run again.
# The DSP ROM of TI and the layer 1 firmware are in no package: the two commands are printed at the end.
set -euo pipefail

K=/etc/apt/keyrings
PPA=https://ppa.launchpadcontent.net/pl4ystore/ppa/ubuntu
C54X=https://c54x.org/git/api/packages/c54x/debian
say()  { printf '\033[1;32m==>\033[0m %s\n' "$*"; }
warn() { printf '\033[1;33m[!]\033[0m %s\n' "$*" >&2; }
die()  { printf '\033[1;31m[x]\033[0m %s\n' "$*" >&2; exit 1; }
known() { grep -rqsF "$1" /etc/apt/sources.list /etc/apt/sources.list.d; }   # already an apt source
apt_() { apt-get -o DPkg::Lock::Timeout=300 "$@" </dev/null; }               # the script is on stdin: apt must not read it

ppa() {      # the key is checked against the fingerprint given by the API of Launchpad
    known ppa.launchpadcontent.net/pl4ystore/ppa && return 0
    local fpr
    fpr=$(curl -fsSL --retry 3 https://api.launchpad.net/1.0/~pl4ystore/+archive/ubuntu/ppa \
          | python3 -I -c 'import json,sys; print(json.load(sys.stdin)["signing_key_fingerprint"])') || die "Launchpad does not answer: try again"
    [[ "$fpr" =~ ^[0-9A-F]{40}$ ]] || die "the fingerprint of the PPA key cannot be read"
    curl -fsSL --retry 3 "https://keyserver.ubuntu.com/pks/lookup?op=get&options=mr&search=0x$fpr" -o "$K/pl4ystore.asc" || die "keyserver.ubuntu.com does not answer: try again"
    gpg --show-keys --with-colons "$K/pl4ystore.asc" 2>/dev/null | grep "^fpr:.*:$fpr:" >/dev/null || die "PPA key: not the expected fingerprint"
    echo "deb [signed-by=$K/pl4ystore.asc] $PPA noble main" > /etc/apt/sources.list.d/pl4ystore.list
}
mirror() {   # only if it answers and its signature is good
    known c54x.org/git/api/packages/c54x/debian && return 0
    local t ok=1; t=$(mktemp -d)
    if curl -fsSL -m 20 "$C54X/repository.key" -o "$t/key" 2>/dev/null \
       && curl -fsSL -m 20 "$C54X/dists/noble/InRelease" -o "$t/InRelease" 2>/dev/null \
       && gpg --batch --yes --dearmor -o "$t/key.gpg" "$t/key" 2>/dev/null \
       && gpgv --keyring "$t/key.gpg" "$t/InRelease" >/dev/null 2>&1; then
        install -m 644 "$t/key" "$K/c54x.asc"
        echo "deb [signed-by=$K/c54x.asc] $C54X noble main" > /etc/apt/sources.list.d/zz-c54x.list; ok=0
    fi
    rm -rf "$t"; return "$ok"
}

main() {     # called on the last line: a download cut halfway runs nothing
    case "${1:-}" in -h|--help) echo "usage: install.sh [package...]   (default: osmo-all)"; return 0 ;; esac
    [ "$(id -u)" = 0 ] || die "as root: wget -qO- https://c54x.org/install.sh | sudo bash"
    [ "$(. /etc/os-release; echo "${VERSION_CODENAME:-}")" = noble ] || die "the packages are for Ubuntu 24.04 (noble) only"
    [ "$(dpkg --print-architecture)" = amd64 ] || die "the packages are for amd64 only"
    [ $# -gt 0 ] || set -- osmo-all
    export DEBIAN_FRONTEND=noninteractive

    say "the package sources: ppa:pl4ystore/ppa, c54x.org behind it"
    apt_ update -qq
    apt_ install -y -qq ca-certificates curl gnupg gpgv python3 >/dev/null
    install -d -m 755 "$K"
    ppa
    mirror || warn "c54x.org does not answer: everything comes from Launchpad"
    apt_ update -qq
    apt_ install -y -qq osmo-banc-repo >/dev/null
    apt_ update -qq

    say "installing: $*  (a few minutes)"
    apt_ install -y "$@"

    say "installed. Next, once each (Ctrl-C if it keeps running):"
    echo "    sudo dspcon --dl-rom-web        # TI mode: the DSP ROM, from FreeCalypso"
    echo "    sudo qosmocon --dl-l1-web       # the layer 1 firmware"
    echo "then the bench, in one tmux session (it stops with: sudo osmo-all stop):"
    echo "    sudo osmo-all pbx tmux"
}
main "$@"

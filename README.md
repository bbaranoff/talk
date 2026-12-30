# Emulating the baseband

The talk given at 40C3, and everything needed to run its demos again. One phone, the TI Calypso of the Motorola C1xx,
emulated in QEMU (the ARM and its peripherals) with three ways to do the work of its DSP: gr-gsm in its place,
TI's own ROM executed by an interpreter ([c54x_exe](https://github.com/bbaranoff/c54x_exe)), or a free ROM written from scratch.

No radio is involved: the phone talks to an Osmocom network on the same computer.

## Look at the talk

```bash
git clone --recurse-submodules https://github.com/bbaranoff/talk
cd talk
./talk.sh deck       # opens quarto/talk.html, no network needed
./talk.sh verify     # checks the recorded takes against their own logs; runs nothing, no root
```

`script.txt` is the spoken text, slide by slide.

## Run the demos

Ubuntu 24.04. The bench is a set of packages (`ppa:pl4ystore/ppa`); Docker is only used as a blank Ubuntu for what is
rebuilt from source.

```bash
./talk.sh list                      # the demos, in the order of the talk
sudo ./talk.sh install              # the bench, from the PPA
sudo ./talk.sh check                # what this machine can run, and what is missing
sudo ./talk.sh demo magnetite       # one demo, or several names
sudo ./talk.sh all                  # all of them, then the slides with the new takes
sudo ./talk.sh stop                 # stops the bench
```

`quarto/demos` is a submodule. Without access to it (a plain `git clone`, the folder left empty), add `--no-demos`:
`sudo ./talk.sh all --no-demos` does not ask for it. It records every demo with the scripts of `quarto/recorders`, then
makes the talk with these takes, in `~/talk-work/no-demos/talk`. A video that has no take yet is named in the result.

`-n` before `demo`, `cold`, `bench` or `all` says what would run and runs nothing. `./talk.sh --help` has the rest.

| Demo | Mode | What it shows |
|---|---|---|
| `boot` | virt_calypso | the Calypso machine of QEMU boots an OsmocomBB firmware |
| `grgsm-iq` | gr-gsm | location update, call to 600, and the I/Q decoded by gr-gsm |
| `arm` | TI ROM | gdb stops the ARM, the firmware prints « hello a 40c3 » |
| `dsp-onoff` | TI ROM | the DSP paused in the middle of a call, then resumed |
| `rssi` | TI ROM | the OsmocomBB rssi firmware on the phone screen |
| `magnetite` | TI ROM | TI's own firmware registers, calls 600, reads a text message |
| `dsp-dump` | TI ROM | the DSP dumps its own ROM, compared with the dump of a real phone |
| `verdict` | TI ROM | location update, two calls, voice both ways |
| `uplink` | TI ROM | « hello 40c3 », from the phone to the network |
| `toa23` | blank Ubuntu | the « magic 23 », reproduced cold |
| `rom-libre` | blank Ubuntu | the free ROM built from source and tested |
| `free-call` | free ROM | the whole phone on the free ROM, same checks as `verdict` |
| `chaos` | free ROM | thirty absurd orders from the DSP during a call |
| `fake-cell` | free ROM | the DSP rewrites the cell identity, the firmware believes it |

- A demo is OK when its logs prove it, not because its script ended.
- The takes of this repository are never touched: everything runs in a copy, `~/talk-work` (`TALK_WORK`). The logs of
  each run are in `~/talk-work/logs/<date>/`, those of a failed demo in `failed/<demo>/`.
- `magnetite` needs a desktop: its window can be moved or covered during the take, not minimised. The bench runs it
  without encryption (A5/0).
- The demos need two virtual sound devices (`gsm_audio`, `gsm_mic`): the film records the phone alone, the tests play a
  known sound into its microphone. They exist during the demos only. Afterwards they are removed, and the bench that
  stays up uses the real loudspeaker and microphone (wear headphones: the microphone hears the loudspeaker).
- `demo`, `cold`, `bench` and `all` first install the apt packages the demos lack; `check` lists them. `magnetite-film`
  is in no package: it is taken from a clone of `osmo-ppa`.
- `install` downloads the TI ROM; it is not in this repository. The free-ROM demos do not use it.

## What is where

| Path | Content |
|---|---|
| `talk.sh` | the one command |
| `quarto/` | the slides (`talk.qmd` → `talk.html`) and their tools: [quarto/README.md](quarto/README.md) |
| `quarto/demos/` | submodule [bbaranoff/demos](https://github.com/bbaranoff/demos): recorders, logs, sound and videos |
| `quarto/recorders/` | copies of the recorders of `quarto/demos`, for `--no-demos` (`quarto/tools/recorders.sh` refreshes them) |
| `script.txt` | the spoken text |

`./talk.sh create-deck` builds the slides again (Quarto 1.5, not as root).

## Known limits

- TI's own firmware (Magnetite): its calls under A5/1 do not all go through; the demo runs in A5/0.
- GPRS on the emulated phone is in progress.

## If the BTS does not come up

`osmo-pcu` says `BTS not available`, or `osmo-bsc` says `Unable to find BTS configuration for 6010/0/0`: the BSC was
started by its package before the bench wrote its configuration. Fixed in `osmo-banc-operator` of 30 Dec 2026
(`sudo apt update && sudo apt upgrade`). With an older one, restart the network once, then launch the bench again:

```bash
sudo systemctl restart osmo-stp osmo-hlr osmo-mgw osmo-msc osmo-bsc osmo-ggsn osmo-sgsn osmo-sip-connector
```

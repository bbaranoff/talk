# ti/deux-terminaux.sh: sourced after ti/scene-lib.sh by the scenes that show only two terminals
# (chaos, fake-cell): the ARM's console left (the window « qosmocon » of the phone itself, so that
# harvard.sh finds it and colours it: OSMO_ALL_SESSION=rec, the scene's own tmux), the mobile's log
# right, raw, every line the mobile writes, in its own colours. The commands run out of frame, in the
# window « main »; what the viewer reads is the tmux status bar (cap).
#   ecrans      splits the window « qosmocon » with the mobile's log and shows it
#   cap TEXT    the caption, in the status bar
#   hlog F CMD  harvard.sh CMD, recorded to $W/F (script(1) keeps the colours; grep -a reads it)
#   lu F        $W/F without colours nor \r
ecrans() {
  tmux -L "$SOCK" split-window -h -d -t rec:qosmocon -l 50% "tail -n +1 -F $W/mobile.log | $COUPE 140"
  tmux -L "$SOCK" set -g status on
  tmux -L "$SOCK" set -g status-interval 1
  tmux -L "$SOCK" set -g status-style 'bg=#0b2a0b,fg=#ffd75f,bold'
  tmux -L "$SOCK" set -g status-left-length 300
  tmux -L "$SOCK" set -g status-right ''
  tmux -L "$SOCK" set -g window-status-format ''
  tmux -L "$SOCK" set -g window-status-current-format ''
  vue qosmocon
}
cap()  { tmux -L "$SOCK" set -g status-left " $* "; echo "$(date +%s.%N) cap $*" >> "$W/captions"; }
hlog() { local f=$1; shift; OSMO_ALL_LOGS=$W OSMO_ALL_SESSION=rec script -q -e -a -c "$HARVARD $*" "$W/$f" >/dev/null 2>&1 </dev/null || true; }
lu()   { sed 's/\x1b\[[0-9;]*m//g' "$W/$1" 2>/dev/null | tr -d '\r'; }

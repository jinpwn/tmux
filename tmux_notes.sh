#!/bin/sh
# Toggle a terminal-based notes/loot editor in its OWN tmux window.
#
#   First press : open a new window, mkdir <pane cwd>/notes, edit notes.md.
#   Press again : send save+quit, the window closes, you return to your shell.
#
# Override via env if needed:
#   NOTES_EDITOR    editor to use        (default: $EDITOR or vim)
#   NOTES_DIR_NAME  subdir name          (default: notes)
#   NOTES_FILE      filename inside it    (default: notes.md)
#   NOTES_WINDOW    window name           (default: notes)

cur="$1"                                   # #{pane_id} of the active pane
[ -n "$cur" ] || exit 0

ED="${NOTES_EDITOR:-${EDITOR:-vim}}"
DIR_NAME="${NOTES_DIR_NAME:-notes}"
FILE="${NOTES_FILE:-notes.md}"
WNAME="${NOTES_WINDOW:-notes}"

nw="$(tmux show-option -gqv @notes_window)"

# --- close path: a live notes window already exists ---
if [ -n "$nw" ] && tmux list-windows -F '#{window_id}' 2>/dev/null | grep -qx "$nw"; then
  npane="$(tmux list-panes -t "$nw" -F '#{pane_id}' | head -1)"
  case "$ED" in
    *nano*) tmux send-keys -t "$npane" C-o Enter C-x ;;       # nano: write-out, exit
    *)      tmux send-keys -t "$npane" Escape ':wq' Enter ;;  # vim/nvim/vi
  esac
  origin="$(tmux show-option -gqv @notes_origin)"
  tmux set-option -ug @notes_window
  tmux set-option -ug @notes_origin
  [ -n "$origin" ] && tmux select-window -t "$origin" 2>/dev/null
  exit 0
fi

# --- open path ---
# Anchor the notes dir to where this session started, not the pane's live cwd,
# so notes always land in the same place no matter where you cd to.
# Cache it in a session option on first use; prefer the session start path.
sess="$(tmux display-message -p -t "$cur" '#{session_name}')"
base="$(tmux show-option -t "$sess" -qv @notes_base)"
if [ -z "$base" ]; then
  base="$(tmux display-message -p -t "$cur" '#{session_path}')"
  [ -n "$base" ] || base="$(tmux display-message -p -t "$cur" '#{pane_current_path}')"
  [ -n "$base" ] || base="$HOME"
  tmux set-option -t "$sess" @notes_base "$base"
fi
dir="$base/$DIR_NAME"
mkdir -p "$dir" 2>/dev/null || { tmux display-message "cannot create $dir"; exit 1; }
file="$dir/$FILE"

origin_win="$(tmux display-message -p -t "$cur" '#{window_id}')"
new="$(tmux new-window -P -F '#{window_id}' -n "$WNAME" "cd \"$dir\"; exec $ED \"$file\"")"
tmux set-option -g @notes_window "$new"
tmux set-option -g @notes_origin "$origin_win"

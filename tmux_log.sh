#!/bin/sh
# Session-wide tmux logging. Logs EVERY pane/window to its own colored .log
# under ./tmux-logs/ in the dir where the session was opened. New panes and
# windows opened later are picked up automatically.
#
# Subcommands:
#   start   begin logging all panes in the current session
#   stop    stop logging all panes
#   toggle  start if stopped, stop if running   (default)
#   ensure  attach logging to any pane not yet piped (used by hooks)

cmd="${1:-toggle}"
sess="$(tmux display-message -p '#{session_name}')"
state="$(tmux show-option -t "$sess" -qv @logging)"

ensure() {
  logdir="$(tmux show-option -t "$sess" -qv @log_dir)"
  stamp="$(tmux show-option -t "$sess" -qv @log_stamp)"
  [ -n "$logdir" ] || return 0
  mkdir -p "$logdir" 2>/dev/null || return 0
  tmux list-panes -s -t "$sess" -F '#{pane_pipe} #{pane_id} #{window_index} #{pane_index}' |
  while read -r piped pid win pane; do
    [ "$piped" = "1" ] && continue
    f="$logdir/tmux-${stamp}_w${win}p${pane}.log"
    tmux pipe-pane -o -t "$pid" "cat >> \"$f\""
  done
}

start() {
  base="$(tmux display-message -p '#{pane_current_path}')"
  [ -n "$base" ] || base="$HOME"
  logdir="$base/tmux-logs"
  mkdir -p "$logdir" 2>/dev/null || { tmux display-message "cannot create $logdir"; return 1; }
  tmux set-option -t "$sess" @log_dir "$logdir"
  tmux set-option -t "$sess" @log_stamp "$(date +%Y%m%d-%H%M%S)"
  tmux set-option -t "$sess" @logging 1
  # auto-log future panes/windows
  tmux set-hook -t "$sess" after-split-window 'run-shell "~/.config/tmux/tmux_log.sh ensure"'
  tmux set-hook -t "$sess" after-new-window  'run-shell "~/.config/tmux/tmux_log.sh ensure"'
  ensure
  tmux display-message "Recording all panes -> $logdir"
}

stop() {
  tmux list-panes -s -t "$sess" -F '#{pane_pipe} #{pane_id}' |
  while read -r piped pid; do
    [ "$piped" = "1" ] && tmux pipe-pane -t "$pid"
  done
  tmux set-hook -u -t "$sess" after-split-window 2>/dev/null
  tmux set-hook -u -t "$sess" after-new-window 2>/dev/null
  tmux set-option -t "$sess" @logging 0
  tmux display-message "Recording stopped"
}

case "$cmd" in
  start)  start ;;
  stop)   stop ;;
  ensure) ensure ;;
  toggle) [ "$state" = "1" ] && stop || start ;;
  *)      tmux display-message "tmux_log.sh: unknown command '$cmd'" ;;
esac

#!/usr/bin/env bash
# install.sh - JinPwn tmux setup.
#
# Works two ways:
#   1) clone this repo and run:    bash install.sh
#   2) one-line remote install:    bash <(curl -fsSL https://raw.githubusercontent.com/jinpwn/tmux/main/install.sh)
#
# It will:
#   - lay down JinPwn's conf + helper scripts into ~/.config/tmux/
#   - pull THC's tmux_upload.sh, tmux_download.sh, and hackshell.sh from upstream
#   - append a source-line to ~/.config/tmux/tmux.conf
#   - install pv (needed by THC's upload/download for the progress bar)

set -eu

TMUX_DIR="$HOME/.config/tmux"
WWW_DIR="$TMUX_DIR/hs-www"

REPO_RAW="${JINPWN_REPO_RAW:-https://raw.githubusercontent.com/jinpwn/tmux/main}"
THC_TMUX_RAW="https://raw.githubusercontent.com/hackerschoice/tmux/main"
THC_HS_RAW="https://raw.githubusercontent.com/hackerschoice/hackshell/main"

# Files this repo owns.
OWN_FILES=(
  tmux_jinpwn.conf
  tmux_help.txt
  tmux_hackshell-send.sh
  tmux_notes.sh
  tmux_log.sh
)
EXEC_FILES=(
  tmux_hackshell-send.sh
  tmux_notes.sh
  tmux_log.sh
)

# Files we fetch from THC upstream (we don't redistribute them).
THC_FILES=(
  "$THC_TMUX_RAW/tmux_upload.sh|$TMUX_DIR/tmux_upload.sh|0755"
  "$THC_TMUX_RAW/tmux_download.sh|$TMUX_DIR/tmux_download.sh|0755"
  "$THC_HS_RAW/hackshell.sh|$WWW_DIR/hackshell.sh|0644"
)

say()  { printf '\033[1;32m[+]\033[0m %s\n' "$*"; }
warn() { printf '\033[1;33m[!]\033[0m %s\n' "$*"; }
die()  { printf '\033[1;31m[x]\033[0m %s\n' "$*" >&2; exit 1; }

fetch() {
  # fetch URL OUT
  if command -v curl >/dev/null 2>&1; then
    curl -fsSL "$1" -o "$2"
  elif command -v wget >/dev/null 2>&1; then
    wget -qO "$2" "$1"
  else
    return 1
  fi
}

command -v tmux >/dev/null 2>&1 || warn "tmux is not installed - install it before using this setup."

mkdir -p "$WWW_DIR"
say "config dir: $TMUX_DIR"

# Decide whether to use local files (cloned repo) or remote (curl install).
SRC_DIR=""
SELF_DIR="$(cd "$(dirname -- "${BASH_SOURCE[0]:-$0}")" 2>/dev/null && pwd || true)"
if [ -n "$SELF_DIR" ] && [ -f "$SELF_DIR/tmux_jinpwn.conf" ]; then
  SRC_DIR="$SELF_DIR"
  say "using local files from $SRC_DIR"
else
  say "using remote files from $REPO_RAW"
fi

# 1. Our files.
for f in "${OWN_FILES[@]}"; do
  dst="$TMUX_DIR/$f"
  if [ -n "$SRC_DIR" ]; then
    cp "$SRC_DIR/$f" "$dst"
  else
    fetch "$REPO_RAW/$f" "$dst" || die "could not fetch $f from $REPO_RAW"
  fi
  say "wrote $f"
done
for f in "${EXEC_FILES[@]}"; do
  chmod 0755 "$TMUX_DIR/$f"
done

# 2. THC's files.
for entry in "${THC_FILES[@]}"; do
  url="${entry%%|*}"
  rest="${entry#*|}"
  dst="${rest%%|*}"
  mode="${rest##*|}"
  if [ -s "$dst" ] && [ "$(basename "$dst")" = "hackshell.sh" ]; then
    say "$(basename "$dst") already present, leaving as is"
    continue
  fi
  if fetch "$url" "$dst"; then
    chmod "$mode" "$dst"
    say "fetched $(basename "$dst") from THC"
  else
    warn "could not fetch $url (offline?). The matching keybind will not work until you place this file at $dst"
  fi
done

# 3. Wire ~/.config/tmux/tmux.conf to source ours.
CONF="$TMUX_DIR/tmux.conf"
# Remove any legacy line from an older version of this installer.
if [ -f "$CONF" ] && grep -qFm1 tmux_thc.conf "$CONF"; then
  sed -i.bak '/tmux_thc\.conf/d' "$CONF"
  say "removed legacy tmux_thc.conf source line (backup at ${CONF}.bak)"
fi
if ! grep -qFm1 tmux_jinpwn "$CONF" 2>/dev/null; then
  printf 'if-shell "test -f %s/tmux_jinpwn.conf" "source-file %s/tmux_jinpwn.conf"\n' \
    "$TMUX_DIR" "$TMUX_DIR" >> "$CONF"
  say "added source line to $CONF"
else
  say "source line already in $CONF"
fi

# 4. pv (THC upload/download progress bar) and xclip (copy-to-system-clipboard).
need_pkgs=()
command -v pv >/dev/null 2>&1 || need_pkgs+=(pv)
command -v xclip >/dev/null 2>&1 || need_pkgs+=(xclip)
if [ "${#need_pkgs[@]}" -gt 0 ]; then
  if command -v apt-get >/dev/null 2>&1; then
    warn "installing: ${need_pkgs[*]} (needs sudo)"
    sudo apt-get update -qq && sudo apt-get install -y "${need_pkgs[@]}" \
      || warn "package install failed, install manually: ${need_pkgs[*]}"
  else
    warn "missing packages and no apt-get: ${need_pkgs[*]}"
  fi
else
  say "pv and xclip already present"
fi

# 5. Reload.
if tmux info >/dev/null 2>&1; then
  tmux source "$CONF" 2>/dev/null || true
  say "reloaded running tmux server"
  warn "for the on-attach record prompt on EXISTING sessions, run: tmux kill-server"
fi

echo
say "done. open tmux in a working dir and answer the record prompt with y."
echo "    keys (prefix = Ctrl-a):  ? help  U upload  D download  H hackshell  N notes  R record  S screenshot  P paste  m mouse"

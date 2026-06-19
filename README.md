# jinpwn/tmux

My personal tmux setup for CTF and pentest work. It glues together a few useful
THC [tmux](https://github.com/hackerschoice/tmux) and
[hackshell](https://github.com/hackerschoice/hackshell) features with my own
config, an in-tmux help popup, a notes-window toggle, and session-wide colored
logging so I can come back the next day and grab command output for a writeup.

Prefix is `Ctrl-a`.

## Install

```sh
bash <(curl -fsSL https://raw.githubusercontent.com/jinpwn/tmux/main/install.sh)
```

or clone and run locally:

```sh
git clone https://github.com/jinpwn/tmux jinpwn-tmux
cd jinpwn-tmux
bash install.sh
```

The installer drops everything into `~/.config/tmux/`, fetches THC's
`tmux_upload.sh`, `tmux_download.sh`, and `hackshell.sh` straight from their
GitHub (this repo does not redistribute them), appends a `source-file` line to
`~/.config/tmux/tmux.conf`, and installs `pv` and `xclip` via apt if missing.

After installing, reload tmux (`tmux source ~/.config/tmux/tmux.conf`, or just
start a fresh tmux). Recording is manual: hit `Ctrl-a R` in any session to
start or stop logging.

## Keys

All chords are `prefix + key`, prefix is `Ctrl-a`.

| Key | Action |
|---|---|
| `?` | Show this cheatsheet in a popup |
| `U` | Upload a local file to the remote pane's cwd (THC) |
| `D` | Download a remote file from the focused pane to local cwd (THC) |
| `H` | Load self-hosted hackshell over `tun0` HTTP into the focused pane |
| `N` | Toggle a notes/loot window editing `<pane cwd>/notes/notes.md` |
| `R` | Toggle session-wide recording to `./tmux-logs/` |
| `S` | Screenshot the focused pane to `~/tmux-save-*.txt` |
| `P` | Paste `~/.config/tmux/paste` into the focused pane (handles trailing `;`) |
| `m` | Toggle mouse mode |
| `[` then `Enter` | Copy selection to system clipboard via xclip |

## What's mine, what's THC's

This repo is glue and additions. The heavy lifting on file transfer and the
hackshell payload itself is THC's work.

**From this repo (`jinpwn/tmux`):**

- `tmux_jinpwn.conf` - the actual tmux config, keybinds, clipboard, truecolor
- `tmux_hackshell-send.sh` - tun0 detection + self-hosted HTTP loader for hackshell
- `tmux_notes.sh` - notes-window toggle, opens `<pane cwd>/notes/notes.md` in a dedicated window
- `tmux_log.sh` - session-wide pane logging to `./tmux-logs/` with per-pane files
- `tmux_help.txt` - text shown by `prefix ?`
- `install.sh` - installer

**Pulled from THC at install time:**

- `tmux_upload.sh` and `tmux_download.sh` from [hackerschoice/tmux](https://github.com/hackerschoice/tmux)
- `hackshell.sh` from [hackerschoice/hackshell](https://github.com/hackerschoice/hackshell)

Big credit to [the Hacker's Choice](https://github.com/hackerschoice) for the
original upload/download trick and the hackshell payload. If you find this
useful you should star their repos, not just mine.

## Notes on the workflow

**File transfer** rides the existing PTY in the focused pane. Type `Ctrl-a U`
or `D`, give it a path, and it pipes the file through the same SSH or reverse
shell that's already in the pane. No second connection, binary-safe, needs
`base64` (or `openssl`) on the target side and `pv` locally for the progress
bar. The pane must be at a shell prompt at the moment you trigger the key.

**Hackshell over tun0** assumes you're on an HTB-style VPN. The script reads
the IPv4 address off `tun0`, starts `python3 -m http.server` bound to that IP
serving only `~/.config/tmux/hs-www/`, then `source <(curl ...)`s hackshell
into the focused pane. Override the interface with `HS_IFACE`, the port with
`HS_PORT`. The target needs egress back to your tun0 IP on that port.

**Notes window.** First press creates `<pane cwd>/notes/` if missing and opens
`notes.md` in `$EDITOR` (or vim) inside a brand-new window named `notes`. Second
press sends save+quit to that pane, the window closes, and you're back on the
window you launched from.

**Session logging.** Hit `Ctrl-a R` to start logging. Every pane in the
session is piped to its own `.log` file under `./tmux-logs/`, named
`tmux-<date-time>_w<window>p<pane>.log`. New panes and
windows opened later attach automatically. The files contain raw ANSI, so you
can `less -R` them after the box to find your commands and then copy-as-HTML
straight into a writeup. Toggle anytime with `Ctrl-a R`.

TUI apps (vim, htop, `pv` progress bars) write redraw frames into the flat
log, so slicing across those is messy. Plain command output (nmap, nxc, ffuf,
crackmapexec) converts to clean HTML.

## Customizing

The conf and scripts are plain text, edit them in `~/.config/tmux/`.
The help popup reads `tmux_help.txt` live, so editing that file is enough,
no reload needed.

To strip pieces you don't want: open `tmux_jinpwn.conf` and remove the
relevant `bind-key` line. The matching script under `~/.config/tmux/` then
becomes dead weight and can be deleted.

## License

MIT for the bits this repo owns. THC's upstream files keep their original
licenses.

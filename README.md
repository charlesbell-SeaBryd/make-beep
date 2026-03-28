# make-beep

Beeps your system speaker whenever Claude Code needs your attention — when it finishes a response, asks a question, or sends a notification.

Works by installing a tiny wrapper script and wiring it into Claude Code's global hook system (`~/.claude/settings.json`).

## Install

```bash
bash <(curl -fsSL https://raw.githubusercontent.com/charlesaraya/make-beep/main/install.sh)
```

Requires: Linux, `sudo` access (to install the `beep` apt package), Python 3 (pre-installed on most distros).

## Uninstall

```bash
bash <(curl -fsSL https://raw.githubusercontent.com/charlesaraya/make-beep/main/install.sh) --uninstall
```

This removes `~/.local/bin/claude-beep` and strips the hook entries from `~/.claude/settings.json`. The `beep` package is left installed.

## How it works

The installer:
1. Installs the [`beep`](https://packages.ubuntu.com/beep) apt package
2. Writes a `claude-beep` wrapper to `~/.local/bin/`
3. Merges two entries into `~/.claude/settings.json`:
   - `Stop` — fires when Claude finishes a response and waits for input
   - `Notification` — fires when Claude sends an explicit notification

## Troubleshooting

**No sound:** The `beep` command requires the `pcspkr` kernel module. Check with `lsmod | grep pcspkr`. If missing, `sudo modprobe pcspkr`. The wrapper falls back to a terminal bell (`\a`) if `beep` fails.

**`claude-beep: command not found`:** Add `~/.local/bin` to your PATH:
```bash
echo 'export PATH="$HOME/.local/bin:$PATH"' >> ~/.bashrc && source ~/.bashrc
```

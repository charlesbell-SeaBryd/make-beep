# make-beep Design Spec

**Date:** 2026-03-28
**Status:** Approved

## Overview

`make-beep` is a self-installing tool that wires an audible beep into all Claude Code sessions on a Linux machine. Whenever Claude finishes a response, asks a question, or otherwise needs the user's attention, the system speaker emits a short beep.

## Goals

- Beep on all Claude Code "needs attention" events (response complete, notification)
- Works for every Claude Code instance on the machine (global install)
- Linux only
- Single curl-pipe-bash one-liner to install

## Architecture

Three files:

| File | Purpose |
|---|---|
| `install.sh` | Curl-piped installer; also handles `--uninstall` |
| `claude-beep` | Wrapper script installed to `~/.local/bin/` |
| `CLAUDE.md` | Repo guidance for future Claude Code sessions |

## Claude Code Hooks

Two hook events cover all attention-needed moments without firing on every tool call:

| Event | When it fires |
|---|---|
| `Stop` | Claude finishes a response and waits for user input |
| `Notification` | Claude sends an explicit notification |

Merged into `~/.claude/settings.json`:

```json
"hooks": {
  "Stop": [
    {"hooks": [{"type": "command", "command": "claude-beep"}]}
  ],
  "Notification": [
    {"hooks": [{"type": "command", "command": "claude-beep"}]}
  ]
}
```

## `claude-beep` Wrapper

Installed to `~/.local/bin/claude-beep`. Tries `beep` first, falls back to terminal bell:

```bash
#!/usr/bin/env bash
if command -v beep &>/dev/null; then
    beep 2>/dev/null && exit 0
fi
printf '\a'
```

Silent on failure, never blocks Claude.

## `install.sh` Behaviour

**Install flow:**
1. Check for sudo/root access (exit with clear message if unavailable)
2. `sudo apt-get install -y beep` (skip if already installed)
3. Copy `claude-beep` to `~/.local/bin/`, `chmod +x`
4. Merge hook entries into `~/.claude/settings.json` using `python3` (preserves existing hooks, creates file if absent)
5. Warn if `~/.local/bin` is not on `$PATH`
6. Print confirmation of what was done

**Uninstall flow** (`bash install.sh --uninstall`):
1. Remove `~/.local/bin/claude-beep`
2. Strip the two hook entries from `~/.claude/settings.json`, leave everything else intact

`beep` is left installed on uninstall — it was a system package and may be wanted independently.

## One-liner

```bash
bash <(curl -fsSL https://raw.githubusercontent.com/charlesaraya/make-beep/main/install.sh)
```

## Out of Scope

- macOS / Windows support
- Custom beep tones or patterns
- Per-project hook configuration
- npm packaging

# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Commands

```bash
# Run all tests
tests/bats/bin/bats tests/

# Run a single test file
tests/bats/bin/bats tests/test_claude_beep.bats
tests/bats/bin/bats tests/test_install.bats
tests/bats/bin/bats tests/test_integration.bats

# Install (on this machine)
bash install.sh

# Uninstall
bash install.sh --uninstall
```

## Architecture

Two deliverables, both pure bash:

- **`claude-beep`** — the wrapper installed to `~/.local/bin/`. Tries the `beep` command, falls back to `printf '\a' >/dev/tty`. Must always exit 0 — it runs as a Claude Code hook and must never block Claude.
- **`install.sh`** — self-contained installer. Embeds the `claude-beep` content via heredoc so it works when curl-piped. Functions (`check_sudo`, `install_beep_pkg`, `install_wrapper`, `patch_settings`, `check_path`, `do_install`, `unpatch_settings`, `do_uninstall`) are individually testable because the file guards auto-execution with `[[ "${BASH_SOURCE[0]}" != "${0}" ]]`.

`settings.json` patching uses an embedded Python3 heredoc — `python3 - "$settings_path" << 'PYEOF'` — to avoid `jq` as a dependency.

## Tests

Tests use [bats-core](https://github.com/bats-core/bats-core) (git submodule at `tests/bats`). All tests run with a mocked `HOME` (temp dir) and mocked PATH (fake `beep`, `sudo`, `apt-get` binaries) so they never touch real system state.

#!/usr/bin/env bash
set -euo pipefail

# Guard so sourcing for tests doesn't auto-execute
[[ "${BASH_SOURCE[0]}" != "${0}" ]] && _SOURCED=1 || _SOURCED=0

check_sudo() {
    if [[ "${_EUID_OVERRIDE:-${EUID:-$(id -u)}}" -eq 0 ]]; then
        return 0
    fi
    if ! sudo -v 2>/dev/null; then
        echo "Error: sudo access is required to install the 'beep' package." >&2
        echo "Run: sudo apt-get install -y beep  — then re-run the installer." >&2
        exit 1
    fi
}

install_beep_pkg() {
    if command -v beep &>/dev/null; then
        echo "  ✓ beep already installed"
        return 0
    fi
    echo "  Installing beep package..."
    sudo apt-get install -y beep
    echo "  ✓ beep installed"
}

install_wrapper() {
    mkdir -p "$HOME/.local/bin"
    cat > "$HOME/.local/bin/claude-beep" << 'WRAPPER_EOF'
#!/usr/bin/env bash
exec 2>/dev/null
if command -v beep &>/dev/null; then
    beep && exit 0
fi
if [[ -w /dev/tty ]]; then
    printf '\a' >/dev/tty
fi
exit 0
WRAPPER_EOF
    chmod +x "$HOME/.local/bin/claude-beep"
    echo "  ✓ Installed claude-beep to $HOME/.local/bin/claude-beep"
}

patch_settings() {
    local settings="$HOME/.claude/settings.json"
    mkdir -p "$HOME/.claude"
    python3 - "$settings" << 'PYEOF'
import json, os, sys

path = sys.argv[1]
to_add = {
    "Stop":         [{"hooks": [{"type": "command", "command": "claude-beep"}]}],
    "Notification": [{"hooks": [{"type": "command", "command": "claude-beep"}]}],
}

settings = {}
if os.path.exists(path):
    with open(path) as f:
        settings = json.load(f)

hooks = settings.setdefault("hooks", {})
for event, entries in to_add.items():
    if event not in hooks:
        hooks[event] = entries
    else:
        already = any(
            h.get("command") == "claude-beep"
            for group in hooks[event]
            for h in group.get("hooks", [])
        )
        if not already:
            hooks[event].extend(entries)

with open(path, "w") as f:
    json.dump(settings, f, indent=2)
PYEOF
    echo "  ✓ Hooks merged into $HOME/.claude/settings.json"
}

check_path() {
    if [[ ":$PATH:" != *":$HOME/.local/bin:"* ]]; then
        echo ""
        echo "WARNING: $HOME/.local/bin is not in your PATH."
        echo "Add this line to your ~/.bashrc or ~/.zshrc and restart your shell:"
        echo '  export PATH="$HOME/.local/bin:$PATH"'
    fi
}

do_install() {
    echo "Installing make-beep..."
    check_sudo
    install_beep_pkg
    install_wrapper
    patch_settings
    check_path
    echo ""
    echo "Done! Claude Code will beep when it needs your attention."
}

unpatch_settings() {
    local settings="$HOME/.claude/settings.json"
    [[ -f "$settings" ]] || return 0
    python3 - "$settings" << 'PYEOF'
import json, os, sys

path = sys.argv[1]
with open(path) as f:
    settings = json.load(f)

hooks = settings.get("hooks", {})
for event in ["Stop", "Notification"]:
    if event not in hooks:
        continue
    hooks[event] = [
        group for group in hooks[event]
        if not any(h.get("command") == "claude-beep" for h in group.get("hooks", []))
    ]
    if not hooks[event]:
        del hooks[event]

if not hooks:
    settings.pop("hooks", None)

with open(path, "w") as f:
    json.dump(settings, f, indent=2)
PYEOF
    echo "  ✓ Hooks removed from $HOME/.claude/settings.json"
}

do_uninstall() {
    echo "Uninstalling make-beep..."
    local wrapper="$HOME/.local/bin/claude-beep"
    if [[ -f "$wrapper" ]]; then
        rm "$wrapper"
        echo "  ✓ Removed $wrapper"
    else
        echo "  - claude-beep not found at $wrapper, skipping"
    fi
    unpatch_settings
    echo ""
    echo "Done! Beep hooks removed from Claude Code."
}

if [[ "$_SOURCED" -eq 0 ]]; then
    if [[ "${1:-}" == "--uninstall" ]]; then
        do_uninstall
    else
        do_install
    fi
fi

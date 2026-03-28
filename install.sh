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
if command -v beep &>/dev/null; then
    beep 2>/dev/null && exit 0
fi
printf '\a' >/dev/tty 2>/dev/null || true
WRAPPER_EOF
    chmod +x "$HOME/.local/bin/claude-beep"
    echo "  ✓ Installed claude-beep to $HOME/.local/bin/claude-beep"
}

if [[ "$_SOURCED" -eq 0 ]]; then
    if [[ "${1:-}" == "--uninstall" ]]; then
        do_uninstall
    else
        do_install
    fi
fi

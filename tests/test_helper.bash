#!/usr/bin/env bash
# Shared setup for all bats test files

setup_mock_env() {
    # Override HOME so tests never touch real user config
    export REAL_HOME="$HOME"
    export HOME
    HOME="$(mktemp -d)"

    # Create a mock bin directory prepended to PATH for faking commands
    export MOCK_BIN
    MOCK_BIN="$(mktemp -d)"
    export PATH="$MOCK_BIN:$PATH"

    # Create the directories install.sh expects
    mkdir -p "$HOME/.claude"
    mkdir -p "$HOME/.local/bin"
}

teardown_mock_env() {
    [[ -n "${HOME:-}" && "$HOME" == /tmp/* ]] && rm -rf "$HOME"
    [[ -n "${MOCK_BIN:-}" && "$MOCK_BIN" == /tmp/* ]] && rm -rf "$MOCK_BIN"
    export HOME="$REAL_HOME"
}

# Write a mock command to MOCK_BIN that exits 0 and optionally echoes a message
make_mock_cmd() {
    local name="$1"
    local output="${2:-}"
    printf '#!/usr/bin/env bash\n%s\nexit 0\n' "${output:+echo \"$output\"}" > "$MOCK_BIN/$name"
    chmod +x "$MOCK_BIN/$name"
}

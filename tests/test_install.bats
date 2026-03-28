#!/usr/bin/env bats

load 'test_helper'

setup() { setup_mock_env; }
teardown() { teardown_mock_env; }

# ── check_sudo ────────────────────────────────────────────────────────────────

@test "check_sudo: passes when running as root (EUID=0)" {
    # EUID is readonly in bash; use _EUID_OVERRIDE test seam instead
    run bash -c '_EUID_OVERRIDE=0 bash -c '"'"'source '"${BATS_TEST_DIRNAME}/../install.sh"'; check_sudo'"'"''
    [ "$status" -eq 0 ]
}

@test "check_sudo: passes when sudo -v succeeds" {
    make_mock_cmd "sudo" ""
    # sudo -v exits 0 → check_sudo should pass
    run bash -c 'source '"${BATS_TEST_DIRNAME}/../install.sh"'; check_sudo'
    [ "$status" -eq 0 ]
}

@test "check_sudo: exits 1 with message when sudo unavailable" {
    # No sudo in PATH and not root
    rm -f "$MOCK_BIN/sudo"
    run bash -c 'source '"${BATS_TEST_DIRNAME}/../install.sh"'; check_sudo'
    [ "$status" -eq 1 ]
    [[ "$output" == *"sudo access is required"* ]]
}

# ── install_beep_pkg ──────────────────────────────────────────────────────────

@test "install_beep_pkg: skips apt when beep already installed" {
    make_mock_cmd "beep" ""
    # apt-get should NOT be called — if it is, fail
    printf '#!/usr/bin/env bash\necho "apt-get called unexpectedly"; exit 1\n' > "$MOCK_BIN/apt-get"
    chmod +x "$MOCK_BIN/apt-get"
    make_mock_cmd "sudo" ""
    run bash -c 'source '"${BATS_TEST_DIRNAME}/../install.sh"'; install_beep_pkg'
    [ "$status" -eq 0 ]
    [[ "$output" == *"already installed"* ]]
}

@test "install_beep_pkg: calls sudo apt-get install when beep missing" {
    rm -f "$MOCK_BIN/beep"
    # Mock sudo to pass through its arguments to our mock apt-get
    printf '#!/usr/bin/env bash\nexec "$@"\n' > "$MOCK_BIN/sudo"
    chmod +x "$MOCK_BIN/sudo"
    make_mock_cmd "apt-get" "apt-get ran"
    run bash -c 'source '"${BATS_TEST_DIRNAME}/../install.sh"'; install_beep_pkg'
    [ "$status" -eq 0 ]
    [[ "$output" == *"apt-get ran"* ]]
}

# ── install_wrapper ───────────────────────────────────────────────────────────

@test "install_wrapper: writes claude-beep to ~/.local/bin/" {
    run bash -c 'source '"${BATS_TEST_DIRNAME}/../install.sh"'; install_wrapper'
    [ "$status" -eq 0 ]
    [ -f "$HOME/.local/bin/claude-beep" ]
}

@test "install_wrapper: written file is executable" {
    bash -c 'source '"${BATS_TEST_DIRNAME}/../install.sh"'; install_wrapper'
    [ -x "$HOME/.local/bin/claude-beep" ]
}

@test "install_wrapper: written file contains beep fallback logic" {
    bash -c 'source '"${BATS_TEST_DIRNAME}/../install.sh"'; install_wrapper'
    grep -q "printf" "$HOME/.local/bin/claude-beep"
}

@test "install_wrapper: is idempotent (safe to run twice)" {
    bash -c 'source '"${BATS_TEST_DIRNAME}/../install.sh"'; install_wrapper'
    run bash -c 'source '"${BATS_TEST_DIRNAME}/../install.sh"'; install_wrapper'
    [ "$status" -eq 0 ]
    [ -x "$HOME/.local/bin/claude-beep" ]
}

# ── patch_settings ────────────────────────────────────────────────────────────

@test "patch_settings: creates settings.json when file absent" {
    rm -f "$HOME/.claude/settings.json"
    run bash -c 'source '"${BATS_TEST_DIRNAME}/../install.sh"'; patch_settings'
    [ "$status" -eq 0 ]
    [ -f "$HOME/.claude/settings.json" ]
}

@test "patch_settings: adds Stop hook" {
    bash -c 'source '"${BATS_TEST_DIRNAME}/../install.sh"'; patch_settings'
    python3 -c "
import json, sys
d = json.load(open('$HOME/.claude/settings.json'))
assert 'Stop' in d.get('hooks', {}), 'Stop hook missing'
cmds = [h.get('command') for g in d['hooks']['Stop'] for h in g.get('hooks', [])]
assert 'claude-beep' in cmds, 'claude-beep not in Stop hooks'
"
}

@test "patch_settings: adds Notification hook" {
    bash -c 'source '"${BATS_TEST_DIRNAME}/../install.sh"'; patch_settings'
    python3 -c "
import json, sys
d = json.load(open('$HOME/.claude/settings.json'))
assert 'Notification' in d.get('hooks', {}), 'Notification hook missing'
cmds = [h.get('command') for g in d['hooks']['Notification'] for h in g.get('hooks', [])]
assert 'claude-beep' in cmds, 'claude-beep not in Notification hooks'
"
}

@test "patch_settings: preserves existing unrelated config" {
    echo '{"theme":"dark","hooks":{"PreToolUse":[{"hooks":[{"type":"command","command":"echo"}]}]}}' \
        > "$HOME/.claude/settings.json"
    bash -c 'source '"${BATS_TEST_DIRNAME}/../install.sh"'; patch_settings'
    python3 -c "
import json
d = json.load(open('$HOME/.claude/settings.json'))
assert d.get('theme') == 'dark', 'theme was clobbered'
assert 'PreToolUse' in d['hooks'], 'PreToolUse hook was removed'
assert 'Stop' in d['hooks'], 'Stop hook missing'
"
}

@test "patch_settings: is idempotent (no duplicate hooks)" {
    bash -c 'source '"${BATS_TEST_DIRNAME}/../install.sh"'; patch_settings'
    bash -c 'source '"${BATS_TEST_DIRNAME}/../install.sh"'; patch_settings'
    python3 -c "
import json
d = json.load(open('$HOME/.claude/settings.json'))
stop_cmds = [h.get('command') for g in d['hooks']['Stop'] for h in g.get('hooks', [])]
assert stop_cmds.count('claude-beep') == 1, f'Duplicate Stop hooks: {stop_cmds}'
notif_cmds = [h.get('command') for g in d['hooks']['Notification'] for h in g.get('hooks', [])]
assert notif_cmds.count('claude-beep') == 1, f'Duplicate Notification hooks: {notif_cmds}'
"
}

# ── check_path ────────────────────────────────────────────────────────────────

@test "check_path: warns when ~/.local/bin not in PATH" {
    export PATH="/usr/bin:/bin"
    run bash -c 'source '"${BATS_TEST_DIRNAME}/../install.sh"'; check_path'
    [ "$status" -eq 0 ]
    [[ "$output" == *"not in your PATH"* ]]
}

@test "check_path: silent when ~/.local/bin is in PATH" {
    export PATH="$HOME/.local/bin:/usr/bin:/bin"
    run bash -c 'source '"${BATS_TEST_DIRNAME}/../install.sh"'; check_path'
    [ "$status" -eq 0 ]
    [ "$output" = "" ]
}

# ── do_install ────────────────────────────────────────────────────────────────

@test "do_install: prints done message" {
    make_mock_cmd "beep" ""
    make_mock_cmd "sudo" ""
    run bash -c 'source '"${BATS_TEST_DIRNAME}/../install.sh"'; do_install'
    [ "$status" -eq 0 ]
    [[ "$output" == *"Done!"* ]]
}

# ── do_uninstall ──────────────────────────────────────────────────────────────

@test "do_uninstall: removes claude-beep wrapper" {
    cp "${BATS_TEST_DIRNAME}/../claude-beep" "$HOME/.local/bin/claude-beep"
    chmod +x "$HOME/.local/bin/claude-beep"
    run bash -c 'source '"${BATS_TEST_DIRNAME}/../install.sh"'; do_uninstall'
    [ "$status" -eq 0 ]
    [ ! -f "$HOME/.local/bin/claude-beep" ]
}

@test "do_uninstall: removes Stop and Notification hooks from settings.json" {
    echo '{"hooks":{"Stop":[{"hooks":[{"type":"command","command":"claude-beep"}]}],"Notification":[{"hooks":[{"type":"command","command":"claude-beep"}]}]}}' \
        > "$HOME/.claude/settings.json"
    bash -c 'source '"${BATS_TEST_DIRNAME}/../install.sh"'; do_uninstall'
    python3 -c "
import json
d = json.load(open('$HOME/.claude/settings.json'))
assert 'Stop' not in d.get('hooks', {}), 'Stop hook still present'
assert 'Notification' not in d.get('hooks', {}), 'Notification hook still present'
"
}

@test "do_uninstall: preserves other hooks when removing ours" {
    echo '{"hooks":{"Stop":[{"hooks":[{"type":"command","command":"claude-beep"}]}],"PreToolUse":[{"hooks":[{"type":"command","command":"echo"}]}]}}' \
        > "$HOME/.claude/settings.json"
    bash -c 'source '"${BATS_TEST_DIRNAME}/../install.sh"'; do_uninstall'
    python3 -c "
import json
d = json.load(open('$HOME/.claude/settings.json'))
assert 'PreToolUse' in d['hooks'], 'PreToolUse hook was removed'
assert 'Stop' not in d.get('hooks', {}), 'Stop hook still present'
"
}

@test "do_uninstall: is safe when wrapper file does not exist" {
    run bash -c 'source '"${BATS_TEST_DIRNAME}/../install.sh"'; do_uninstall'
    [ "$status" -eq 0 ]
}

@test "do_uninstall: is safe when settings.json does not exist" {
    rm -f "$HOME/.claude/settings.json"
    run bash -c 'source '"${BATS_TEST_DIRNAME}/../install.sh"'; do_uninstall'
    [ "$status" -eq 0 ]
}

@test "--uninstall flag triggers do_uninstall" {
    run bash "${BATS_TEST_DIRNAME}/../install.sh" --uninstall
    [ "$status" -eq 0 ]
    [[ "$output" == *"Done!"* ]]
}

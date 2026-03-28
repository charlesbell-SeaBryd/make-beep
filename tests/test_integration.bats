#!/usr/bin/env bats

load 'test_helper'

setup() {
    setup_mock_env
    make_mock_cmd "beep" ""
    # Mock sudo: handle -v (validate) and pass through other commands
    printf '#!/usr/bin/env bash\n[[ "${1:-}" == "-v" ]] && exit 0\nexec "$@"\n' > "$MOCK_BIN/sudo"
    chmod +x "$MOCK_BIN/sudo"
    make_mock_cmd "apt-get" ""
}
teardown() { teardown_mock_env; }

@test "full install: wrapper exists and is executable" {
    bash "${BATS_TEST_DIRNAME}/../install.sh"
    [ -x "$HOME/.local/bin/claude-beep" ]
}

@test "full install: settings.json has both hooks" {
    bash "${BATS_TEST_DIRNAME}/../install.sh"
    python3 -c "
import json
d = json.load(open('$HOME/.claude/settings.json'))
assert 'Stop' in d['hooks']
assert 'Notification' in d['hooks']
"
}

@test "full install then uninstall: wrapper is removed" {
    bash "${BATS_TEST_DIRNAME}/../install.sh"
    bash "${BATS_TEST_DIRNAME}/../install.sh" --uninstall
    [ ! -f "$HOME/.local/bin/claude-beep" ]
}

@test "full install then uninstall: hooks are removed from settings.json" {
    bash "${BATS_TEST_DIRNAME}/../install.sh"
    bash "${BATS_TEST_DIRNAME}/../install.sh" --uninstall
    python3 -c "
import json
d = json.load(open('$HOME/.claude/settings.json'))
assert 'Stop' not in d.get('hooks', {}), 'Stop hook remains after uninstall'
assert 'Notification' not in d.get('hooks', {}), 'Notification hook remains after uninstall'
"
}

@test "full install twice: no duplicate hooks" {
    bash "${BATS_TEST_DIRNAME}/../install.sh"
    bash "${BATS_TEST_DIRNAME}/../install.sh"
    python3 -c "
import json
d = json.load(open('$HOME/.claude/settings.json'))
stop_cmds = [h.get('command') for g in d['hooks']['Stop'] for h in g.get('hooks', [])]
assert stop_cmds.count('claude-beep') == 1, f'Duplicate Stop hooks: {stop_cmds}'
"
}

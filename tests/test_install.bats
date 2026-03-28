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

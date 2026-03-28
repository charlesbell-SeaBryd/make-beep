#!/usr/bin/env bats

load 'test_helper'

setup() { setup_mock_env; }
teardown() { teardown_mock_env; }

@test "uses beep when it is on PATH" {
    make_mock_cmd "beep" "beep called"
    run bash "${BATS_TEST_DIRNAME}/../claude-beep"
    [ "$status" -eq 0 ]
    [ "$output" = "beep called" ]
}

@test "falls back to printf when beep is not on PATH" {
    # beep is NOT in MOCK_BIN — remove it if somehow present
    rm -f "$MOCK_BIN/beep"
    run bash "${BATS_TEST_DIRNAME}/../claude-beep"
    [ "$status" -eq 0 ]
    # printf '\a' produces no visible output but exits 0
    [ "$output" = "" ]
}

@test "exits 0 even when beep exits non-zero" {
    printf '#!/usr/bin/env bash\nexit 1\n' > "$MOCK_BIN/beep"
    chmod +x "$MOCK_BIN/beep"
    run bash "${BATS_TEST_DIRNAME}/../claude-beep"
    [ "$status" -eq 0 ]
}

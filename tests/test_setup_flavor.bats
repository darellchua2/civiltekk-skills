#!/usr/bin/env bats

# Desktop-flavor classification and routing (#740).
# Sandbox per test: fake HOME, fake opencode stubs — the doctor scan path
# /opt/OpenCode/resources/opencode-cli is hardcoded, so on a machine WITH the
# Desktop .deb installed the doctor tests below exercise the real bundled CLI
# (assertions are version-agnostic for that reason).

PROJECT_ROOT="$(cd "${BATS_TEST_DIRNAME}/.." && pwd)"
SETUP_SH="${PROJECT_ROOT}/deploy/setup.sh"

setup() {
    TEST_HOME="$(mktemp -d)"
    export HOME="$TEST_HOME"
    export LOG_FILE="${TEST_HOME}/.opencode-setup.log"
    export BACKUP_DIR="${TEST_HOME}/.opencode-backup-$(date +%Y%m%d_%H%M%S)"
    export DRY_RUN=false
    export VERBOSE=false
    export AUTO_ACCEPT=true

    mkdir -p "$TEST_HOME/opt/OpenCode/resources" "$TEST_HOME/bin" "$TEST_HOME/.opencode/bin"
    cat > "$TEST_HOME/opt/OpenCode/resources/opencode-cli" <<'STUB'
#!/bin/sh
echo "opencode v9.9.9"
STUB
    chmod +x "$TEST_HOME/opt/OpenCode/resources/opencode-cli"
    export PATH="$TEST_HOME/bin:$PATH"
    source "$SETUP_SH"
}

teardown() {
    rm -rf "$TEST_HOME"
}

@test "detect_opencode_flavor classifies the Desktop bundled CLI as desktop" {
    ln -s "$TEST_HOME/opt/OpenCode/resources/opencode-cli" "$TEST_HOME/bin/opencode"
    detect_opencode_flavor > "$TEST_HOME/flavor.out"
    [ "$(cat "$TEST_HOME/flavor.out")" = "desktop" ]
    [ "$OPENCODE_FLAVOR" = "desktop" ]
    [ "$OPENCODE_BIN_PATH" = "$TEST_HOME/opt/OpenCode/resources/opencode-cli" ]
}

@test "detect_opencode_flavor still classifies a standalone curl install" {
    # Regression guard: a REAL file (not a symlink into the /opt tree) under
    # ~/.opencode/bin — classification resolves by target tree.
    cp "$TEST_HOME/opt/OpenCode/resources/opencode-cli" "$TEST_HOME/.opencode/bin/opencode"
    export PATH="$TEST_HOME/.opencode/bin:$PATH"
    run detect_opencode_flavor
    [ "$status" -eq 0 ]
    [ "$output" = "standalone" ]
}

@test "setup_opencode skips install offers for the desktop flavor" {
    ln -s "$TEST_HOME/opt/OpenCode/resources/opencode-cli" "$TEST_HOME/bin/opencode"
    run setup_opencode
    [ "$status" -eq 0 ]
    [[ "$output" == *"npm install skipped"* ]]
    [[ "$output" == *"--install-desktop"* ]]
    [[ "$output" != *"npm install -g"* ]]
}

@test "update_opencode_cli routes desktop to the Desktop package, not npm" {
    ln -s "$TEST_HOME/opt/OpenCode/resources/opencode-cli" "$TEST_HOME/bin/opencode"
    run update_opencode_cli
    [ "$status" -eq 0 ]
    [[ "$output" == *"Desktop package"* ]]
    [[ "$output" == *"--install-desktop"* ]]
    [[ "$output" != *"npm"* ]]
}

@test "check_for_updates_only routes desktop to the Desktop package, not npm" {
    ln -s "$TEST_HOME/opt/OpenCode/resources/opencode-cli" "$TEST_HOME/bin/opencode"
    run check_for_updates_only
    [ "$status" -eq 0 ]
    [[ "$output" == *"--install-desktop"* ]]
    [[ "$output" != *"Latest version"* ]]
}

@test "opencode_doctor shows the desktop engine with no rm advice and a symlink hint" {
    # The /opt/OpenCode scan path is hardcoded, so the desktop-engine row can
    # only exist on machines with the Desktop .deb installed (#740) — and only
    # when that CLI is NOT already the PATH owner (a consolidated symlink
    # install makes doctor report "PATH owner"; test 7 covers that shape).
    if [ ! -e /opt/OpenCode/resources/opencode-cli ]; then
        skip "Desktop .deb not installed on this machine — hardcoded scan path absent"
    fi
    if [ "$(readlink -f "$(command -v opencode 2>/dev/null)" 2>/dev/null)" = "/opt/OpenCode/resources/opencode-cli" ]; then
        skip "Desktop CLI is the PATH owner on this machine (consolidated install) — engine-row shape covered by the owner test"
    fi
    # Desktop CLI present but nothing on PATH pointing at it: the scanned
    # /opt/OpenCode row must be an engine, never a stale copy.
    run opencode_doctor
    [ "$status" -eq 0 ]
    [[ "$output" == *"desktop engine"* ]]
    [[ "$output" == *"ln -sf"* ]]
    [[ "$output" != *"rm -f"* ]]
    [[ "$output" != *"rm -rf"* ]]
}

@test "opencode_doctor treats a PATH symlink to the desktop CLI as the owner" {
    # Post-consolidation shape: /usr/local/bin-style symlink → bundled CLI.
    # The hint must not print (it is already exposed) and no rm may appear.
    if [ ! -e /opt/OpenCode/resources/opencode-cli ]; then
        skip "Desktop .deb not installed on this machine — hardcoded scan path absent"
    fi
    ln -s /opt/OpenCode/resources/opencode-cli "$TEST_HOME/bin/opencode"
    run opencode_doctor
    [ "$status" -eq 0 ]
    [[ "$output" == *"PATH owner"* ]]
    [[ "$output" != *"desktop engine"* ]]
    [[ "$output" != *"ln -sf"* ]]
    [[ "$output" != *"rm -f"* ]]
}

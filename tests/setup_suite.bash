#!/usr/bin/env bash

# Whole-suite guard (#767): no bats test may reach a real `opencode` binary.
# A real `opencode service restart` kills every live session on the machine,
# including the agent session that ran the suite. bats loads this file for
# any run whose arguments live in tests/ — `bats tests/` AND single-file runs
# like `bats tests/foo.bats` (bats resolves setup_suite.bash from the
# argument's directory, see libexec/bats-core/bats suite-file discovery) —
# so local single-file debugging runs are guarded too.
#
# Two layers:
#   1. A recording `opencode` stub first on PATH: every invocation is logged,
#      and any `opencode service ...` call is a SUITE GUARD VIOLATION that
#      fails the whole run at teardown_suite.
#   2. `OPENCODE_SETUP_RESTART=never` exported suite-wide: even a future
#      ungated restart call site in setup.sh short-circuits to the printed
#      manual instruction instead of executing. Per-test `always` overrides
#      re-enable the path deliberately (they ride the stub, never the real
#      binary).
#
# Nested-bats cooperation (#766): when UNEXPECTED_OPENCODE_CALL is set (the
# provider-credential isolation wrapper does this), the stub also touches
# that file on EVERY invocation — so a wrapper's fake-opencode detection
# keeps working even though this stub shadows the wrapper's own stub on
# PATH. Unset elsewhere: a no-op for the whole suite.

GUARD_STUB_DIR="$(mktemp -d "${TMPDIR:-/tmp}/opencode-suite-guard.XXXXXX")"
export OPENCODE_GUARD_CALLS="$GUARD_STUB_DIR/opencode-calls.log"
export OPENCODE_GUARD_VIOLATIONS="$GUARD_STUB_DIR/opencode-service-calls.log"
: > "$OPENCODE_GUARD_CALLS"
: > "$OPENCODE_GUARD_VIOLATIONS"

cat > "$GUARD_STUB_DIR/opencode" <<'STUB'
#!/usr/bin/env bash
# Nested-bats cooperation (#766/#767): this stub sits FIRST on PATH and
# shadows any fake `opencode` a wrapper test installed. When
# UNEXPECTED_OPENCODE_CALL is set (the provider-credential isolation
# wrapper), every invocation still touches that file, so the wrapper's
# "opencode was called at all" detection keeps working with any arguments.
if [ -n "${UNEXPECTED_OPENCODE_CALL:-}" ]; then
    touch "$UNEXPECTED_OPENCODE_CALL"
fi
printf '%s\n' "$*" >> "$OPENCODE_GUARD_CALLS"
if [ "$1" = "service" ]; then
    printf '%s\n' "$*" >> "$OPENCODE_GUARD_VIOLATIONS"
    echo "SUITE GUARD VIOLATION (#767): invoked 'opencode $*' - a real binary would have restarted the user's live service" >&2
fi
exit 0
STUB
chmod +x "$GUARD_STUB_DIR/opencode"

# Prepend AFTER building the stub: tests that install their own sandbox bin
# prepend later (in setup()), so their stubs still win over this one.
export PATH="$GUARD_STUB_DIR:$PATH"

# Layer 2: even a future ungated call site short-circuits to the printed
# instruction. The helper checks DRY_RUN before this override, so dry-run
# previews are unaffected; per-test `always` values win (child env beats
# inherited env).
export OPENCODE_SETUP_RESTART=never

setup_suite() {
    # The stub and env exports happen at source time (above) so they apply
    # to every test file in the run; nothing needed per suite here.
    :
}

teardown_suite() {
    local rc=0
    if [ -s "$OPENCODE_GUARD_VIOLATIONS" ]; then
        # The stub's own message is printed inside a test that passes, which
        # bats hides; this report is what reaches the output, so it carries
        # the marker the guard's control test looks for.
        echo "SUITE GUARD VIOLATION (#767): bats suite invoked 'opencode service ...' $(wc -l < "$OPENCODE_GUARD_VIOLATIONS") time(s):" >&2
        cat "$OPENCODE_GUARD_VIOLATIONS" >&2
        rc=1
    fi
    rm -rf "$GUARD_STUB_DIR"
    return "$rc"
}

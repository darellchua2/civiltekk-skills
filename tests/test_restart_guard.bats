#!/usr/bin/env bats

# Positive + negative controls for tests/setup_suite.bash (#767): the
# whole-suite opencode guard must FAIL a suite whose fixture calls
# `opencode service restart` (the call rides the recording stub, then
# teardown_suite turns the violation into a failed run) and PASS a suite
# whose fixture only touches a harmless subcommand. Exercised via nested
# directory runs on a temp suite dir — the only way to prove the guard
# without ever touching a real binary.

GUARD_SRC="$BATS_TEST_DIRNAME/setup_suite.bash"

write_fixture_suite() {
  local dir="$1" body="$2"
  mkdir -p "$dir"
  cp "$GUARD_SRC" "$dir/setup_suite.bash"
  printf '@test "fixture" {\n%s\n}\n' "$body" > "$dir/fixture.bats"
}

@test "guard fails a suite whose fixture calls opencode service restart" {
  [ -x "$(command -v bats)" ] || skip "bats not on PATH"
  local dir
  dir="$(mktemp -d "${TMPDIR:-/tmp}/opencode-guard-fixture.XXXXXX")"
  write_fixture_suite "$dir" '  opencode service restart'
  run bash -c 'bats "$1" 2>&1' _ "$dir"
  rm -rf "$dir"
  [ "$status" -ne 0 ]
  [[ "$output" == *"SUITE GUARD VIOLATION"* ]]
}

@test "guard passes a suite whose fixture only runs a harmless subcommand" {
  [ -x "$(command -v bats)" ] || skip "bats not on PATH"
  local dir
  dir="$(mktemp -d "${TMPDIR:-/tmp}/opencode-guard-fixture.XXXXXX")"
  write_fixture_suite "$dir" '  opencode --version'
  run bash -c 'bats "$1" 2>&1' _ "$dir"
  rm -rf "$dir"
  [ "$status" -eq 0 ]
}

#!/usr/bin/env bats

@test "provider credential tests leave caller XDG directories untouched" {
  local watched_data="$BATS_TEST_TMPDIR/caller-data"
  local watched_config="$BATS_TEST_TMPDIR/caller-config"
  local fake_bin="$BATS_TEST_TMPDIR/bin"
  local opencode_call="$BATS_TEST_TMPDIR/unexpected-opencode"
  mkdir -p "$watched_data" "$watched_config" "$fake_bin"

  # A regression must hit the recorder instead of a developer's real CLI.
  printf '%s\n' '#!/bin/sh' 'touch "$UNEXPECTED_OPENCODE_CALL"' > "$fake_bin/opencode"
  chmod +x "$fake_bin/opencode"

  run env TMPDIR="$BATS_TEST_TMPDIR" XDG_DATA_HOME="$watched_data" XDG_CONFIG_HOME="$watched_config" \
    PATH="$fake_bin:$PATH" UNEXPECTED_OPENCODE_CALL="$opencode_call" \
    bats --tap "$BATS_TEST_DIRNAME/test_provider_credentials.bats"

  local writes
  writes="$(find "$watched_data" "$watched_config" -mindepth 1 -print)"
  if [ -n "$writes" ]; then
    printf 'Unexpected writes to caller XDG directories:\n%s\n' "$writes"
    return 1
  fi
  if [ -e "$opencode_call" ]; then
    echo 'Provider credential tests invoked opencode from PATH'
    return 1
  fi
  if [ "$status" -ne 0 ]; then
    printf '%s\n' "$output"
    return 1
  fi
}

#!/usr/bin/env bats

# Package bins and npx: npm links a bin as a symlink (.bin/opencode-skill ->
# installer/init.mjs), so process.argv[1] is the link while import.meta.url is
# the file. A main guard that compares the two unresolved paths never calls
# main(), and the process exits 0 without a line of output: --list, add and
# update alike. Sibling of test_setup_shim.bats, which covers the shell bin.

@test "installer_cli_runs_through_a_bin_symlink" {
  local d link
  d="$(mktemp -d)"
  link="$d/opencode-skill"
  ln -s "$(pwd)/installer/init.mjs" "$link"
  run node "$link" --help
  rm -rf "$d"
  [ "$status" -eq 0 ]
  [[ "$output" == *"USAGE"* ]]
}

@test "registry_build_runs_through_a_symlink" {
  local d link
  d="$(mktemp -d)"
  link="$d/build-registry"
  ln -s "$(pwd)/installer/build-registry.mjs" "$link"
  run node "$link" --check
  rm -rf "$d"
  [ "$status" -eq 0 ]
  [[ "$output" == *"registry OK"* ]]
}

@test "source_self_check_runs_through_a_symlink" {
  local d link
  d="$(mktemp -d)"
  link="$d/source"
  ln -s "$(pwd)/installer/source.mjs" "$link"
  run node "$link"
  rm -rf "$d"
  [ "$status" -eq 0 ]
  [[ "$output" == *"self-check ✓"* ]]
}

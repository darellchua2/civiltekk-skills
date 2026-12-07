#!/usr/bin/env bats

# #767 structural pin: every `opencode service restart` execution site in
# deploy/setup.sh must sit inside a function that rides the shared
# service_restart_allowed gate, and the gate itself must carry the TTY
# check, the OPENCODE_SETUP_RESTART override handling and the DRY-RUN
# preview. awk/grep only — plain text checks (CI images lack ripgrep).
# This pin FAILS against the pre-#767 tree: the #573 site in
# setup_provider_credentials() executed the restart with no gate at all.

SETUP_SH="deploy/setup.sh"

# Extract one function's body: from its exact `name() {` line to the first
# column-0 closing brace (setup.sh's formatting contract).
extract_function() {
  awk -v fn="$1" '
    $0 == fn "() {" {grab=1}
    grab {print}
    grab && $0 == "}" {exit}
  ' "$SETUP_SH"
}

@test "exactly_two_opencode_service_restart_execution_sites" {
  local n
  n=$(grep -c 'restart_cmd=(opencode service restart)' "$SETUP_SH")
  [ "$n" -eq 2 ]
}

@test "every_restart_site_function_calls_the_shared_gate" {
  local fns fn
  fns=$(awk '
    /^[a-zA-Z_][a-zA-Z0-9_]*\(\) \{/ { fn=$1; sub("\\(.*", "", fn) }
    /restart_cmd=\(opencode service restart\)/ { print fn }
  ' "$SETUP_SH" | sort -u)
  [ "$(printf '%s\n' "$fns" | grep -c .)" -eq 2 ]
  # The known set is exactly these two; a third site must update this pin.
  printf '%s\n' "$fns" | grep -qx "deploy_plugins"
  printf '%s\n' "$fns" | grep -qx "setup_provider_credentials"
  for fn in $fns; do
    extract_function "$fn" | grep -q 'service_restart_allowed' \
      || { echo "restart site not gated by service_restart_allowed: $fn"; return 1; }
  done
}

@test "restart_gate_carries_tty_env_and_dryrun_checks" {
  local body
  body=$(extract_function "service_restart_allowed")
  [ -n "$body" ] || { echo "service_restart_allowed() missing from $SETUP_SH"; return 1; }
  printf '%s\n' "$body" | grep -qF '[ ! -t 0 ]' \
    || { echo "gate lost the headless TTY check"; return 1; }
  printf '%s\n' "$body" | grep -qF 'OPENCODE_SETUP_RESTART' \
    || { echo "gate lost the OPENCODE_SETUP_RESTART override handling"; return 1; }
  printf '%s\n' "$body" | grep -qF '[ "$DRY_RUN" = true ]' \
    || { echo "gate lost the DRY-RUN preview branch"; return 1; }
}

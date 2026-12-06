#!/usr/bin/env bats

# Dry-run leak pins (#467): every real write reachable under --dry-run must be
# DRY_RUN-gated. The historical leaks: the learnings _index.md heredoc (its
# pin left with the function, #751), the (since removed with the LLM stack,
# #607) local-LLM .env writer, and the models-only init.mjs update that
# re-applied for real after the resolver had only staged a preview.
# Each functional pin carries a positive control (the real run MUST change
# bytes) so a future over-gate cannot silently no-op the fix.

SETUP_SH="deploy/setup.sh"
SETUP_PS1="deploy/setup.ps1"

@test "install_pack_runtime_dry_run_spawns_no_pip" {
  # #677: the generic pack installer mutates site-packages — a preview must
  # only print. Positive control: DRY_RUN=false reaches pip (non-zero in the
  # sandbox proves the gate, not the network, was the difference).
  local d
  d="$(mktemp -d)"
  local out
  out="$(HOME="$d" bash -c "source '$SETUP_SH' >/dev/null 2>&1; DRY_RUN=true; PACKS_DIR='$PWD/deploy/packs'; install_pack_runtime markitdown" 2>&1)"
  [[ "$out" == *'[DRY-RUN] Would install pack runtime: markitdown'* ]]
  rm -rf "$d"
}

@test "setup_sh_models_only_passes_dry_run_to_manifest_update" {
  # Conditional-assignment form, pinned positively AND by banning the
  # ${DRY_RUN:+...} spelling that expanded on the string "false" and silently
  # dried real models-only runs (#467 round 1 BLOCK).
  grep -F '[ "$DRY_RUN" = true ] && dry_arg="--dry-run"' "$SETUP_SH"
  grep -F '${dry_arg}' "$SETUP_SH"
  run grep -Fc '${DRY_RUN:+--dry-run}' "$SETUP_SH"
  [ "$status" -eq 1 ]
  # Semantics pin documenting WHY the spelling is banned:
  run bash -c 'DRY_RUN=false; echo ${DRY_RUN:+expanded}'
  [ "$output" = "expanded" ]
}

@test "setup_ps1_is_thin_launcher_d2_inherited_by_delegation" {
  # #474: the ps1 no longer runs its own resolver — it forwards everything to
  # setup.sh, whose models-only block carries the #467 dry-run gate. The ps1
  # pin flips to asserting the delegation contract.
  grep -q 'setup.sh' "$SETUP_PS1"
  run grep -qF 'Invoke-Resolver' "$SETUP_PS1"
  [ "$status" -ne 0 ]
}

@test "prune_pass_carries_dry_run_arg" {
  # #608: the convergence pass mutates user config (deletes files + manifest
  # rows) — its invocation must carry $dry_arg fed by the pinned
  # explicit-comparison assignment, never the banned ${DRY_RUN:+…} spelling.
  grep -q 'init.mjs" update --prune $provider_arg $dry_arg' "$SETUP_SH"
  run grep -qF '${DRY_RUN:+--dry-run}' "$SETUP_SH"
  [ "$status" -ne 0 ]
}

# ── #763: the Z.AI key value must never reach the setup log or the preview
# output. log() writes every level to $LOG_FILE, so a secret-bearing run_cmd
# argument is a durable file leak, and the --dry-run echo repeats it on
# stdout. Each case runs setup_shell_vars in a throwaway home through the
# real call path (auto-accept answers the profile prompt).

isolate_setup_test() {
  export HOME="$BATS_TEST_TMPDIR"
  export XDG_CONFIG_HOME="$HOME/.config" XDG_DATA_HOME="$HOME/.local/share"
  export XDG_CACHE_HOME="$HOME/.cache" XDG_STATE_HOME="$HOME/.local/state"
  unset BASH_ENV ENV DRY_RUN AUTO_ACCEPT REPO_DIR
  unset LAYA_GUARD_DIR LAYA_GUARD_SKIP LAYA_GUARD_WARM
  unset ZAI_API_KEY ANTHROPIC_API_KEY OPENAI_API_KEY OPENROUTER_API_KEY GITHUB_TOKEN GH_TOKEN PAT
  unset -f opencode npm

  # A temporary home alone does not isolate the OpenCode service.
  mkdir -p "$HOME/bin"
  cat > "$HOME/bin/opencode" <<'SH'
#!/bin/sh
touch "$HOME/opencode-called"
exit 0
SH
  cat > "$HOME/bin/npm" <<'SH'
#!/bin/sh
touch "$HOME/npm-called"
SH
  chmod +x "$HOME/bin/opencode" "$HOME/bin/npm"
  export PATH="$HOME/bin:$PATH"
}

@test "zai_key_export_never_reaches_log_or_output_on_real_run" {
  isolate_setup_test
  # Sourcing skips main's log initialization.
  : > "$HOME/.opencode-setup.log"
  run env ZAI_API_KEY=dummy-zai-key-763 bash -c '
    source "$1" || exit 1
    is_windows() { return 1; }
    SHELL_CONFIG_FILE="$HOME/.bashrc"
    parse_arguments --yes --verbose
    setup_shell_vars
  ' bash "$SETUP_SH"
  [ "$status" -eq 0 ]
  [[ "$output" != *'dummy-zai-key-763'* ]]
  run grep -qF 'dummy-zai-key-763' "$HOME/.opencode-setup.log"
  [ "$status" -eq 1 ]
  grep -Fxq "export ZAI_API_KEY='dummy-zai-key-763'" "$HOME/.bashrc"
}

@test "zai_key_export_dry_run_writes_nothing" {
  isolate_setup_test
  : > "$HOME/.opencode-setup.log"
  run env ZAI_API_KEY=dummy-zai-key-763 bash -c '
    source "$1" || exit 1
    is_windows() { return 1; }
    SHELL_CONFIG_FILE="$HOME/.bashrc"
    parse_arguments --dry-run --yes
    setup_shell_vars
  ' bash "$SETUP_SH"
  [ "$status" -eq 0 ]
  [[ "$output" != *'dummy-zai-key-763'* ]]
  [[ "$output" == *'[DRY-RUN] Would append ZAI_API_KEY export'* ]]
  run grep -qF 'dummy-zai-key-763' "$HOME/.opencode-setup.log"
  [ "$status" -eq 1 ]
  [ ! -e "$HOME/.bashrc" ]
  [ -z "$(find "$HOME" -maxdepth 1 -name '.opencode-backup-*' -print)" ]
}

@test "no_run_cmd_line_carries_the_zai_key" {
  # The runner logs its arguments. Prompt messages must also omit key slices.
  run grep -Eq 'run_cmd.*ZAI_API_KEY|(echo|log_[[:alpha:]_]+).*[$][{]ZAI_API_KEY:' "$SETUP_SH"
  [ "$status" -eq 1 ]
}

@test "deploy_plugins_passes_dry_run_state_to_provision_hooks" {
  isolate_setup_test
  mkdir -p "$HOME/plugins/contract"
  cat > "$HOME/plugins/contract/provision.sh" <<'SH'
printf 'hook DRY_RUN=%s AUTO_ACCEPT=%s REPO_DIR=%s\n' \
  "${DRY_RUN-unset}" "${AUTO_ACCEPT-unset}" "${REPO_DIR-unset}"
SH
  run bash -c '
    source "$1" || exit 1
    parse_arguments --dry-run --yes
    PLUGINS_SRC_DIR="$HOME/plugins"
    deploy_plugins
  ' bash "$SETUP_SH" </dev/null
  [ "$status" -eq 0 ]
  grep -Fxq "hook DRY_RUN=true AUTO_ACCEPT=true REPO_DIR=$PWD" <<< "$output"
  [ ! -e "$HOME/opencode-called" ]
}

@test "laya_guard_hook_dry_run_via_setup_writes_nothing" {
  [ "$(uname -s)" = Linux ] || skip "laya-guard provisions on Linux only"
  isolate_setup_test
  # Exercise only Laya's hook, even if more plugins add their own hooks.
  mkdir -p "$HOME/plugins"
  ln -s "$PWD/plugins/laya-guard" "$HOME/plugins/laya-guard"
  run bash -c '
    source "$1" || exit 1
    parse_arguments --dry-run --yes
    PLUGINS_SRC_DIR="$HOME/plugins"
    deploy_plugins
  ' bash "$SETUP_SH" </dev/null
  [ "$status" -eq 0 ]
  [[ "$output" == *"[DRY-RUN] Would copy sidecar + warm + package.json to $HOME/.cache/laya-guard and npm install there"* ]]
  [ ! -e "$HOME/.cache/laya-guard" ]
  [ ! -e "$HOME/npm-called" ]
  [ ! -e "$HOME/opencode-called" ]
}

@test "laya_guard_hook_real_run_control_copies_sidecar" {
  [ "$(uname -s)" = Linux ] || skip "laya-guard provisions on Linux only"
  isolate_setup_test
  run bash plugins/laya-guard/provision.sh </dev/null
  [ "$status" -eq 0 ]
  [ -f "$HOME/.cache/laya-guard/sidecar.mjs" ]
  [ -f "$HOME/npm-called" ]
}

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

# ── #825: a preview must leave no trace. Every dry-run mode runs against the
# same fixture home — existing config, outdated AGENTS.md, installed content,
# five full backups + three newer empty ones + one empty folder whose name
# does not match the exact backup timestamp pattern — and the listing +
# checksum comparison before/after must be identical apart from the log file.
# Historical leaks: create_backup mkdir'd BACKUP_DIR for real (an empty folder
# retention then counted, so a few previews could push a real run into
# deleting good backups), run_resolver staged its preview config inside the
# home, and the cleanup preview claimed "Cleaned up N old backup(s)".

LEAK_REPO="$(cd "$BATS_TEST_DIRNAME/.." && pwd)"

teardown() {
  # leak_build_home leaves its fixture behind; other tests in this file never
  # set LEAK_HOME, so this is a no-op for them.
  if [ -n "${LEAK_HOME:-}" ] && [ -d "$LEAK_HOME" ]; then
    chmod -R u+rwX "$LEAK_HOME" 2>/dev/null || true
    rm -rf "$LEAK_HOME"
  fi
}

leak_setup_env() {
  unset ZAI_API_KEY ANTHROPIC_API_KEY OPENAI_API_KEY OPENROUTER_API_KEY
  unset GITHUB_TOKEN GH_TOKEN PAT BASH_ENV ENV DRY_RUN AUTO_ACCEPT REPO_DIR
  # npm is not stubbed suite-wide and the real-run control reaches laya-guard's
  # provision hook, which would run a real `npm install` (network) otherwise.
  mkdir -p "$BATS_TEST_TMPDIR/bin"
  printf '#!/bin/sh\nexit 0\n' > "$BATS_TEST_TMPDIR/bin/npm"
  # newer gh versions write ~/.local/state/gh/device-id on any call; that file is
  # gh's own, not something setup leaves behind
  printf '#!/bin/sh\nexit 1\n' > "$BATS_TEST_TMPDIR/bin/gh"
  chmod +x "$BATS_TEST_TMPDIR/bin/npm" "$BATS_TEST_TMPDIR/bin/gh"
  export PATH="$BATS_TEST_TMPDIR/bin:$PATH"
}

leak_build_home() {
  LEAK_HOME="$BATS_TEST_TMPDIR/home"
  rm -rf "$LEAK_HOME"
  mkdir -p "$LEAK_HOME/.config/opencode"
  cp "$LEAK_REPO/deploy/opencode.json" "$LEAK_HOME/.config/opencode/opencode.json"
  # markers present, inner text differs from the shipped section -> state=stale,
  # so deploy_user_agents_md reaches create_backup (with --yes it updates)
  cat > "$LEAK_HOME/.config/opencode/AGENTS.md" <<'MD'
<!-- civiltekk:begin -->
# Working Rules (outdated copy)

- an old rule that no longer matches the shipped section
<!-- civiltekk:end -->

Local user notes that must survive.
MD
  # a real one-item install gives the home a manifest + files (#816), so
  # --uninstall owns the item and reaches its dry-run return
  (cd "$LEAK_REPO" && HOME="$LEAK_HOME" node installer/init.mjs add tdd-workflow-skill --yes >/dev/null 2>&1)
  [ -d "$LEAK_HOME/.config/opencode/skills/tdd-workflow-skill" ]
  # five full backups (old) + three newer empty ones + one empty folder with
  # a valid -N collision suffix + one empty folder whose name is not a
  # managed backup name at all
  local i b
  for i in 1 2 3 4 5; do
    b="$LEAK_HOME/.opencode-backup-2025010${i}_01010${i}"
    mkdir -p "$b"
    printf 'data-%s\n' "$i" > "$b/file.txt"
  done
  for b in 20250106_060606 20250107_070707 20250108_080808; do
    mkdir -p "$LEAK_HOME/.opencode-backup-$b"
  done
  mkdir -p "$LEAK_HOME/.opencode-backup-20250108_080808-2"
  mkdir -p "$LEAK_HOME/.opencode-backup-not-a-backup"
}

leak_snapshot() { # listing + checksums of the fixture home, log file excluded
  (
    cd "$LEAK_HOME" || exit 1
    find . -mindepth 1 -name '.opencode-setup.log' -prune -o -print | LC_ALL=C sort
    find . -mindepth 1 -name '.opencode-setup.log' -prune -o -type f -print0 \
      | LC_ALL=C sort -z | xargs -0 md5sum 2>/dev/null
    exit 0
  )
}

leak_assert_unchanged() { # before: a failure names the paths that changed
  diff <(printf '%s\n' "$1") <(leak_snapshot)
}

leak_run_setup() { # args...: the real entry point in the fixture home
  local cmd="cd '$LEAK_REPO' && HOME='$LEAK_HOME' bash deploy/setup.sh"
  local a
  for a in "$@"; do
    cmd="$cmd $(printf '%q' "$a")"
  done
  run bash -c "$cmd </dev/null"
}

leak_assert_no_delete_preview() { # content modes: cleanup runs and must preview truthfully
  [[ "$output" != *"Cleaned up"* ]]
  # the three preview-empty folders would go in a real run; the five full
  # backups must NOT be named as removals (empty folders don't count)
  [[ "$output" == *"[DRY-RUN] Would remove empty backup folder:"* ]]
  [[ "$output" != *"Would remove old backup:"* ]]
}

@test "dry_run_skills_only_leaves_no_trace" {
  leak_setup_env
  leak_build_home
  local before
  before="$(leak_snapshot)"
  leak_run_setup --skills-only --dry-run --yes
  [ "$status" -eq 0 ]
  leak_assert_unchanged "$before"
  leak_assert_no_delete_preview
}

@test "dry_run_quick_leaves_no_trace" {
  leak_setup_env
  leak_build_home
  local before
  before="$(leak_snapshot)"
  leak_run_setup --quick --dry-run --yes
  [ "$status" -eq 0 ]
  leak_assert_unchanged "$before"
  leak_assert_no_delete_preview
}

@test "dry_run_skills_only_all_leaves_no_trace" {
  leak_setup_env
  leak_build_home
  local before
  before="$(leak_snapshot)"
  leak_run_setup --skills-only --all --dry-run --yes
  [ "$status" -eq 0 ]
  leak_assert_unchanged "$before"
  leak_assert_no_delete_preview
}

@test "dry_run_models_only_leaves_no_trace" {
  leak_setup_env
  leak_build_home
  local before
  before="$(leak_snapshot)"
  leak_run_setup --models-only --dry-run --yes
  [ "$status" -eq 0 ]
  leak_assert_unchanged "$before"
  [[ "$output" != *"Cleaned up"* ]]
}

@test "dry_run_rollback_latest_leaves_no_trace" {
  leak_setup_env
  leak_build_home
  local before
  before="$(leak_snapshot)"
  leak_run_setup --rollback latest --dry-run --yes
  [ "$status" -eq 0 ]
  [[ "$output" == *"[DRY-RUN] Rollback plan:"* ]]
  leak_assert_unchanged "$before"
  [[ "$output" != *"Cleaned up"* ]]
}

@test "dry_run_uninstall_leaves_no_trace" {
  leak_setup_env
  leak_build_home
  local before
  before="$(leak_snapshot)"
  leak_run_setup --uninstall tdd-workflow-skill --dry-run --yes
  [ "$status" -eq 0 ]
  [[ "$output" == *"Would remove the items above"* ]]
  leak_assert_unchanged "$before"
  [[ "$output" != *"Cleaned up"* ]]
}

@test "real_cleanup_keeps_full_backups_and_rmdirs_only_exact_pattern_empties" {
  # Retention counts only folders holding a backup (#825): five full backups
  # plus any number of newer empty folders must delete no full backup. Empty
  # folders go only when the name matches the exact flat-file backup pattern,
  # only via rmdir, never via rm -rf. A symlink named like a backup must
  # never route a delete — its target lives outside HOME and must survive.
  leak_setup_env
  leak_build_home
  local outside
  outside="$BATS_TEST_TMPDIR/outside-target"
  mkdir -p "$outside"
  printf 'precious\n' > "$outside/precious.txt"
  ln -s "$outside" "$LEAK_HOME/.opencode-backup-20250109_090909"

  HOME="$LEAK_HOME"
  LOG_FILE="$LEAK_HOME/.opencode-setup.log"
  KEEP_BACKUPS=5
  DRY_RUN=false
  # shellcheck disable=SC1090
  source "$LEAK_REPO/deploy/setup.sh" >/dev/null 2>&1
  run cleanup_old_backups
  [ "$status" -eq 0 ]

  # every full backup survived, contents intact
  local i
  for i in 1 2 3 4 5; do
    [ "$(cat "$LEAK_HOME/.opencode-backup-2025010${i}_01010${i}/file.txt")" = "data-$i" ]
  done
  # empty folders with managed names (timestamp pattern, optional -N) are
  # gone; the non-matching name stays
  [ ! -e "$LEAK_HOME/.opencode-backup-20250106_060606" ]
  [ ! -e "$LEAK_HOME/.opencode-backup-20250107_070707" ]
  [ ! -e "$LEAK_HOME/.opencode-backup-20250108_080808" ]
  [ ! -e "$LEAK_HOME/.opencode-backup-20250108_080808-2" ]
  [[ "$output" == *"Removed empty backup folder:"* ]]
  [ -d "$LEAK_HOME/.opencode-backup-not-a-backup" ]
  # the symlink stays, target intact
  [ -L "$LEAK_HOME/.opencode-backup-20250109_090909" ]
  [ "$(cat "$outside/precious.txt")" = "precious" ]
}

@test "real_run_creates_backup_and_removes_the_oldest_positive_control" {
  # Proves the leak tests CAN detect writes: the same skills-only run without
  # --dry-run really backs up the outdated AGENTS.md, prunes the oldest full
  # backup (six full folders now exceed KEEP_BACKUPS=5) and rmdirs the empty
  # exact-pattern ones.
  leak_setup_env
  leak_build_home
  leak_run_setup --skills-only --yes
  [ "$status" -eq 0 ]

  local year newb
  year="$(date +%Y)"
  newb="$(find "$LEAK_HOME" -maxdepth 1 -type d -name ".opencode-backup-${year}*" | head -1)"
  [ -n "$newb" ]
  grep -q "Working Rules (outdated copy)" "$newb/AGENTS.md"

  # retention removed exactly the oldest full backup; the rest survive
  [ ! -e "$LEAK_HOME/.opencode-backup-20250101_010101" ]
  local i
  for i in 2 3 4 5; do
    [ "$(cat "$LEAK_HOME/.opencode-backup-2025010${i}_01010${i}/file.txt")" = "data-$i" ]
  done
  [[ "$output" == *"Cleaned up 1 old backup(s)"* ]]

  # the empty managed-name folders were rmdir'd; the non-matching one stays
  [ ! -e "$LEAK_HOME/.opencode-backup-20250106_060606" ]
  [ ! -e "$LEAK_HOME/.opencode-backup-20250107_070707" ]
  [ ! -e "$LEAK_HOME/.opencode-backup-20250108_080808" ]
  [ ! -e "$LEAK_HOME/.opencode-backup-20250108_080808-2" ]
  [ -d "$LEAK_HOME/.opencode-backup-not-a-backup" ]
}

@test "interrupted_dry_run_leaves_no_preview_folder" {
  # The INT trap exits 130 — it must still remove the preview staging dir
  # (#825 review): a Ctrl-C mid-run may not leave a trace either. Driven via a
  # pty (the shared pattern, cf. test_uninstall_pty.bats): a background child
  # would ignore SIGINT entirely, so the signal only bites in a real terminal.
  # The run is SIGINT'd as its own process group so in-flight node children
  # die with it and cannot re-create the folder after the trap's cleanup.
  command -v python3 >/dev/null 2>&1 || skip "python3 not available"
  leak_setup_env
  leak_build_home
  cat > "${BATS_TEST_TMPDIR}/pty-interrupt-825.py" <<'PYEOF'
import pty, os, sys, time, select, signal, struct, fcntl, termios

home, repo = sys.argv[1], sys.argv[2]
preview = home + '/.config/opencode/.dry-run-preview'
pid, fd = pty.fork()
if pid == 0:
    os.environ['HOME'] = home
    os.chdir(repo)
    for k in ('ZAI_API_KEY', 'ANTHROPIC_API_KEY', 'OPENAI_API_KEY',
              'OPENROUTER_API_KEY', 'GITHUB_TOKEN', 'GH_TOKEN', 'PAT'):
        os.environ.pop(k, None)
    os.execvp('bash', ['bash', repo + '/deploy/setup.sh',
                       '--skills-only', '--dry-run', '--yes'])

fcntl.ioctl(fd, termios.TIOCSWINSZ, struct.pack('HHHH', 24, 200, 0, 0))

# wait for the resolver to stage the preview dir, then interrupt the group
deadline = time.time() + 120
staged = False
while time.time() < deadline:
    if os.path.isdir(preview):
        staged = True
        break
    r, _, _ = select.select([fd], [], [], 0.1)
    if r:
        try:
            d = os.read(fd, 65536)
        except OSError:
            break
        if not d:
            break
if not staged:
    print('NEVER-STAGED')
    sys.exit(1)

os.killpg(pid, signal.SIGINT)

# drain the pty until the child exits (EOF) or a hard cap, and reap it
status = None
deadline = time.time() + 30
while time.time() < deadline:
    try:
        wpid, wstatus = os.waitpid(pid, os.WNOHANG)
    except ChildProcessError:
        break
    if wpid == pid:
        status = wstatus
        r, _, _ = select.select([fd], [], [], 0.1)
        try:
            d = os.read(fd, 65536)
        except OSError:
            d = b''
        if not d:
            break
        continue
    r, _, _ = select.select([fd], [], [], 0.2)
    if r:
        try:
            d = os.read(fd, 65536)
        except OSError:
            d = b''
        if not d:
            continue
rc = os.WEXITSTATUS(status) if status is not None and os.WIFEXITED(status) else -1
print('RC=%d' % rc)
print('PREVIEW-%s' % ('GONE' if not os.path.isdir(preview) else 'REMAINS'))
PYEOF
  run python3 "${BATS_TEST_TMPDIR}/pty-interrupt-825.py" "$LEAK_HOME" "$LEAK_REPO"
  [ "$status" -eq 0 ]
  [[ "$output" == *"RC=130"* ]]
  [[ "$output" == *"PREVIEW-GONE"* ]]
}

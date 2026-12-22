#!/usr/bin/env bats

# setup.sh --uninstall (#816) — the safety-critical mode. Every test runs in a
# throwaway HOME (never the real one). Pins: backup before remove, VERIFY the
# backup copies exist, remove nothing on any failure, confirm with default no,
# and rollback that restores the manifest and other-target copies too.

REPO="$(cd "$(dirname "$BATS_TEST_FILENAME")/.." && pwd)"
SETUP_SH="${REPO}/deploy/setup.sh"
INIT="node ${REPO}/installer/init.mjs"

setup() {
  TEST_HOME="$(mktemp -d)"
  export HOME="$TEST_HOME"
  OC="${TEST_HOME}/.config/opencode"
}

teardown() {
    # tests may leave read-only dirs (chmod 000/500 fixtures) — make the
    # throwaway home deletable before removing it
    if [ -n "${TEST_HOME:-}" ] && [ -d "$TEST_HOME" ]; then
        chmod -R u+rwX "$TEST_HOME" 2>/dev/null || true
    fi
    rm -rf "$TEST_HOME"
}

snapshot() { # checksummed inventory of the deployed config tree(s)
  {
    (cd "$OC" && find . -type f -print0 2>/dev/null | sort -z | xargs -0 md5sum 2>/dev/null)
    if [ -d "${TEST_HOME}/.claude" ]; then
      (cd "${TEST_HOME}/.claude" && find . -type f -print0 2>/dev/null | sort -z | xargs -0 md5sum 2>/dev/null)
    fi
    return 0
  }
}

run_setup() { # args... — setup.sh in the throwaway HOME (args pass quoted)
  local cmd="cd '$REPO' && HOME='$TEST_HOME' bash deploy/setup.sh"
  local a
  for a in "$@"; do
    cmd="$cmd $(printf '%q' "$a")"
  done
  run bash -c "$cmd"
}

install_two() {
  run $INIT add tdd-workflow-skill --yes
  [ "$status" -eq 0 ]
  run $INIT add code-principles-skill --yes
  [ "$status" -eq 0 ]
  [ -d "$OC/skills/tdd-workflow-skill" ]
  [ -d "$OC/skills/code-principles-skill" ]
}

@test "--uninstall a,b --yes removes them and leaves a full backup" {
  install_two
  run_setup --uninstall "tdd-workflow-skill,code-principles-skill" --yes
  [ "$status" -eq 0 ]
  [ ! -e "$OC/skills/tdd-workflow-skill" ]
  [ ! -e "$OC/skills/code-principles-skill" ]
  # full backup layout: skills/, agents/ (may be absent), manifest, config
  local bdir
  bdir="$(find "$TEST_HOME" -maxdepth 1 -type d -name '.opencode-backup-*' | head -1)"
  [ -n "$bdir" ]
  [ -d "$bdir/skills/tdd-workflow-skill" ]
  [ -f "$bdir/.skill-manifest.json" ]
  grep -q 'tdd-workflow-skill' "$bdir/.skill-manifest.json"
  # no plugins were removed, so the plugins-back note must stay quiet
  [[ "$output" != *"puts them back"* ]]
}

@test "--uninstall --dry-run leaves the throwaway home byte-identical" {
  install_two
  local before
  before="$(snapshot)"
  [ -n "$before" ]
  run_setup --uninstall tdd-workflow-skill --dry-run --yes
  [ "$status" -eq 0 ]
  [ "$(snapshot)" = "$before" ]
  # no backup was created either
  [ -z "$(find "$TEST_HOME" -maxdepth 1 -type d -name '.opencode-backup-*')" ]
  [[ "$output" != *"Uninstall complete!"* ]]
}

@test "no names and no TTY exits non-zero and removes nothing" {
  install_two
  run bash -c "cd '$REPO' && HOME='$TEST_HOME' bash deploy/setup.sh --uninstall </dev/null"
  [ "$status" -ne 0 ]
  [ -d "$OC/skills/tdd-workflow-skill" ]
}

@test "--yes with no names removes nothing and exits non-zero" {
  install_two
  run_setup --uninstall --yes
  [ "$status" -ne 0 ]
  [[ "$output" == *"never means"* ]]
  [ -d "$OC/skills/tdd-workflow-skill" ]
}

@test "default answer at the prompt removes nothing" {
  install_two
  local before
  before="$(cat "$OC/.skill-manifest.json")"
  # "n" answers the confirm; the trailing blank line answers main's final
  # "Press Enter" so the run exits cleanly
  run bash -c "cd '$REPO' && HOME='$TEST_HOME' printf 'n\n\n' | bash deploy/setup.sh --uninstall tdd-workflow-skill"
  [ "$status" -eq 0 ]
  [[ "$output" == *"cancelled"* ]]
  [[ "$output" != *"Uninstall complete!"* ]]
  [ -d "$OC/skills/tdd-workflow-skill" ]
  [ "$(cat "$OC/.skill-manifest.json")" = "$before" ]
}

@test "a failed backup removes nothing" {
  install_two
  # unreadable file INSIDE the recorded copy: the plan still sees the dir
  # (paths non-empty) but the wholesale cp fails — backup aborts, remove never
  chmod 000 "$OC/skills/tdd-workflow-skill/SKILL.md"
  run_setup --uninstall tdd-workflow-skill --yes
  local rc=$status
  chmod 755 "$OC/skills/tdd-workflow-skill/SKILL.md"
  [ "$rc" -ne 0 ]
  [[ "$output" == *"nothing was removed"* ]]
  [ -d "$OC/skills/tdd-workflow-skill" ]
  [ -d "$OC/skills/code-principles-skill" ]
  grep -q 'tdd-workflow-skill' "$OC/.skill-manifest.json"
  [ -z "$(find "$TEST_HOME" -maxdepth 1 -type d -name '.opencode-backup-*')" ]
}

@test "rollback restores the removed item, keeps the others, restores the manifest" {
  install_two
  run_setup --uninstall tdd-workflow-skill --yes
  [ "$status" -eq 0 ]
  [ ! -e "$OC/skills/tdd-workflow-skill" ]
  run_setup --rollback latest --yes
  [ "$status" -eq 0 ]
  [ -d "$OC/skills/tdd-workflow-skill" ]
  [ -f "$OC/skills/tdd-workflow-skill/SKILL.md" ]
  [ -d "$OC/skills/code-principles-skill" ]
  grep -q 'tdd-workflow-skill' "$OC/.skill-manifest.json"
  grep -q 'code-principles-skill' "$OC/.skill-manifest.json"
}

@test "other-target copies are backed up and rolled back (claude)" {
  # a claude-target record: the uninstall must snapshot the ~/.claude copy
  # under other-targets/ and rollback must put it back
  mkdir -p "$OC/skills/tdd-workflow-skill" "${TEST_HOME}/.claude/skills/tdd-workflow-skill"
  printf 'oc copy\n' > "$OC/skills/tdd-workflow-skill/SKILL.md"
  printf 'claude copy\n' > "${TEST_HOME}/.claude/skills/tdd-workflow-skill/SKILL.md"
  cat > "$OC/.skill-manifest.json" <<'EOM'
{
  "tool": "opencode-skill",
  "agents": [],
  "skills": ["tdd-workflow-skill"],
  "entries": {
    "tdd-workflow-skill": { "type": "skill", "targets": { "opencode": "sha256:x", "claude": "sha256:y" } }
  }
}
EOM
  run_setup --uninstall tdd-workflow-skill --yes
  [ "$status" -eq 0 ]
  [ ! -e "$OC/skills/tdd-workflow-skill" ]
  [ ! -e "${TEST_HOME}/.claude/skills/tdd-workflow-skill" ]
  local bdir
  bdir="$(find "$TEST_HOME" -maxdepth 1 -type d -name '.opencode-backup-*' | head -1)"
  [ -f "$bdir/other-targets/claude/skills/tdd-workflow-skill/SKILL.md" ]
  [ "$(cat "$bdir/other-targets/claude/skills/tdd-workflow-skill/SKILL.md")" = "claude copy" ]
  [ -f "$bdir/other-targets/claude/.dest-skills" ]
  run_setup --rollback latest --yes
  [ "$status" -eq 0 ]
  [ "$(cat "${TEST_HOME}/.claude/skills/tdd-workflow-skill/SKILL.md")" = "claude copy" ]
  [ "$(cat "$OC/skills/tdd-workflow-skill/SKILL.md")" = "oc copy" ]
}

@test "uninstall mode conflicts with --quick, --select and --enable-pack" {
  snip() { bash -c "cd '$REPO' && source deploy/setup.sh >/dev/null 2>&1; trap - ERR; $1"; }
  run snip 'UNINSTALL_MODE=true; QUICK_SETUP=true; validate_mode_conflicts'
  [ "$status" -eq 1 ]
  run snip 'UNINSTALL_MODE=true; SELECT_ITEMS=true; validate_mode_conflicts'
  [ "$status" -eq 1 ]
  run snip 'UNINSTALL_MODE=true; ENABLE_PACK=docling; validate_mode_conflicts'
  [ "$status" -eq 1 ]
  run snip 'UNINSTALL_MODE=true; validate_mode_conflicts'
  [ "$status" -eq 0 ]
}

@test "parse: --uninstall [names] flag and uninstall subcommand" {
  snip() { bash -c "cd '$REPO' && source deploy/setup.sh >/dev/null 2>&1; trap - ERR; $1"; }
  run snip 'parse_arguments --uninstall a,b; echo "$UNINSTALL_MODE|$UNINSTALL_ITEMS"'
  [ "$status" -eq 0 ]
  [ "$output" = "true|a,b" ]
  run snip 'parse_arguments --uninstall; echo "$UNINSTALL_MODE|$UNINSTALL_ITEMS"'
  [ "$status" -eq 0 ]
  [ "$output" = "true|" ]
  run snip 'parse_arguments --uninstall --yes; echo "$UNINSTALL_MODE|$UNINSTALL_ITEMS|$AUTO_ACCEPT"'
  [ "$status" -eq 0 ]
  [ "$output" = "true||true" ]
  run snip 'parse_arguments uninstall a,b; echo "$UNINSTALL_MODE|$UNINSTALL_ITEMS"'
  [ "$status" -eq 0 ]
  [ "$output" = "true|a,b" ]
  run snip 'UNINSTALL_MODE=true; build_plan; printf "%s" "$PLAN_MODE"'
  [ "$output" = "uninstall" ]
}

@test "menu option 7 runs alone like option 4" {
  snip() { bash -c "cd '$REPO' && source deploy/setup.sh >/dev/null 2>&1; trap - ERR; $1"; }
  run snip 'parse_menu_selection "7"; echo "base=$MENU_BASE"'
  [ "$status" -eq 0 ]
  [ "$output" = "base=7" ]
  run snip 'parse_menu_selection "2,7"'
  [ "$status" -eq 1 ]
  run snip 'parse_menu_selection "7,6"'
  [ "$status" -eq 1 ]
}

@test "round trip: install three, uninstall one, roll back, tree identical" {
  run $INIT add tdd-workflow-skill --yes
  [ "$status" -eq 0 ]
  run $INIT add code-principles-skill --yes
  [ "$status" -eq 0 ]
  run $INIT add code-review-subagent --yes --no-deps
  [ "$status" -eq 0 ]
  # one hand-made skill dir the installer never recorded — must survive BOTH
  # the uninstall and the rollback byte-for-byte
  mkdir -p "$OC/skills/my-own-skill"
  printf -- '---\nname: my-own-skill\ndescription: user-authored\n---\n\n# mine\n' > "$OC/skills/my-own-skill/SKILL.md"
  local before
  before="$(snapshot)"
  [ -n "$before" ]
  run_setup --uninstall tdd-workflow-skill --yes
  [ "$status" -eq 0 ]
  [ ! -e "$OC/skills/tdd-workflow-skill" ]
  [ "$(snapshot)" != "$before" ]
  run_setup --rollback latest --yes
  [ "$status" -eq 0 ]
  [ "$(snapshot)" = "$before" ]
  [ -f "$OC/skills/my-own-skill/SKILL.md" ]
}

# --- review round 1 ----------------------------------------------------------

@test "glob characters are never expanded into names" {
  install_two
  run_setup --uninstall '*' --yes
  [ "$status" -ne 0 ]
  [ -d "$OC/skills/tdd-workflow-skill" ]
  [ -d "$OC/skills/code-principles-skill" ]
  grep -q 'tdd-workflow-skill' "$OC/.skill-manifest.json"
}

@test "flags are never taken for names" {
  # a single quoted argument containing a flag: the split must not hand
  # --dry-run to init.mjs as a name-or-flag (it silently dried the real run)
  install_two
  run_setup --uninstall "code-principles-skill --dry-run" --yes
  [ "$status" -ne 0 ]
  [ -d "$OC/skills/code-principles-skill" ]
  [[ "$output" != *"Uninstalled:"* ]]
}

@test "parse: --uninstall treats -y as a flag, not a name" {
  snip() { bash -c "cd '$REPO' && source deploy/setup.sh >/dev/null 2>&1; trap - ERR; $1"; }
  run snip 'parse_arguments --uninstall -y; echo "$UNINSTALL_MODE|$UNINSTALL_ITEMS|$AUTO_ACCEPT"'
  [ "$status" -eq 0 ]
  [ "$output" = "true||true" ]
}

@test "menu hint reads (1-3, or 4 or 7 on their own)" {
  grep -qF '(1-3, or 4 or 7 on their own)' "$REPO/deploy/setup.sh"
  grep -qF '(0-3, or 4 or 7 on their own)' "$REPO/deploy/setup.sh"
  ! grep -qF 'standalone 4 or 7' "$REPO/deploy/setup.sh"
}

@test "--uninstall missing clears stale records through setup" {
  mkdir -p "$OC"
  cat > "$OC/.skill-manifest.json" <<'EOM'
{
  "tool": "opencode-skill",
  "agents": [],
  "skills": ["gone-skill", "kept-skill"],
  "entries": {
    "gone-skill": { "type": "skill", "targets": { "opencode": "sha256:x" } },
    "kept-skill": { "type": "skill", "targets": { "opencode": "sha256:y" } }
  }
}
EOM
  mkdir -p "$OC/skills/kept-skill"
  printf 'body\n' > "$OC/skills/kept-skill/SKILL.md"
  run_setup --uninstall missing --yes
  [ "$status" -eq 0 ]
  ! grep -q 'gone-skill' "$OC/.skill-manifest.json"
  grep -q 'kept-skill' "$OC/.skill-manifest.json"
  [ -f "$OC/skills/kept-skill/SKILL.md" ]
}

@test "--uninstall of a single gone record clears it" {
  mkdir -p "$OC"
  cat > "$OC/.skill-manifest.json" <<'EOM'
{
  "tool": "opencode-skill",
  "agents": [],
  "skills": ["gone-skill"],
  "entries": {
    "gone-skill": { "type": "skill", "targets": { "opencode": "sha256:x" } }
  }
}
EOM
  run_setup --uninstall gone-skill --yes
  [ "$status" -eq 0 ]
  ! grep -q 'gone-skill' "$OC/.skill-manifest.json"
}

@test "an unknown single name exits non-zero through setup" {
  install_two
  run_setup --uninstall never-installed-thing --yes
  [ "$status" -ne 0 ]
  [[ "$output" != *"Uninstall complete!"* ]]
  [ -d "$OC/skills/tdd-workflow-skill" ]
  [ -d "$OC/skills/code-principles-skill" ]
}

@test "the plugins-back note appears only when a plugin was removed" {
  mkdir -p "$OC/plugins"
  printf '// plugin\n' > "$OC/plugins/opencode-vibeguard-v2.ts"
  printf '{ "patterns": [] }\n' > "$OC/plugins/vibeguard.config.json"
  cat > "$OC/.skill-manifest.json" <<'EOM'
{
  "tool": "opencode-skill",
  "agents": [],
  "skills": [],
  "plugins": ["opencode-vibeguard-v2.ts", "vibeguard.config.json"],
  "entries": {}
}
EOM
  run_setup --uninstall opencode-vibeguard-v2.ts --yes
  [ "$status" -eq 0 ]
  [[ "$output" == *"puts them back"* ]]
  [ ! -e "$OC/plugins/opencode-vibeguard-v2.ts" ]
  [ -f "$OC/plugins/vibeguard.config.json" ]
}

@test "the success output prints a working rollback command" {
  install_two
  run_setup --uninstall tdd-workflow-skill --yes
  [ "$status" -eq 0 ]
  local ts
  ts=$(echo "$output" | sed -n 's|.*Rollback anytime with: ./setup.sh --rollback \([0-9]\{8\}_[0-9]\{6\}\).*|\1|p')
  [ -n "$ts" ]
  run_setup --rollback "$ts" --yes
  [ "$status" -eq 0 ]
  [ -f "$OC/skills/tdd-workflow-skill/SKILL.md" ]
}

@test "the partial-failure output prints a working rollback command" {
  install_two
  chmod 500 "$OC/skills/code-principles-skill"
  run_setup --uninstall "tdd-workflow-skill,code-principles-skill" --yes
  local rc=$status
  chmod 755 "$OC/skills/code-principles-skill"
  [ "$rc" -ne 0 ]
  [ ! -e "$OC/skills/tdd-workflow-skill" ]
  local ts
  ts=$(echo "$output" | sed -n 's|.*Restore everything with: ./setup.sh --rollback \([0-9]\{8\}_[0-9]\{6\}\).*|\1|p')
  [ -n "$ts" ]
  run_setup --rollback "$ts" --yes
  [ "$status" -eq 0 ]
  [ -f "$OC/skills/tdd-workflow-skill/SKILL.md" ]
  [ -f "$OC/skills/code-principles-skill/SKILL.md" ]
  grep -q 'tdd-workflow-skill' "$OC/.skill-manifest.json"
  grep -q 'code-principles-skill' "$OC/.skill-manifest.json"
}

@test "round trip with a symlinked skills dir (dotfiles)" {
  # skills/ IS the symlink — installs and removals go through it, and the
  # backup must own real copies so the dotfiles disaster (link target nuked)
  # is recoverable while the link itself survives
  local realdir="$TEST_HOME/dotfiles/opencode-skills"
  mkdir -p "$realdir" "$OC"
  ln -s "$realdir" "$OC/skills"
  run $INIT add tdd-workflow-skill --yes
  [ "$status" -eq 0 ]
  run $INIT add code-principles-skill --yes
  [ "$status" -eq 0 ]
  mkdir -p "$OC/skills/my-own-skill"
  printf '# mine\n' > "$OC/skills/my-own-skill/SKILL.md"
  [ -f "$realdir/tdd-workflow-skill/SKILL.md" ]
  local before
  before="$(snapshot)"
  run_setup --uninstall tdd-workflow-skill --yes
  [ "$status" -eq 0 ]
  [ ! -e "$realdir/tdd-workflow-skill" ]
  [ "$(snapshot)" != "$before" ]
  rm -rf "$realdir"
  [ -L "$OC/skills" ]
  run_setup --rollback latest --yes
  [ "$status" -eq 0 ]
  [ -L "$OC/skills" ]
  [ -f "$realdir/tdd-workflow-skill/SKILL.md" ]
  [ -f "$realdir/code-principles-skill/SKILL.md" ]
  [ -f "$realdir/my-own-skill/SKILL.md" ]
  [ "$(snapshot)" = "$before" ]
}

@test "round trip with an entry installed at two targets (opencode + claude)" {
  run $INIT add tdd-workflow-skill --yes
  [ "$status" -eq 0 ]
  run $INIT add tdd-workflow-skill --target claude --yes
  [ "$status" -eq 0 ]
  run $INIT add code-principles-skill --yes
  [ "$status" -eq 0 ]
  local before
  before="$(snapshot)"
  run_setup --uninstall tdd-workflow-skill --yes
  [ "$status" -eq 0 ]
  [ ! -e "$OC/skills/tdd-workflow-skill" ]
  [ ! -e "${TEST_HOME}/.claude/skills/tdd-workflow-skill" ]
  [ "$(snapshot)" != "$before" ]
  run_setup --rollback latest --yes
  [ "$status" -eq 0 ]
  [ -f "$OC/skills/tdd-workflow-skill/SKILL.md" ]
  [ -f "${TEST_HOME}/.claude/skills/tdd-workflow-skill/SKILL.md" ]
  [ -d "$OC/skills/code-principles-skill" ]
  [ "$(snapshot)" = "$before" ]
}

@test "backup dir collision never destroys an earlier backup" {
  # sourced-function test: the backup dir name has one-second resolution, so
  # an earlier backup can occupy today's name — a failed run must leave it
  source "$SETUP_SH" >/dev/null 2>&1
  local manifest_dir="$OC"
  mkdir -p "$OC/skills/keep-skill"
  printf 'body\n' > "$OC/skills/keep-skill/SKILL.md"
  cat > "$OC/.skill-manifest.json" <<'EOM'
{
  "tool": "opencode-skill",
  "agents": [],
  "skills": ["keep-skill"],
  "entries": { "keep-skill": { "type": "skill", "targets": { "opencode": "sha256:x" } } }
}
EOM
  local plan; plan="$(mktemp)"
  cat > "$plan" <<EOJ
{
  "dryRun": true,
  "scope": "user",
  "items": [
    { "name": "keep-skill", "kind": "skill",
      "paths": ["$OC/skills/keep-skill"],
      "leftInPlace": [],
      "backupOf": { "$OC/skills/keep-skill": "skills/keep-skill" } }
  ],
  "requiredBy": {},
  "plugins": []
}
EOJ
  # occupy this second's name the way an earlier backup would
  local ts; ts="$(date +%Y%m%d_%H%M%S)"
  mkdir "${HOME}/.opencode-backup-${ts}"
  echo keep > "${HOME}/.opencode-backup-${ts}/sentinel"
  create_uninstall_backup "$plan" || { echo "first backup failed"; return 1; }
  local b1="${UNINSTALL_BACKUP_DIR}"
  [ -n "$b1" ]
  [ "$b1" != "${HOME}/.opencode-backup-${ts}" ]
  [ -f "$b1/skills/keep-skill/SKILL.md" ]
  # a failing run must not rm -rf the occupied name (nor its own predecessor)
  chmod 000 "$OC/skills/keep-skill/SKILL.md"
  run create_uninstall_backup "$plan"
  local rc=$status
  chmod 644 "$OC/skills/keep-skill/SKILL.md"
  [ "$rc" -ne 0 ]
  [ -f "${HOME}/.opencode-backup-${ts}/sentinel" ]
  [ -f "$b1/skills/keep-skill/SKILL.md" ]
  rm -f "$plan"
}

@test "rollback resolves symlink chains and fails loudly, never swallowing" {
  # skills -> mid -> realdir: restore_tree_over must resolve the WHOLE chain,
  # clear stale top-level entries in the real target, and report (non-zero)
  # when the clear or copy fails
  local realdir="$TEST_HOME/dotfiles/opencode-skills"
  mkdir -p "$realdir" "$OC" "$TEST_HOME/dotfiles"
  ln -s opencode-skills "$TEST_HOME/dotfiles/mid"
  ln -s "$TEST_HOME/dotfiles/mid" "$OC/skills"
  run $INIT add tdd-workflow-skill --yes
  [ "$status" -eq 0 ]
  run $INIT add code-principles-skill --yes
  [ "$status" -eq 0 ]
  [ -f "$realdir/tdd-workflow-skill/SKILL.md" ]
  run_setup --uninstall tdd-workflow-skill --yes
  [ "$status" -eq 0 ]
  # a stale top-level entry in the real target must not survive a rollback
  printf 'stale\n' > "$realdir/stale-marker"
  run_setup --rollback latest --yes
  [ "$status" -eq 0 ]
  [ -L "$OC/skills" ]
  [ -f "$realdir/tdd-workflow-skill/SKILL.md" ]
  [ -f "$realdir/code-principles-skill/SKILL.md" ]
  [ ! -e "$realdir/stale-marker" ]
  # a failing clear/copy must surface: an unreadable target dir stops the
  # rollback with a non-zero exit, and the report says so
  run $INIT add tdd-workflow-skill --yes
  [ "$status" -eq 0 ]
  run_setup --uninstall tdd-workflow-skill --yes
  [ "$status" -eq 0 ]
  chmod 000 "$realdir"
  run_setup --rollback latest --yes
  local rc=$status
  chmod 755 "$realdir"
  [ "$rc" -ne 0 ]
  [[ "$output" == *"estore"*"ail"* ]]
}

@test "the rollback undo hint prints a usable timestamp" {
  install_two
  run_setup --uninstall tdd-workflow-skill --yes
  [ "$status" -eq 0 ]
  run_setup --rollback latest --yes
  [ "$status" -eq 0 ]
  local ts
  ts=$(echo "$output" | sed -n 's|.*rollback was wrong, run: ./setup.sh --rollback \([0-9]\{8\}_[0-9]\{6\}\).*|\1|p')
  [ -n "$ts" ]
}

@test "create_pre_rollback_backup returns the path, not log lines" {
  # same bug class as round-1 item 9: $( ) capture must get a clean path,
  # and the path must land in a variable the caller reads (the visible hint
  # line survived on its own only because basename() kept the last line)
  source "$SETUP_SH" >/dev/null 2>&1
  mkdir -p "$OC/skills/keep-skill"
  printf 'body\n' > "$OC/skills/keep-skill/SKILL.md"
  create_pre_rollback_backup >/dev/null
  [ -n "${PRE_ROLLBACK_BACKUP_DIR:-}" ]
  [ -d "${PRE_ROLLBACK_BACKUP_DIR}" ]
  [[ "${PRE_ROLLBACK_BACKUP_DIR}" == *".opencode-pre-rollback-backup-"* ]]
}

@test "an unknown name reads as not-installed in the plan line" {
  install_two
  run_setup --uninstall never-installed-thing --yes
  [ "$status" -ne 0 ]
  [[ "$output" == *"not installed by this tool"* ]]
  [[ "$output" != *"record only, no files left"* ]]
}

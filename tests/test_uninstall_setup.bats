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

teardown() { rm -rf "$TEST_HOME"; }

snapshot() { # checksummed inventory of the deployed config tree
  (cd "$OC" && find . -type f -print0 2>/dev/null | sort -z | xargs -0 md5sum 2>/dev/null)
}

run_setup() { # args... — setup.sh in the throwaway HOME
  run bash -c "cd '$REPO' && HOME='$TEST_HOME' bash deploy/setup.sh $*"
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
  [[ "$output" == *"puts them back"* ]]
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

#!/usr/bin/env bats

# Tests for multi-name `add` (#831, PLANS/PLAN-831.md): `add a b c` and
# `add a,b,c` install every named skill/agent through the CLI in a throwaway
# HOME. All-or-nothing validation (one unknown among known names must write
# nothing at all and list every unknown), duplicates collapse, one write and
# one manifest update per run, --project/--target (incl. auto)/--dry-run/
# --no-deps keep working, and a single name behaves as before.

REPO="$(cd "$(dirname "$BATS_TEST_FILENAME")/.." && pwd)"
INIT="node ${REPO}/installer/init.mjs"

SKILL_A="tdd-workflow-skill"
SKILL_B="code-principles-skill"
AGENT="explorer-subagent"      # no requiresSkills / delegatesTo — clean fixture
DEP_MODAL="plan-execution-skill"
DEP_INLINE="testing-inline-skill"
DEP_OTHER="linting-inline-skill"
OC_REL=".config/opencode"

setup() {
  export TMP_HOME="$(mktemp -d)"
  export HOME="$TMP_HOME"
}

teardown() { rm -rf "$TMP_HOME" "${TMP_PROJ:-}"; }

manifest_skill_count() { # <name> -> occurrences in the user-scope manifest
  python3 - "$HOME/$OC_REL/.skill-manifest.json" "$1" <<'PYEOF'
import json, sys
m = json.load(open(sys.argv[1]))
print(sum(1 for s in m.get("skills", []) if s == sys.argv[2]))
PYEOF
}

@test "add_multi_space_separated_installs_all" {
  run $INIT add "$SKILL_A" "$SKILL_B" --yes
  [ "$status" -eq 0 ]
  [ -d "$HOME/$OC_REL/skills/$SKILL_A" ]
  [ -d "$HOME/$OC_REL/skills/$SKILL_B" ]
}

@test "add_multi_comma_separated_installs_all" {
  run $INIT add "$SKILL_A,$SKILL_B" --yes
  [ "$status" -eq 0 ]
  [ -d "$HOME/$OC_REL/skills/$SKILL_A" ]
  [ -d "$HOME/$OC_REL/skills/$SKILL_B" ]
}

@test "add_multi_mixed_separators_skill_plus_agent" {
  run $INIT add "$SKILL_A, $SKILL_B" "$AGENT" --yes
  [ "$status" -eq 0 ]
  [ -d "$HOME/$OC_REL/skills/$SKILL_A" ]
  [ -d "$HOME/$OC_REL/skills/$SKILL_B" ]
  [ -f "$HOME/$OC_REL/agents/$AGENT.md" ]
}

@test "add_multi_duplicates_install_once" {
  run $INIT add "$SKILL_A,$SKILL_A" --yes
  [ "$status" -eq 0 ]
  [ -d "$HOME/$OC_REL/skills/$SKILL_A" ]
  [ "$(manifest_skill_count "$SKILL_A")" = "1" ]
}

@test "add_multi_unknown_among_known_writes_nothing" {
  run $INIT add "$SKILL_A" no-such-skill-here --yes
  [ "$status" -ne 0 ]
  echo "$output" | grep -q "no-such-skill-here"
  # all-or-nothing: not even the manifest dir may appear
  [ ! -e "$HOME/$OC_REL" ]
}

@test "add_multi_two_unknown_names_both_listed" {
  run $INIT add nope-one nope-two --yes
  [ "$status" -ne 0 ]
  echo "$output" | grep -q "nope-one"
  echo "$output" | grep -q "nope-two"
  [ ! -e "$HOME/$OC_REL" ]
}

@test "add_multi_project_scope_installs_all" {
  export TMP_PROJ="$(mktemp -d)"
  run $INIT add "$SKILL_A" "$SKILL_B" --project "$TMP_PROJ" --yes
  [ "$status" -eq 0 ]
  [ -d "$TMP_PROJ/.agents/skills/$SKILL_A" ]
  [ -d "$TMP_PROJ/.agents/skills/$SKILL_B" ]
}

@test "project refresh previews the selected skill and dependency without changing either scope" {
  TMP_PROJ="$(mktemp -d)"
  local skill=architecture-review-skill baseline=reviewer-baseline-skill
  local args=(add "$skill" --project "$TMP_PROJ" --target opencode)
  local file="$TMP_PROJ/.agents/skills/$skill/SKILL.md"
  node "$REPO/installer/init.mjs" add "$SKILL_A"
  node "$REPO/installer/init.mjs" "${args[@]}"
  echo 'old project copy' > "$file"
  cp -R "$TMP_PROJ" "$BATS_TEST_TMPDIR/project-before"
  cp -R "$HOME" "$BATS_TEST_TMPDIR/home-before"

  node "$REPO/installer/init.mjs" "${args[@]}" --dry-run > "$BATS_TEST_TMPDIR/preview.json"
  node - "$BATS_TEST_TMPDIR/preview.json" "$TMP_PROJ" "$skill" "$baseline" <<'JS'
const assert = require("node:assert/strict");
const [, , path, project, ...expected] = process.argv;
const plan = require(path);
assert.equal(plan.dryRun, true);
assert.equal(plan.project, project);
assert.deepEqual(plan.skills.sort(), expected.sort());
assert.deepEqual(plan.conflicts, []);
JS
  diff -r "$BATS_TEST_TMPDIR/project-before" "$TMP_PROJ"
  diff -r "$BATS_TEST_TMPDIR/home-before" "$HOME"

  # Positive control: dropping only --dry-run must actually refresh the copy.
  node "$REPO/installer/init.mjs" "${args[@]}"
  cmp "$REPO/skills/$skill/SKILL.md" "$file"
  diff -r "$BATS_TEST_TMPDIR/home-before" "$HOME"
}

@test "add_multi_project_unknown_writes_nothing" {
  export TMP_PROJ="$(mktemp -d)"
  run $INIT add "$SKILL_A" no-such-skill-here --project "$TMP_PROJ" --yes
  [ "$status" -ne 0 ]
  [ ! -e "$TMP_PROJ/.opencode" ]
  [ ! -e "$TMP_PROJ/.agents" ]
}

@test "add_multi_explicit_target_installs_all" {
  run $INIT add "$SKILL_A,$SKILL_B" --target claude --yes
  [ "$status" -eq 0 ]
  [ -d "$HOME/.claude/skills/$SKILL_A" ]
  [ -d "$HOME/.claude/skills/$SKILL_B" ]
}

@test "add_multi_target_auto_installs_all" {
  mkdir -p "$HOME/.agents" # the only harness the auto probe may find
  run $INIT add "$SKILL_A" "$SKILL_B" --target auto --yes
  [ "$status" -eq 0 ]
  [ -d "$HOME/.agents/skills/$SKILL_A" ]
  [ -d "$HOME/.agents/skills/$SKILL_B" ]
}

@test "add_multi_dry_run_one_json_doc_lists_all" {
  # stdout only: the whole output must parse as ONE JSON document (#831 —
  # several names must not multiply the docs) and must list the deps too.
  run bash -c "$INIT add $DEP_MODAL $SKILL_B --dry-run 2>/dev/null"
  [ "$status" -eq 0 ]
  echo "$output" | python3 -c "
import sys, json
d = json.load(sys.stdin)
assert d['dryRun'] is True, d
want = {'$DEP_MODAL', '$DEP_INLINE', '$DEP_OTHER', '$SKILL_B'}
missing = want - set(d['skills'])
assert not missing, f'missing from dry-run skills: {missing}'
"
  [ ! -e "$HOME/$OC_REL" ]
}

@test "add_multi_target_auto_dry_run_one_aggregated_doc" {
  mkdir -p "$HOME/.claude" # single detected harness -> one wrapped doc
  run bash -c "$INIT add $SKILL_A,$SKILL_B --target auto --dry-run 2>/dev/null"
  [ "$status" -eq 0 ]
  echo "$output" | python3 -c "
import sys, json
d = json.load(sys.stdin)
assert d['auto'] is True and d['scope'] == 'user', d
assert len(d['targets']) == 1, d
doc = d['targets'][0]
assert doc['target'] == 'claude', doc
assert set(doc['skills']) == {'$SKILL_A', '$SKILL_B'}, doc
"
  [ ! -e "$HOME/.claude/skills/$SKILL_A" ]
}

@test "add_multi_no_deps_skips_dependencies" {
  run bash -c "$INIT add $DEP_MODAL,$SKILL_B --no-deps --yes 2>&1"
  [ "$status" -eq 0 ]
  [ -d "$HOME/$OC_REL/skills/$DEP_MODAL" ]
  [ -d "$HOME/$OC_REL/skills/$SKILL_B" ]
  [ ! -d "$HOME/$OC_REL/skills/$DEP_INLINE" ]
  ! echo "$output" | grep -q "also installing"
}

@test "add_multi_notice_skips_user_named_skills_and_names_requirement" {
  # the user asked for the dependency too — it must not be reported as
  # auto-installed; the deps nobody asked for still name what requires them
  run bash -c "$INIT add $DEP_MODAL,$DEP_INLINE --yes 2>&1"
  [ "$status" -eq 0 ]
  [ -d "$HOME/$OC_REL/skills/$DEP_INLINE" ]
  ! echo "$output" | grep -q "also installing required skill: $DEP_INLINE"
  echo "$output" | grep -q "also installing required skill: $DEP_OTHER (required by $DEP_MODAL)"
}

@test "add_single_name_notice_shape_unchanged" {
  run bash -c "$INIT add $DEP_MODAL --yes 2>&1"
  [ "$status" -eq 0 ]
  echo "$output" | grep -qF "also installing required skill: $DEP_INLINE (required by $DEP_MODAL)"
}

@test "add_single_unknown_error_unchanged" {
  run $INIT add no-such-skill-here --yes
  [ "$status" -eq 2 ]
  echo "$output" | grep -qF "'no-such-skill-here' not found. Use --list agents|skills to browse."
}

@test "add_names_after_flags_still_names_not_flag_values" {
  # --target must eat only its own value; the names that follow are names
  run $INIT add --target claude "$SKILL_A" "$SKILL_B" --yes
  [ "$status" -eq 0 ]
  [ -d "$HOME/.claude/skills/$SKILL_A" ]
  [ -d "$HOME/.claude/skills/$SKILL_B" ]
}

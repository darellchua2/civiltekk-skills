#!/usr/bin/env bats

# linting-subagent retirement guard (#832).
# The subagent is replaced by civiltekk-worker-subagent told to load
# linting-workflow-skill (install both — the worker pulls no skills). The
# rules that existed only in the agent file live in the workflow skill now,
# which also commits only when asked. Pins: the moved rules (not the exact
# wording), commit-on-request, caller-gated config changes, the gate.md
# routing row, and the reference sweep (history, the migration note, tests
# and the generated registry excepted).

SKILL_MD="skills/linting-workflow-skill/SKILL.md"

@test "lint_retire: workflow skill carries the moved Java and C# detection" {
    [ -f "$SKILL_MD" ]
    grep -qi 'checkstyle' "$SKILL_MD"
    grep -qi 'spotbugs' "$SKILL_MD"
    grep -qi 'dotnet format' "$SKILL_MD"
    grep -q '\.csproj' "$SKILL_MD"
    grep -q '\.java' "$SKILL_MD"
}

@test "lint_retire: workflow skill carries the multi-language rule" {
    grep -q 'Several languages in one repo' "$SKILL_MD"
    grep -q 'per-language totals' "$SKILL_MD"
}

@test "lint_retire: workflow skill carries the no-global-installs rule" {
    grep -q 'Do not install global tooling' "$SKILL_MD"
    grep -q 'missing linter or skill is reported, not worked around' "$SKILL_MD"
}

@test "lint_retire: workflow skill carries the uncommitted-changes auto-fix guard" {
    # Caller-approved files are in scope even when dirty; other dirty files
    # are reported, not auto-fixed (gate mode lints before the phase commit).
    grep -q 'files the caller asked you to lint and fix are approved' "$SKILL_MD"
    grep -q 'reported, not auto-fixed, unless the caller approves' "$SKILL_MD"
}

@test "lint_retire: workflow skill carries the severity classification and report format" {
    grep -q '| ERROR |' "$SKILL_MD"
    grep -q 'Must fix before merge' "$SKILL_MD"
    grep -q 'Files Analyzed' "$SKILL_MD"
    grep -q 'Auto-Fixes Applied' "$SKILL_MD"
    grep -q 'Remaining Issues by severity' "$SKILL_MD"
    grep -q 'Summary totals' "$SKILL_MD"
}

@test "lint_retire: workflow skill carries the lint-only bash scope" {
    grep -q 'never touch `.env`' "$SKILL_MD"
}

@test "lint_retire: workflow skill commits only when asked" {
    # The unconditional commit block is gone; committing is caller-gated.
    ! grep -q 'git add \.' "$SKILL_MD"
    grep -qi 'Commit only when asked' "$SKILL_MD"
}

@test "lint_retire: config changes are caller-gated too" {
    grep -q 'Create or change linter config only when asked' "$SKILL_MD"
}

@test "lint_retire: executor named in the skill, routing with fallback in gate.md" {
    # The skill only names its executor (frontmatter description); the
    # routing — worker + skill, changed-files scope, inline fallback, and
    # the worker-pulls-no-skills caveat — lives in the gate delegate table.
    grep -q 'civiltekk-worker-subagent' "$SKILL_MD"
    GATE_MD="skills/plan-execution-skill/references/modes/gate.md"
    grep -q 'civiltekk-worker-subagent.*linting-workflow-skill' "$GATE_MD"
    grep -q "the phase's changed files" "$GATE_MD"
    grep -q 'linting-inline-skill' "$GATE_MD"
    grep -q 'pulls no skills' "$GATE_MD"
}

@test "lint_retire: no live file names linting-subagent" {
    # The retire-route proof sweep. Excluded: history (PLANS, LEARNINGS,
    # CHANGELOG), the migration note that documents the retirement itself,
    # the generated registry, and tests/ (this file and the prune pin name
    # it to pin its absence). The README history notice is a single line
    # starting with "Current count:" and is filtered, not the whole file.
    local hits
    hits=$(grep -rnE '(^|[^A-Za-z-])linting-subagent($|[^A-Za-z-])' \
        --exclude-dir=node_modules --exclude-dir=.git --exclude-dir=PLANS \
        --exclude-dir=LEARNINGS --exclude-dir=tests --exclude-dir=.codegraph \
        --exclude=CHANGELOG.md --exclude=MIGRATION.md --exclude=registry.json \
        . | grep -v 'Current count:' || true)
    [ -z "$hits" ] || { echo "residual linting-subagent references:" >&3; echo "$hits" >&3; false; }
}

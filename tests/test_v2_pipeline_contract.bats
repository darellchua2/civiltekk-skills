#!/usr/bin/env bats

# Consolidated pipeline/plan command contract guard (#656; inherits the
# #613/#617 guard for the former /run-worktree-pipeline-v2 entry). The -v2
# commands were merged into their parents with INLINE as the default and
# subagent orchestration as explicit opt-in (user request + OpenCode +
# deps resolve, else inline with a note). #774 (unification): the
# /run-worktree-pipeline command is deleted outright — the
# worktree-pipeline-skill's own trigger is the only invocation path, so the
# phrase pins re-point from the deleted template to the skill body.

SETUP_ROOT="."
PIPE_KEY="run-worktree-pipeline"
PLAN_KEY="run-plan"
WP_SKILL="skills/worktree-pipeline-skill/SKILL.md"
PRESET="installer/presets/pack-inline-workers.json"

plan_template() {
  node -e "const c=require('./deploy/opencode.json').commands['${PLAN_KEY}'];console.log(c.template)"
}

@test "pipeline: the run-worktree-pipeline command key is gone (unification, #774)" {
  # Fails on the pre-#774 tree: the key is present there.
  run node -e "const c=require('./deploy/opencode.json').commands;process.exit(('${PIPE_KEY}' in c) ? 1 : 0)"
  [ "$status" -eq 0 ]
}

@test "pipeline: the skill carries the zero-subagent default" {
  run grep -c "zero subagents" "$WP_SKILL"
  [ "$status" -eq 0 ] && [ "$output" -ge 1 ]
}

@test "pipeline: the skill carries in-session checklist mechanics for steps 7/9/10" {
  run grep -c "code-review-inline-skill" "$WP_SKILL"
  [ "$status" -eq 0 ] && [ "$output" -ge 1 ]
  run grep -c "requirements-inline-skill" "$WP_SKILL"
  [ "$status" -eq 0 ] && [ "$output" -ge 1 ]
  run grep -c "civiltekk-pr-workflow-skill" "$WP_SKILL"
  [ "$status" -eq 0 ] && [ "$output" -ge 1 ]
  run grep -c "create route" "$WP_SKILL"
  [ "$status" -eq 0 ] && [ "$output" -ge 1 ]
  run grep -c "reviewer-baseline-skill" "$WP_SKILL"
  [ "$status" -eq 0 ] && [ "$output" -ge 1 ]
}

@test "pipeline: named skills are lean-visible with shipped allows" {
    # #752: the template and worktree-pipeline-skill name these skills, so a
    # lean deploy (deny-all-first + allows) must be able to load every one.
    # architecture-review-skill is a soft Step 7 route with no requiresSkills
    # edge — the lean-closure guard (skill_profiles.bats) stays green if it is
    # dropped from lean, so membership is pinned here by name.
    # Pattern: test_code_review_inline_skill.bats "lean profile + runtime allow rule".
    run node -e "
    const lean = require('./deploy/skill-profiles.json').lean;
    const rules = require('./deploy/opencode.json').permissions;
    const named = [
      'worktree-pipeline-skill',
      'plan-execution-skill',
      'code-review-inline-skill',
      'civiltekk-pr-workflow-skill',
      'architecture-review-skill',
    ];
    const notLean = named.filter(s => !lean.includes(s));
    const noAllow = named.filter(s => !rules.some(r => r.action === 'skill' && r.resource === s && r.effect === 'allow'));
    if (notLean.length || noAllow.length) {
      console.error('not in lean: ' + (notLean.join(', ') || 'none') + '; no shipped allow: ' + (noAllow.join(', ') || 'none'));
      process.exit(1);
    }
    "
    [ "$status" -eq 0 ]
}

@test "pipeline: the skill carries the explicit opt-in arm sentence" {
  run grep -c "explicitly requested" "$WP_SKILL"
  [ "$status" -eq 0 ] && [ "$output" -ge 1 ]
}

@test "plan: routes inline by default with subagent opt-in" {
  run plan_template
  [[ "$output" == *"--inline"* ]]
  [[ "$output" == *"plan-execution-skill"* ]]
  [[ "$output" == *"explicit user request"* ]]
}

@test "commands: both -v2 keys are gone (hard-delete, #656)" {
  run node -e "const c=require('./deploy/opencode.json').commands;process.exit(('run-worktree-pipeline-v2' in c || 'run-plan-v2' in c) ? 1 : 0)"
  [ "$status" -eq 0 ]
}

@test "pipeline: no Docker dead-letter agent paths in any command template" {
  run grep -c "app/.opencode/agents" deploy/opencode.json
  [ "$status" -eq 1 ]
  [ "$output" = "0" ]
}

@test "pipeline: preset description carries no preflight caveat" {
  run grep -c "lack the pipeline skill" "$PRESET"
  [ "$status" -eq 1 ]
  [ "$output" = "0" ]
}

@test "pipeline: every inline-workers preset skill resolves on disk" {
  run node -e "
    const fs = require('fs');
    const skills = require('./$PRESET').skills;
    const missing = skills.filter(s => !fs.existsSync('skills/' + s + '/SKILL.md'));
    if (missing.length) { console.error('missing: ' + missing.join(', ')); process.exit(1); }
  "
  [ "$status" -eq 0 ]
}

@test "pipeline: preflight is arm-aware (both executor skills named)" {
  run grep -c "plan-execution-skill --inline" skills/worktree-pipeline-skill/SKILL.md
  [ "$status" -eq 0 ]
  [ "$output" -ge 1 ]
  run grep -c "resolved per arm" skills/worktree-pipeline-skill/SKILL.md
  [ "$status" -eq 0 ]
  [ "$output" -ge 1 ]
}

@test "arm rule: the executor carries the routing one-liner (skill-layer pin)" {
  run grep -c "explicit user request" skills/plan-execution-skill/SKILL.md
  [ "$status" -eq 0 ]
  [ "$output" -ge 1 ]
}

@test "pipeline: step authoring rules demand checks that can fail (#758)" {
  # §6c: a test/guard step's Done-when must fail before the edit; a derived
  # guard ships a committed negative fixture. §6d's self-check names both.
  local wp=skills/worktree-pipeline-skill/SKILL.md
  run grep -c "fails on the unmodified tree" "$wp"
  [ "$status" -eq 0 ] && [ "$output" -ge 2 ]
  run grep -c "committed negative fixture" "$wp"
  [ "$status" -eq 0 ] && [ "$output" -ge 2 ]
}

# =============================================================================
# #765 — LEARNINGS-retirement guards: preflight (duplicate + stale target),
# staged-tree gate greps, worker brief, zero-checks watcher classification,
# commit-message gate. Pins are phrase greps per the #758 precedent; the
# fixtures exercise the documented probe forms (plain git/grep only — CI
# images lack ripgrep). Every pin fails against the pre-#765 tree.
# =============================================================================

@test "pipeline: preflight searches open and closed duplicate tickets (#765)" {
  local wp=skills/worktree-pipeline-skill/SKILL.md
  run grep -c "Duplicate-target search" "$wp"
  [ "$status" -eq 0 ] && [ "$output" -ge 1 ]
  run grep -c "open AND closed" "$wp"
  [ "$status" -eq 0 ] && [ "$output" -ge 1 ]
}

@test "pipeline: re-validation carries the fresh-base target-state re-check (#765)" {
  local wp=skills/worktree-pipeline-skill/SKILL.md
  run grep -c "target-state re-check" "$wp"
  [ "$status" -eq 0 ] && [ "$output" -ge 1 ]
  run grep -c 'git cat-file -e "origin/<base>:<path>"' "$wp"
  [ "$status" -eq 0 ] && [ "$output" -ge 1 ]
  # Absence means delivered ONLY for removal targets; an addition target
  # is expected to be absent (the precondition), never "already done".
  run grep -c "requested end state" "$wp"
  [ "$status" -eq 0 ] && [ "$output" -ge 1 ]
  run grep -c "removal target" "$wp"
  [ "$status" -eq 0 ] && [ "$output" -ge 1 ]
  run grep -c "addition target" "$wp"
  [ "$status" -eq 0 ] && [ "$output" -ge 1 ]
}

@test "pipeline: PLAN references acceptance greps instead of quoting them (#765)" {
  local wp=skills/worktree-pipeline-skill/SKILL.md
  run grep -c "Acceptance greps are referenced, not quoted" "$wp"
  [ "$status" -eq 0 ] && [ "$output" -ge 1 ]
}

@test "pipeline: gate greps run on the staged tree (#765)" {
  local wp=skills/worktree-pipeline-skill/SKILL.md
  # --cached after staging the intended files IS staged-tree evidence;
  # --untracked remains the working-tree form.
  run grep -c "git grep --cached" "$wp"
  [ "$status" -eq 0 ] && [ "$output" -ge 1 ]
  run grep -c "git grep --untracked" "$wp"
  [ "$status" -eq 0 ] && [ "$output" -ge 1 ]
}

@test "pipeline: worker brief carries the credential and install rules verbatim (#765)" {
  local wp=skills/worktree-pipeline-skill/SKILL.md
  run grep -c "Never dump the environment" "$wp"
  [ "$status" -eq 0 ] && [ "$output" -ge 1 ]
  run grep -cF '${VAR+x}' "$wp"
  [ "$status" -eq 0 ] && [ "$output" -ge 1 ]
  run grep -cF '${VAR:-' "$wp"
  [ "$status" -eq 0 ] && [ "$output" -ge 1 ]
  run grep -c "credential variables unset" "$wp"
  [ "$status" -eq 0 ] && [ "$output" -ge 1 ]
  run grep -c "in-worktree environment" "$wp"
  [ "$status" -eq 0 ] && [ "$output" -ge 1 ]
  run grep -cF 'throwaway `HOME`' "$wp"
  [ "$status" -eq 0 ] && [ "$output" -ge 1 ]
}

@test "pipeline: zero-checks watcher classifies lanes before merging (#765)" {
  local wp=skills/worktree-pipeline-skill/SKILL.md
  run grep -c "trigger gap, not a pass" "$wp"
  [ "$status" -eq 0 ] && [ "$output" -ge 1 ]
  run grep -c "stop and report, never merge" "$wp"
  [ "$status" -eq 0 ] && [ "$output" -ge 1 ]
  run grep -c "CI-less" "$wp"
  [ "$status" -eq 0 ] && [ "$output" -ge 1 ]
  run grep -c "push-only validation lane" "$wp"
  [ "$status" -eq 0 ] && [ "$output" -ge 1 ]
  # A push match alone never authorizes the final decision.
  run grep -c "green-lights a checkless PR" "$wp"
  [ "$status" -eq 0 ] && [ "$output" -ge 1 ]
}

@test "pipeline: commit-message gate is canonicalized and sits at every push (#765)" {
  local wp=skills/worktree-pipeline-skill/SKILL.md
  local gc=skills/civiltekk-git-commits-skill
  local pe=skills/plan-execution-skill/references/modes
  # Canonical contract exists and carries the deep rules.
  [ -f "$gc/references/commit-message-gate.md" ]
  run grep -c -- "--strict" "$gc/references/commit-message-gate.md"
  [ "$status" -eq 0 ] && [ "$output" -ge 1 ]
  run grep -c "footer-leading-blank" "$gc/references/commit-message-gate.md"
  [ "$status" -eq 0 ] && [ "$output" -ge 1 ]
  run grep -c "fail closed" "$gc/references/commit-message-gate.md"
  [ "$status" -eq 0 ] && [ "$output" -ge 1 ]
  run grep -c "blank-line-separated footer" "$gc/references/commit-message-gate.md"
  [ "$status" -eq 0 ] && [ "$output" -ge 1 ]
  # The pipeline's own summary keeps the rule phrases; the canonical file
  # carries the definition (asserted above).
  run grep -c -- "--strict" "$wp"
  [ "$status" -eq 0 ] && [ "$output" -ge 1 ]
  run grep -c "footer-leading-blank" "$wp"
  [ "$status" -eq 0 ] && [ "$output" -ge 1 ]
  run grep -c "fail closed" "$wp"
  [ "$status" -eq 0 ] && [ "$output" -ge 1 ]
  run grep -c "blank-line-separated footer" "$wp"
  [ "$status" -eq 0 ] && [ "$output" -ge 1 ]
  run grep -c "no commitlint" "$wp"
  [ "$status" -eq 0 ] && [ "$output" -ge 1 ]
  run grep -c "squash message" "$wp"
  [ "$status" -eq 0 ] && [ "$output" -ge 1 ]
  # The pipeline points at the canonical contract.
  run grep -c "canonical contract lives in" "$wp"
  [ "$status" -eq 0 ] && [ "$output" -ge 1 ]
  # The 6e snippet arms the gate per pattern (one config alone is enough)
  # and runs pipefail so no failure is masked.
  run grep -c "commitlint_gate=0" "$wp"
  [ "$status" -eq 0 ] && [ "$output" -ge 1 ]
  run grep -c "set -e -o pipefail" "$wp"
  [ "$status" -eq 0 ] && [ "$output" -ge 1 ]
  # Both phase-mode push owners carry the operative gate (strict, real
  # config, fail closed) — with the check positioned before the push.
  local f
  for f in "$pe/inline.md" "$pe/gate.md"; do
    [ -f "$f" ]
    run grep -c "Commit-message gate before the push" "$f"
    [ "$status" -eq 0 ] && [ "$output" -ge 1 ]
    run grep -c -- "commitlint --strict" "$f"
    [ "$status" -eq 0 ] && [ "$output" -ge 1 ]
    run grep -c "fail closed" "$f"
    [ "$status" -eq 0 ] && [ "$output" -ge 1 ]
    run grep -c "set -o pipefail" "$f"
    [ "$status" -eq 0 ] && [ "$output" -ge 1 ]
    run grep -c "commit-message gate: rejected" "$f"
    [ "$status" -eq 0 ] && [ "$output" -ge 1 ]
    run awk '/Commit-message gate before the push/{g=NR} /^Then `git push`/{p=NR} END{exit !(g && p && g<p)}' "$f"
    [ "$status" -eq 0 ]
  done
  # Canonical sequence: checked range lookup, pipefail, per-message abort.
  run grep -c "commitlint_gate" "$gc/references/commit-message-gate.md"
  [ "$status" -eq 0 ] && [ "$output" -ge 1 ]
  run grep -c "set -o pipefail" "$gc/references/commit-message-gate.md"
  [ "$status" -eq 0 ] && [ "$output" -ge 1 ]
  run grep -c "rev-list failed" "$gc/references/commit-message-gate.md"
  [ "$status" -eq 0 ] && [ "$output" -ge 1 ]
  run grep -c "no queued commit" "$gc/references/commit-message-gate.md"
  [ "$status" -eq 0 ] && [ "$output" -ge 1 ]
  run grep -c "rejected" "$gc/references/commit-message-gate.md"
  [ "$status" -eq 0 ] && [ "$output" -ge 1 ]
  # The multi-commit range anchors at the pre-commit base, not origin/base.
  run grep -c "PRE_BASE" "$gc/references/commit-message-gate.md"
  [ "$status" -eq 0 ] && [ "$output" -ge 2 ]
  # The 6e runnable snippet runs the gate BETWEEN commit and push.
  run awk '/^git commit -m "docs\(plan\)/{blk=1} blk && /commitlint --strict/{g=NR} blk && /^git push -u origin/{p=NR} blk && /^```/{exit} END{exit !(blk && g && p && g<p)}' "$wp"
  [ "$status" -eq 0 ]
}

@test "pipeline: non-closing lanes keep the footer rule without commitlint (#765)" {
  local wp=skills/worktree-pipeline-skill/SKILL.md
  run grep -c "no commitlint" "$wp"
  [ "$status" -eq 0 ] && [ "$output" -ge 1 ]
  run grep -c "squash message" "$wp"
  [ "$status" -eq 0 ] && [ "$output" -ge 1 ]
}

@test "pipeline: fixture - cat-file probe detects a delivered target (#765)" {
  # The documented Step 5 probe form: `git cat-file -e "origin/<base>:<path>"`.
  # HEAD stands in for the base ref here; for a removal target absence is
  # delivery, for an addition target presence is delivery — the probe
  # outcome maps to the ticket's requested end state.
  local d
  d="$(mktemp -d)" || return 1
  git init -q -b main "$d" 2>/dev/null
  git -C "$d" -c user.email=t@example -c user.name=t commit -q --allow-empty -m init
  echo x > "$d/target.txt"
  git -C "$d" add target.txt
  git -C "$d" -c user.email=t@example -c user.name=t commit -q -m add
  run git -C "$d" cat-file -e "HEAD:target.txt"
  [ "$status" -eq 0 ]
  git -C "$d" rm -q target.txt
  git -C "$d" -c user.email=t@example -c user.name=t commit -q -m remove
  run git -C "$d" cat-file -e "HEAD:target.txt"
  [ "$status" -ne 0 ]
  rm -rf "$d"
}

@test "pipeline: fixture - lane detection sees push-only and pull_request lanes (#765)" {
  # The documented 10b DISCOVERY classifier: one broad grep over
  # .github/workflows on the base ref matching EITHER trigger kind in any
  # YAML form (block or list); a manual-only workflow is not a lane and
  # must not inflate the count. The merge decision itself is prose in the
  # skill (any hit stops; push alone never authorizes).
  local d
  d="$(mktemp -d)" || return 1
  mkdir -p "$d/.github/workflows"
  printf 'on:\n  pull_request:\n    branches: [dev]\njobs:\n  t:\n    runs-on: ubuntu-latest\n    steps:\n      - run: echo hi\n' > "$d/.github/workflows/pr.yml"
  printf 'on: [push, workflow_dispatch]\njobs:\n  v:\n    runs-on: ubuntu-latest\n    steps:\n      - run: echo hi\n' > "$d/.github/workflows/push.yml"
  printf 'on:\n  workflow_dispatch:\n' > "$d/.github/workflows/manual.yml"
  git init -q -b main "$d" 2>/dev/null
  git -C "$d" add .github
  git -C "$d" -c user.email=t@example -c user.name=t commit -q -m lanes
  run git -C "$d" grep -ilE '(pull_request|push)' HEAD -- .github/workflows
  [ "$status" -eq 0 ]
  [ "${#lines[@]}" -eq 2 ]
  rm -rf "$d"
}

@test "pipeline: fixture - no lane at all is the CI-less discovery outcome (#765)" {
  local d
  d="$(mktemp -d)" || return 1
  mkdir -p "$d/.github/workflows"
  # Files exist but none carries a pull_request/push trigger (manual-only
  # workflow): the discovery count is zero — the CI-less-for-this-PR case.
  printf 'on:\n  workflow_dispatch:\njobs:\n  m:\n    runs-on: ubuntu-latest\n    steps:\n      - run: echo hi\n' > "$d/.github/workflows/manual.yml"
  git init -q -b main "$d" 2>/dev/null
  git -C "$d" add .github
  git -C "$d" -c user.email=t@example -c user.name=t commit -q -m manual-only
  run git -C "$d" grep -ilE '(pull_request|push)' HEAD -- .github/workflows
  [ "$status" -ne 0 ]
  [ "${#lines[@]}" -eq 0 ]
  rm -rf "$d"
}

@test "pipeline: fixture - gate detection arms on one config alone (#765)" {
  # The documented detection checks each pattern on its own: a repo with
  # only commitlint.config.mjs arms the gate; a repo with neither pattern
  # does not.
  local d gate
  d="$(mktemp -d)" || return 1
  printf 'module.exports = {};\n' > "$d/commitlint.config.mjs"
  gate=0
  for f in "$d"/commitlint.config.* "$d"/.commitlintrc*; do
    if [ -f "$f" ]; then gate=1; fi
  done
  [ "$gate" -eq 1 ]
  rm -rf "$d"
  d="$(mktemp -d)" || return 1
  gate=0
  for f in "$d"/commitlint.config.* "$d"/.commitlintrc*; do
    if [ -f "$f" ]; then gate=1; fi
  done
  [ "$gate" -eq 0 ]
  rm -rf "$d"
}

@test "pipeline: fixture - gate sequence aborts on a rejected earlier message (#765)" {
  # The canonical fail-closed sequence with a stub linter (no commitlint
  # prerequisite), run INSIDE the fixture repo: rev-list checks newest
  # first, so the sequence validates the rejected NEWEST message before
  # the clean older one — the unguarded loop would keep going and exit 0
  # (masked by the later pass); the explicit per-message abort must exit
  # nonzero and never validate the later message.
  local d log
  d="$(mktemp -d)" || return 1
  mkdir -p "$d/bin"
  log="$d/log"
  {
    echo '#!/bin/sh'
    echo 'line="$(head -n 1)"'
    echo 'printf "%s\n" "$line" >> "$GATE_LOG"'
    echo 'case "$line" in *warn-flag*) exit 1;; *) exit 0;; esac'
  } > "$d/bin/npx"
  chmod +x "$d/bin/npx"
  git init -q -b main "$d" 2>/dev/null
  git -C "$d" -c user.email=t@example -c user.name=t commit -q --allow-empty -m "feat: clean older message"
  git -C "$d" -c user.email=t@example -c user.name=t commit -q --allow-empty -m "feat: warn-flag latest message"
  # Setup preconditions: stub in place and resolving first, the synthetic
  # history is exactly the two intended commits (newest = rejected), and
  # the evidence log starts empty.
  [ -x "$d/bin/npx" ]
  run git -C "$d" rev-list --count HEAD
  [ "$status" -eq 0 ] && [ "$output" -eq 2 ]
  run git -C "$d" log --format=%s
  [ "$status" -eq 0 ]
  [ "${#lines[@]}" -eq 2 ]
  [ "${lines[0]}" = "feat: warn-flag latest message" ]
  [ "${lines[1]}" = "feat: clean older message" ]
  [ ! -e "$log" ]
  run env GATE_LOG="$log" PATH="$d/bin:$PATH" bash -c '
    cd -- "$1" || exit 1
    [ -x "$PWD/bin/npx" ] || exit 3
    [ "$(command -v npx)" = "$PWD/bin/npx" ] || exit 3
    set -o pipefail
    range="$(git rev-list HEAD)" || exit 1
    [ -n "$range" ] || exit 1
    for c in $range; do
      git show -s --format=%B "$c" | npx --no-install commitlint --strict || exit 1
    done
    exit 0
  ' _ "$d"
  [ "$status" -ne 0 ]
  # The evidence log demonstrates the specific rejection and no later
  # call: exactly one entry, the warn-flag message, never the clean one
  # (the masked exit-0 form would log two entries or pass silently; a
  # wrong-cwd run would log catalog commits or nothing at all).
  [ -f "$log" ]
  [ "$(wc -l < "$log")" -eq 1 ]
  grep -q "warn-flag" "$log"
  ! grep -q "clean older" "$log"
  rm -rf "$d"
}

#!/usr/bin/env bats

# Consolidated pipeline/plan command contract guard (#656; inherits the
# #613/#617 guard for the former /run-worktree-pipeline-v2 entry). The -v2
# commands were merged into their parents with INLINE as the default and
# subagent orchestration as explicit opt-in (user request + OpenCode +
# deps resolve, else inline with a note). #774 (unification): the pipeline
# command is deleted outright — the
# worktree-pipeline-skill's own trigger is the only invocation path, so the
# phrase pins re-point from the deleted template to the skill body.
# #808 (routerization): the skill body is now a hub-and-spoke router —
# every-run contract pins stay on SKILL.md; per-phase pins re-point to the
# references/phases/* side files (the per-phrase inventory is in the
# routerize commit body).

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
  # #808: §6c/§6d live in the PLAN-authoring side file.
  local wp=skills/worktree-pipeline-skill/references/phases/6-plan-authoring.md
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
  # #808: Step 3 mechanics live in the ticket-setup side file.
  local wp=skills/worktree-pipeline-skill/references/phases/2-5-ticket-setup.md
  run grep -c "Duplicate-target search" "$wp"
  [ "$status" -eq 0 ] && [ "$output" -ge 1 ]
  run grep -c "open AND closed" "$wp"
  [ "$status" -eq 0 ] && [ "$output" -ge 1 ]
}

@test "pipeline: re-validation carries the fresh-base target-state re-check (#765)" {
  # #808: Step 5 mechanics live in the ticket-setup side file.
  local wp=skills/worktree-pipeline-skill/references/phases/2-5-ticket-setup.md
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
  # #808: §6c authoring rules live in the PLAN-authoring side file.
  local wp=skills/worktree-pipeline-skill/references/phases/6-plan-authoring.md
  run grep -c "Acceptance greps are referenced, not quoted" "$wp"
  [ "$status" -eq 0 ] && [ "$output" -ge 1 ]
}

@test "pipeline: gate greps run on the staged tree (#765)" {
  # #808: Step 8 staged-tree rules live in the review/execute side file.
  local wp=skills/worktree-pipeline-skill/references/phases/7-9-review-execute.md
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
  # #808: 10b zero-checks classification lives in the PR-merge side file.
  local wp=skills/worktree-pipeline-skill/references/phases/10-pr-merge.md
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
  # #808 split: the summary phrases stay router-resident (SKILL.md); the
  # 6e snippet phrases (commitlint_gate=0, set -e -o pipefail, awk order)
  # live in the PLAN-authoring side file (p6).
  local wp=skills/worktree-pipeline-skill/SKILL.md
  local p6=skills/worktree-pipeline-skill/references/phases/6-plan-authoring.md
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
  run grep -c "commitlint_gate=0" "$p6"
  [ "$status" -eq 0 ] && [ "$output" -ge 1 ]
  run grep -c "set -e -o pipefail" "$p6"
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
  run awk '/^git commit -m "docs\(plan\)/{blk=1} blk && /commitlint --strict/{g=NR} blk && /^git push -u origin/{p=NR} blk && /^```/{exit} END{exit !(blk && g && p && g<p)}' "$p6"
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

# =============================================================================
# #782 — Probe-writing rules: an alternation takes -E, and an absence probe's
# base counterexample must match before its staged result counts. One owner:
# worktree-pipeline-skill Step 8 states them; architecture-review-skill §6
# points there and keeps no copy. Pins are phrase greps per the #758
# precedent; the fixture exercises the two documented probe forms (plain git
# only). Every pin fails against the pre-#782 tree.
# =============================================================================

@test "pipeline: gate greps state the alternation and absence-probe rules (#782)" {
  # #808: the probe rules live in the review/execute side file (Step 8).
  local wp=skills/worktree-pipeline-skill/references/phases/7-9-review-execute.md
  run grep -c 'An alternation takes `-E`' "$wp"
  [ "$status" -eq 0 ] && [ "$output" -ge 1 ]
  run grep -c 'run against the base tree first' "$wp"
  [ "$status" -eq 0 ] && [ "$output" -ge 1 ]
  run grep -c 'must match there before its staged result counts' "$wp"
  [ "$status" -eq 0 ] && [ "$output" -ge 1 ]
  # A form this branch introduced has no base counterexample: the commit
  # before the edit stands in, or the rule calls a correct pattern wrong.
  run grep -c 'in place of `origin/<base>`' "$wp"
  [ "$status" -eq 0 ] && [ "$output" -ge 1 ]
  # A counterexample that reads 1 means the pattern is wrong, not the tree.
  run grep -c 'also reads 1 means the pattern is wrong' "$wp"
  [ "$status" -eq 0 ] && [ "$output" -ge 1 ]
  # The two documented forms: the base counterexample, then the staged read.
  run grep -cF "git grep -E -e '<pattern>' origin/<base> -- <paths>" "$wp"
  [ "$status" -eq 0 ] && [ "$output" -ge 1 ]
  run grep -cF "git grep --cached -E -e '<pattern>' -- <paths>" "$wp"
  [ "$status" -eq 0 ] && [ "$output" -ge 1 ]
}

@test "architecture-review: plan atomicity check points at the probe rules and keeps no copy (#782)" {
  local ar=skills/architecture-review-skill/SKILL.md
  # #808: the probe rules' owner is the review/execute side file; the
  # control greps read it (not the router) so the one-owner rule holds.
  local wp=skills/worktree-pipeline-skill/references/phases/7-9-review-execute.md
  # §6 still rejects a Done-when with no pre-edit counterexample...
  run grep -c 'a check with no pre-edit counterexample' "$ar"
  [ "$status" -eq 0 ] && [ "$output" -ge 1 ]
  # ...names the owner of the probe rules, inside the §6 section. The range
  # check anchors on ASCII only: a stand-in dot cannot match the two-byte
  # section sign, and a pattern that cannot match reads as "not in §6".
  run grep -c '`worktree-pipeline-skill` Step 8' "$ar"
  [ "$status" -eq 0 ] && [ "$output" -ge 1 ]
  run awk '/^## .*6\. Plan Atomicity Check/{s=1; next} s && /^## /{s=0} s && /worktree-pipeline-skill. Step 8/{f=1} END{exit !f}' "$ar"
  [ "$status" -eq 0 ]
  # ...and keeps no copy: one phrase of each rule reads 0 here while the
  # same command reads it in the owner (the control that proves it can
  # match).
  local phrase
  for phrase in 'An alternation takes `-E`' 'must match there before its staged result counts'; do
    run grep -c "$phrase" "$ar"
    [ "$status" -eq 1 ] && [ "$output" = "0" ]
    run grep -c "$phrase" "$wp"
    [ "$status" -eq 0 ] && [ "$output" -ge 1 ]
  done
}

@test "pipeline: fixture - an alternation needs -E and an absence probe matches the base first (#782)" {
  # The two documented Step 8 probe forms on a scratch index: the base
  # carries two retired lines, the index has them removed. Without -E the
  # probe exits 1 on BOTH trees (0 against 0) — a pass that searched
  # nothing — and only the base counterexample exposes it; with -E the base
  # reads 2, so the staged exit 1 is a real absence. Git config is isolated
  # so "basic regex by default" is what is tested, not the runner's setting.
  # HEAD stands in for the base ref here.
  local d
  d="$(mktemp -d)" || return 1
  export GIT_CONFIG_GLOBAL=/dev/null GIT_CONFIG_NOSYSTEM=1
  git init -q -b main "$d" 2>/dev/null
  git -C "$d" -c user.email=t@example -c user.name=t commit -q --allow-empty -m init
  printf 'alpha\nbeta\nkeep\n' > "$d/f.txt"
  git -C "$d" add f.txt
  git -C "$d" -c user.email=t@example -c user.name=t commit -q -m base
  printf 'keep\n' > "$d/f.txt"
  git -C "$d" add f.txt
  # No -E: basic regex, the pipe is a literal — nothing on either tree.
  run git -C "$d" grep --cached -c -e 'alpha|beta' -- f.txt
  [ "$status" -eq 1 ] && [ -z "$output" ]
  run git -C "$d" grep -c -e 'alpha|beta' HEAD -- f.txt
  [ "$status" -eq 1 ] && [ -z "$output" ]
  # With -E the base counterexample matches (exit 0, both lines)...
  run git -C "$d" grep -E -c -e 'alpha|beta' HEAD -- f.txt
  [ "$status" -eq 0 ] && [ "$output" = "HEAD:f.txt:2" ]
  # ...so the staged exit 1 is an absence, not a broken pattern.
  run git -C "$d" grep --cached -E -c -e 'alpha|beta' -- f.txt
  [ "$status" -eq 1 ] && [ -z "$output" ]
  # Control: the same staged form still finds what remains.
  run git -C "$d" grep --cached -E -c -e 'keep' -- f.txt
  [ "$status" -eq 0 ] && [ "$output" = "f.txt:1" ]
  rm -rf "$d"
}

@test "pipeline: the merge watcher authorizes on the rollup, not the watch exit status alone (#791)" {
  # gh pr checks --watch exits 0 on a CANCELLED check (gh tallies it apart
  # from failures and reads only its failed/pending counts for the exit
  # status), so the pre-#791 rule — exit 0 as the primary green signal, the
  # rollup counted only on a non-zero exit — merged
  # betekk/canvastekk-frontend-nextjs#5239 with its test run cancelled.
  # Fails on the pre-fix tree: both old sentences are present, the new ones
  # absent. #808: the rollup rules live in the PR-merge side file.
  local wp=skills/worktree-pipeline-skill/references/phases/10-pr-merge.md flat_file
  # Newline+indent normalized: the phrases wrap across lines in the markdown.
  flat_file="$(mktemp)" || return 1
  tr '\n' ' ' < "$wp" | tr -s ' ' > "$flat_file"
  # `run` + a status assertion: a bare `! grep` never fails under set -e.
  run grep -qiF 'exit 0 remains the primary green signal' "$flat_file"
  [ "$status" -eq 1 ]
  run grep -qiF 'the green watch, not the count, authorizes merging' "$flat_file"
  [ "$status" -eq 1 ]
  run grep -qiF 'never the exit code alone' "$flat_file"
  [ "$status" -eq 0 ]
  run grep -qiF 'Merge only when the watch exited 0 **and** the count is 0' "$flat_file"
  [ "$status" -eq 0 ]
  run grep -qiF 'gh pr view -R <owner/name> <num> --json statusCheckRollup' "$wp"
  [ "$status" -eq 0 ]
  rm -f "$flat_file"
}

@test "pipeline: fixture - the documented rollup count reads a cancelled check as red and a skipped one as clear (#791)" {
  # The documented 10b count, extracted from the side file so the test runs
  # the shipped expression. It is read on EVERY watch exit, because gh's exit
  # status ignores CANCELLED. SKIPPED/NEUTRAL stay clear (#644: a docs-only
  # PR still merges); a pending run is not red — the watch exit status
  # covers it. Pins the expression: it passes before and after the #791 fix.
  # #808: the expression lives in the PR-merge side file.
  local prog
  prog="$(grep -o "jq '\[\.statusCheckRollup\[\] .*'" skills/worktree-pipeline-skill/references/phases/10-pr-merge.md | sed "s/^jq '//; s/'\$//")"
  [ -n "$prog" ]
  rollup() { printf '%s' "$1" | jq "$prog"; }
  # The #5239 shape: one cancelled run beside passed and skipped ones.
  run rollup '{"statusCheckRollup":[{"conclusion":"SUCCESS"},{"conclusion":"SKIPPED"},{"conclusion":"CANCELLED"}]}'
  [ "$status" -eq 0 ] && [ "$output" = "1" ]
  run rollup '{"statusCheckRollup":[{"conclusion":"FAILURE"},{"conclusion":"TIMED_OUT"},{"conclusion":"CANCELLED"}]}'
  [ "$status" -eq 0 ] && [ "$output" = "3" ]
  # #644 stays true: passed, skipped and neutral entries read as clear.
  run rollup '{"statusCheckRollup":[{"conclusion":"SUCCESS"},{"conclusion":"SKIPPED"},{"conclusion":"NEUTRAL"}]}'
  [ "$status" -eq 0 ] && [ "$output" = "0" ]
}

@test "pipeline: the merge decision reads the run's own attempt after a rerun" {
  # gh pr checks --watch exited 0 twice on 2026-12-19 (frontend#5206,
  # devops#2038) while a required check had failed or been cancelled; the
  # checks view also carries the previous attempt's conclusion until a
  # rerun reports. Fails on the pre-fix tree: the run-based sentences are
  # absent. #808: the run-based rules live in the PR-merge side file.
  local wp=skills/worktree-pipeline-skill/references/phases/10-pr-merge.md flat_file
  flat_file="$(mktemp)" || return 1
  tr '\n' ' ' < "$wp" | tr -s ' ' > "$flat_file"
  run grep -qiF "merge on the run's own attempt" "$flat_file"
  [ "$status" -eq 0 ]
  run grep -qiF 'merge only on that attempt' "$flat_file"
  [ "$status" -eq 0 ]
  run grep -qiF 'completed success' "$flat_file"
  [ "$status" -eq 0 ]
  run grep -qiF 'gh run watch <run-id>' "$wp"
  [ "$status" -eq 0 ]
  rm -f "$flat_file"
}

@test "pipeline: Guarantees stay router-resident (review restore, 2026-12-22)" {
  # The routerize dropped the monolith's Guarantees section while the commit
  # body and PLAN AC-3 claimed it resident; phrase pins protect pinned
  # content only, so the restored block carries one pin per bullet —
  # unpinned sections are exactly what a compression pass can silently drop.
  local wp=skills/worktree-pipeline-skill/SKILL.md
  run grep -c "never checked out on a feat branch" "$wp"
  [ "$status" -eq 0 ] && [ "$output" -ge 1 ]
  run grep -c "No standalone tick/progress commits" "$wp"
  [ "$status" -eq 0 ] && [ "$output" -ge 1 ]
  run grep -c "hub-and-spoke from the primary session" "$wp"
  [ "$status" -eq 0 ] && [ "$output" -ge 1 ]
}

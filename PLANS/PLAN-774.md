# PLAN: Phase out /run-worktree-pipeline command; skill-first inline prose

**Branch**: feat/774
**Issue**: https://github.com/darellchua2/civiltekk-skills/issues/774
**Base**: dev

## Acceptance Criteria
- [ ] `commands.run-worktree-pipeline` absent from `deploy/opencode.json`; the 5 sibling command keys byte-unchanged
- [ ] `bats tests/` green including the retargeted contract test (absence guard + kept skill-name pins)
- [ ] Zero `/run-worktree-pipeline` strings in live files (PLANS/, LEARNINGS/, CHANGELOG.md excluded)
- [ ] `worktree-pipeline-skill` SKILL.md states the per-repo default-branch rule at Steps 2 and 4
- [ ] `node installer/build-registry.mjs --check` clean
- [ ] #4000 dispositioned (closed with evidence, or remainder named in the PR body)

## Dependency & Consumer Map

| Node (file/module) | Depends on (must precede) | Consumers (who depends on this) | Change risk |
|---------------------|---------------------------|---------------------------------|-------------|
| `deploy/opencode.json` commands block | — | opencode runtime (user-space deploy via setup.sh verbatim copy — setup.sh names no command, verified 2026-09-12), `tests/test_v2_pipeline_contract.bats`, README command table, `installer/presets/pack-inline-workers.json` `$comment` | high |
| `skills/worktree-pipeline-skill/SKILL.md` | 2.1 wording | installed copies (user scope; CFN/CISA/CWE `.agents/`), `ticketing-skill` pointer, `wayfinder-skill` pointer, the deleted command template | med |
| `skills/ticketing-skill/SKILL.md` + `references/phases/create.md` + `README.md` | — | installed copies (CFN, CISA, betekk-skills `.agents/`), `betekk-ticketing-skill` fork (own repo, own ticket), `wayfinder-skill` pointer | med |
| `skills/wayfinder-skill/SKILL.md:36` | — | installed copies | low |
| `skills/civiltekk-pr-workflow-skill/SKILL.md:78` | — | installed copies (CFN, CWE, betekk-skills) | low |
| `README.md` | 1.1 | docs readers; command-count restatements | low |
| `installer/presets/pack-inline-workers.json` | 1.1 wording | installer `init.mjs --preset inline-workers` | low |
| `LEARNINGS/decisions/commands-pin-agent-per-execution-mode.md` | 1.1 | memory readers | low |
| darellchua2/civiltekk-skills#4000 | 2.1 verification | issue subscribers | low |

## Implementation Phases

### Phase 1: Command removal + contract test
- [ ] **1.1** Delete `commands.run-worktree-pipeline` from `deploy/opencode.json` and reword the `create-ticket` description ("use /run-worktree-pipeline for that" → "use the worktree-pipeline-skill for that")
    — **Why:** unification decision D2 — the skill trigger (frontmatter + description) is the only invocation path; the command's `agent: build` pin retires with it (user-approved deviation from the LEARNINGS pin rule); `create-ticket`'s pointer must survive the removal
    — **Done when:** node parse of `deploy/opencode.json` shows the key absent and exactly 5 commands; `git diff` scoped to the commands block touches only that key + the create-ticket description; the absence check fails on the pre-edit tree (key present — counterexample exists)
    — **Consumers affected:** user-space deploys (setup.sh copies verbatim); `worktree-pipeline-preview` untouched
- [ ] **1.2** Retarget `tests/test_v2_pipeline_contract.bats`: drop the `run-worktree-pipeline` template assertions (`PIPE_KEY` :10, template reads :15/:19 for run-plan stay), add an absence guard for the key, keep every skill-name assertion (`code-review-inline-skill` / `civiltekk-pr-workflow-skill` / `reviewer-baseline-skill` phrases per `docs/decisions.md:15`)
    — **Why:** the test reads the deleted key and fails otherwise; the family-closure skill-name pins must survive the retarget (docs/decisions.md:15 — "pinned by name in their family's contract test")
    — **Done when:** `bats tests/test_v2_pipeline_contract.bats` exits 0; the absence-guard assertion is present in the file and fails against the pre-edit tree (key present — counterexample exists)
    — **Consumers affected:** CI
- [ ] **1.3** Phase gate: full `bats tests/` green
    — **Why:** the retarget must not break sibling guards (count drift, isolation, presets, help parity)
    — **Done when:** full bats run exits 0 (fails on the unmodified tree only if 1.1/1.2 are wrong — the suite is the check)
    — **Consumers affected:** release pipeline

### Phase 2: Skill prose (skill-first, inline-only, per-repo default base)
- [ ] **2.1** `skills/worktree-pipeline-skill/SKILL.md`: replace the `:26` Usage line with natural-language invocation ("Invoke with ticket refs: `--dry-run` optional, `[base-branch]`, `<ticket-refs...>` — auto-triggers on 'run the worktree pipeline …'; frontmatter triggers unchanged"); add to Step 4 one sentence stating `feat/<KEY>` is cut from the **ticket repo's default branch** (Step 1 `git symbolic-ref --short refs/remotes/origin/HEAD` rule, `:71-73`) unless an explicit `[base-branch]` was passed — per ticket repo in cross-repo runs; add the matching clause to Step 2's cut line
    — **Why:** D2/D3 — with no command, the slash form in docs misleads; the per-repo default-branch rule must be visible at the worktree boundary (user ask 2026-09-12 — behavior already correct, wording gap only)
    — **Done when:** `grep -c 'run-worktree-pipeline'` on the file returns exactly 1 (the frontmatter trigger line :6 — fails pre-edit: 2 hits); Step 4 names the symbolic-ref rule; Step 2 carries the default-branch clause
    — **Consumers affected:** installed copies (refreshed in installer wave betekk/canvastekk-tracker#4466)
- [ ] **2.2** `skills/ticketing-skill`: `SKILL.md:31` drop the `(/run-worktree-pipeline)` parenthetical, add "(inline, in-session)"; `:227` drop `dev-uat-promotion-skill` from the Boundaries list; `references/phases/create.md:55` re-point to the skill; `README.md:34` mermaid handoff → `worktree-pipeline-skill`
    — **Why:** the command form is gone; `dev-uat-promotion-skill` is deleted by the companion breaking change (betekk/betekk-skills#129)
    — **Done when:** grep for `run-worktree-pipeline` and `dev-uat-promotion` across the four files returns zero (fails pre-edit)
    — **Consumers affected:** installed copies (CFN, CISA, betekk-skills); `betekk-ticketing-skill` fork carries its own re-point in its own ticket
- [ ] **2.3** `skills/wayfinder-skill/SKILL.md:36` → "then `worktree-pipeline-skill` (inline) to execute"; `skills/civiltekk-pr-workflow-skill/SKILL.md:78` → drop the `dev-uat-promotion-skill` pointer sentence
    — **Why:** same pointer-rot class as 2.2
    — **Done when:** greps clean on both files (fail pre-edit)
    — **Consumers affected:** installed copies
- [ ] **2.4** Phase gate: sweep + registry check
    — **Why:** catch stragglers before the docs phase
    — **Done when:** `rg 'run-worktree-pipeline' skills/` returns only the frontmatter trigger; `node installer/build-registry.mjs --check` exits 0
    — **Consumers affected:** —

### Phase 3: Docs, preset, memory
- [ ] **3.1** `README.md`: command-table row (:18) rewritten to the skill (slash-command form dropped), compose line (:21), inline-default paragraph (:23), preset table row (:119), category listing (:313)
    — **Why:** docs must teach the skill trigger, not a deleted command
    — **Done when:** `grep README.md` for `run-worktree-pipeline` returns zero (fails pre-edit: 5 hits); any command-count restatement updated 6→5
    — **Consumers affected:** docs readers
- [ ] **3.2** `installer/presets/pack-inline-workers.json` `$comment` + `description`: replace the `/run-worktree-pipeline` command references with "the worktree-pipeline-skill inline architecture-review route" phrasing
    — **Why:** the preset description cites the deleted command name; the file is hand-maintained — surgical string edits only, never regenerate
    — **Done when:** grep clean; JSON parses (fails pre-edit)
    — **Consumers affected:** installer `init.mjs --preset inline-workers`
- [ ] **3.3** `LEARNINGS/decisions/commands-pin-agent-per-execution-mode.md`: append dated line — pipeline-command half retired 2026-09-12 (unification, epic betekk/canvastekk-tracker#4462); `worktree-pipeline-preview` keeps the plan-pin half of the rule
    — **Why:** the decision's premise (command-pinned agent) retires with the command
    — **Done when:** dated line present
    — **Consumers affected:** memory readers
- [ ] **3.4** Phase gate: full-tree sweep
    — **Why:** belt before the issue disposition
    — **Done when:** `rg 'run-worktree-pipeline'` over the tree returns only PLANS/, LEARNINGS/, CHANGELOG.md hits
    — **Consumers affected:** —

### Phase 4: Issue disposition + final gates
- [ ] **4.1** Verify darellchua2/civiltekk-skills#4000 against the shipped tracker#N override (`skills/worktree-pipeline-skill/SKILL.md` tracker-repo section — `WORKTREE_PIPELINE_TRACKER_REPO` env override + fully-qualified `<owner/name>#N` TICKET_ID); close #4000 with a completion comment if covered, else fold the remainder into this PR and note it in the body
    — **Why:** the open enhancement targets the same ref forms this PR touches — silent drift either way
    — **Done when:** #4000 closed with an evidence comment, or the PR body names the uncovered remainder (never silent)
    — **Consumers affected:** #4000 subscribers
- [ ] **4.2** Final gates: `node installer/build-registry.mjs --check` + full `bats tests/`
    — **Why:** pre-PR verification contract
    — **Done when:** both exit 0
    — **Consumers affected:** release pipeline

## Technical Notes
- `deploy/setup.sh` copies the config verbatim and names no command — no setup.sh change (verified 2026-09-12).
- The user-space command-key deletion belongs to betekk/canvastekk-tracker#4466 (installer wave), NOT this PR.
- `worktree-pipeline-preview` stays (agent: plan). The `agent: build` pin retires with the command (D2, user-approved; LEARNINGS note 3.3).
- No commitlint config in this repo — the §Commit-message gate's footer rule still applies (`Refs:` footer only, never inline).

## Dependencies
- Companion breaking change betekk/betekk-skills#129 (`dev-uat-promotion-skill` deletion) — independent PRs; this repo's cross-repo pointer fixes (2.2, 2.3) land here regardless of merge order.
- Epic: betekk/canvastekk-tracker#4462.

## Risks & Mitigation
- Contract-test retarget misses a pin → Phase 1.3 full-suite gate catches it before push.
- Stray command strings in docs → Phase 3.4 sweep gate.
- #4000 uncovered remainder → explicit PR-body note (never silent).

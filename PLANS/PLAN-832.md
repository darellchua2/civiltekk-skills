# PLAN: Replace linting-subagent with civiltekk-worker-subagent

**Branch**: feat/832
**Issue**: https://github.com/darellchua2/civiltekk-skills/issues/832
**Base**: dev

## Acceptance Criteria
- [x] `agents/linting-subagent.md` is gone, following the `retire` route of `civiltekk-skills-assistant`
- [x] Rules that exist only in the subagent move to `linting-workflow-skill`: Java and C# detection, several languages in one repo, no global tool installs, no auto-fix over uncommitted changes without approval, and the report format
- [x] The skill commits only when asked
- [x] `plan-execution-skill`, `verification-loop-skill`, `linting-inline-skill`, `language-linting-skill` and `opencode-tooling-subagent` no longer name it, and each delegation still works when the worker or the skill isn't installed
- [x] `MIGRATION.md` names the replacement and how to install it
- [x] Registry, tiers, counts and the full bats suite are correct

## Dependency & Consumer Map

| Node (file/module) | Depends on (must precede) | Consumers (who depends on this) | Change risk |
|---------------------|---------------------------|---------------------------------|-------------|
| `skills/linting-workflow-skill/SKILL.md` | — | the worker, workflow skills that extend it | medium |
| delegations (gate mode, tooling subagent) | the skill's new rules | plan execution | medium |
| `agents/linting-subagent.md`, tiers, registry, counts | delegations moved first | installer, README, tests | medium |

## Implementation Phases

### Phase 1: Move the rules, then retire
- [x] **1.1** Tests: the skill carries each moved rule and has no unconditional commit step; no live file names `linting-subagent` (history and the migration note excepted); an install that has it is backed up and pruned by the next setup run without an error (follow the #822 test in `tests/test_install_on_request.bats`)
    — **Why:** a rule lost in the move is a silent change
    — **Done when:** they fail on the unmodified tree
    — **Consumers affected:** CI only
    — **Done:** added `tests/test_linting_retire.bats` (9 tests) and the prune test in `tests/test_install_on_request.bats`; red proof: 9/9 not ok and `rerun_prunes_retired_linting_subagent_reports_and_snapshots` not ok (`registry-removed …` assertion) on the unmodified tree; files: the two test files; fixes: none
- [x] **1.2** `linting-workflow-skill`: add the subagent's own rules in short form and make committing conditional on being asked. Point to `language-linting-skill` for per-language rules instead of copying them. Keep the file's size close to today's by removing text the moved rules replace
    — **Why:** the worker knows only what the skill tells it
    — **Done when:** its part of 1.1 passes
    — **Consumers affected:** every user of the skill
    — **Done:** rewrote `skills/linting-workflow-skill/SKILL.md` — moved rules (see Trace ledger), "Who runs me" capability binding with Other/none fallback, commit gated on being asked (`git add <linted files>`, the unconditional `git add .` block removed), per-language rules deferred to `language-linting-skill`, Iteration Protocol kept verbatim; files: the one SKILL.md; fixes: restored the subagent's verbatim report template after the compressed-bullets draft failed the pin
- [x] **1.3** Re-point each reference in context. In the gate mode's delegate table, lint work goes to `civiltekk-worker-subagent` told to load `linting-workflow-skill`; if either isn't installed, handle it directly with the project's own lint command. `opencode-tooling-subagent` may launch the worker instead. Other prose names the skill rather than an agent
    — **Why:** a delegation to a missing agent stops plan execution
    — **Done when:** its part of 1.1 passes
    — **Consumers affected:** plan execution, tooling subagent
    — **Done:** gate.md lint row → worker+skill with explicit inline/direct fallback; `verification-loop-skill` defers-here row → the two lint skills; `linting-inline-skill` stands alone (`mirrors: linting-workflow-skill`, deltas renamed "no worker isolation", intro names the delegating twin); `language-linting-skill` description re-pointed; `opencode-tooling-subagent` example allow → `civiltekk-worker-subagent`; files: five; fixes: none
- [x] **1.4** Retire per `skills/civiltekk-skills-assistant/references/retire.md`: agent file, tier entry, registry, README rows and counts, `AGENTS.md` tier table, `MIGRATION.md` (replacement, install commands for the worker and the skill, an example request, how to remove the old copy)
    — **Why:** the deliverable
    — **Done when:** `build-registry.mjs --check` is clean and 1.1 passes
    — **Consumers affected:** installs that have it
    — **Done:** `git rm agents/linting-subagent.md`; tier entry + `docs` purpose ("text/reporting") updated in `installer/agent-tiers.json`; registry regenerated (agents=33, skills=77, no drift); README counts 34→33 (5 literals), linting row removed from the agent table with the worker row noting lint runs, docs tier rows trimmed, removed-name notice extended with #832; `AGENTS.md` docs tier row trimmed; `MIGRATION.md` #832 section appended; setup.sh highlight line left to #830 per the #822 precedent; files: those five plus the deletion; fixes: none

## Technical Notes
- Breaking: the commit carries `!` and a `BREAKING CHANGE:` paragraph.
- One phase, so its gate is the ticket exit gate (`tier=full`).

## Trace

### Rule ledger — `agents/linting-subagent.md` → `skills/linting-workflow-skill/SKILL.md` (#832)

Moved (existed only in the agent file; now in the workflow skill):

| Rule | Agent file | Where it landed |
|---|---|---|
| Java detection + linters (Checkstyle/SpotBugs/PMD/spring-javaformat) | linting-subagent.md:75-77,152 | workflow Step 1 detection table |
| C# detection + linters (`dotnet format`, Roslyn/StyleCop) | linting-subagent.md:78,153 | workflow Step 1 detection table |
| Several languages in one repo (detect all, lint each, merge, per-language totals, flag shared config) | linting-subagent.md:87-90,146-156 | workflow Step 1, "Several languages in one repo" |
| No global tool installs; missing binary → report under Issues | linting-subagent.md:107 | workflow §Guardrails (and rewrites the old "Linter Not Found: install linter" advice, which contradicted it) |
| Never auto-fix files with uncommitted changes without explicit approval | linting-subagent.md:114 | workflow Step 4 guard |
| Bash for lint tooling only; never touch `.env` | linting-subagent.md:107 | workflow §Guardrails |
| Severity classification ERROR/WARNING/INFO with actions | linting-subagent.md:97-103 | workflow Step 5 severity table |
| Report format (Files Analyzed / Auto-Fixes / Remaining Issues by severity / Summary) | linting-subagent.md:116-144 | workflow §Report format (template kept verbatim) |

Already covered — no move (evidence at base sha c937b534):

| Rule | Already in |
|---|---|
| Auto-fix first, then manual; re-run after fixes | linting-workflow-skill Step 5 resolution workflow; Best Practices ("Apply auto-fix before manual fixes") |
| Don't disable rules as workaround | linting-workflow-skill Best Practices; language-linting-skill House rules (never blanket-suppress) |
| TS/JS/Python/Go/Ruby detection from manifests/configs | linting-workflow-skill Step 1 |
| Per-language commands and auto-fix flags | language-linting-skill §Command matrix; linting-workflow-skill Steps 3-4 |
| Fix incrementally, re-run per batch | linting-workflow-skill Step 5 + Common Issues "Too Many Errors" |
| Gate semantics (scoped lint, zero NEW errors) | verification-loop-skill §The gate contract; language-linting-skill House rules |

Dropped, with reasons:

| Rule | Why dropped |
|---|---|
| Prompt Defense / Epistemic Honesty baselines (agent lines 55-71) | Generic agent-prompt boilerplate repeated across agent files, not lint rules; behavior carries in the agent layer, and the worker has its own contract |
| Delegation to `explore` for detection (agent lines 85-91) | Subagent-only mechanics: civiltekk-worker-subagent denies subagent spawning, and inline sessions have no Task tool; detection is a direct scan (workflow Step 1) |
| CodeGraph hint (agent line 83) | A performance hint tied to the executor's MCP setup, not a lint rule; no other workflow skill carries one |
| Return Contract block (agent lines 168-185) | The envelope is the worker's own return contract; the content contract is the moved report format — keeping both would double-regulate |
| Frontmatter (skill allows, subagent allows, `mode`, `steps`) | Worker allows all skills by wildcard; nothing to carry into a skill |

Delegation re-pointing: `plan-execution-skill` gate.md lint row → `civiltekk-worker-subagent` + `linting-workflow-skill` with an explicit "either missing → inline/direct" fallback; `opencode-tooling-subagent` permission example → the worker; `verification-loop-skill` defers-here row → the two lint skills; both lint skill descriptions re-pointed; `linting-inline-skill` stands alone (metadata `mirrors: linting-workflow-skill`, deltas renamed "no worker isolation").

Residuals (classified, not references): `deploy/setup.sh` CONFIGURED-FEATURES highlight line "linting — Code linting with auto-fix" untouched per the #822 precedent (a capability highlight, not an agent pointer; the parallel #830 ticket owns that file) and the README/`MIGRATION.md` history notices, which keep the old name by rule.

Affected suites before the exit gate: `test_linting_retire` + `test_default_behavior` + `test_autoresearch_protocol` + `test_autoinvoke_hidden` + `test_count_drift` 167 ok / 0 not ok; `test_skill_isolation` + `test_portability` + `test_plan_executor` 35 ok / 0 not ok; `test_install_on_request` 16 ok / 0 not ok. Exit-gate pre-checks: `bash -n deploy/setup.sh` OK; `node --check` n.a (no changed .mjs); `node installer/build-registry.mjs --check` → `registry OK (agents=33, skills=77, no drift)`; `git diff --check` clean.

GATE eef7f558+staged tier=full lint=t typecheck=n.a build=- unit=t e2e=n.a

Round 1 review fixes (rebased onto origin/dev 1288599e first — clean):
- Scope guard reworded: caller-requested files are approved even with
  uncommitted changes; other dirty files are reported, not auto-fixed, unless
  the caller approves — the gate lints before the phase commit, so the old
  absolute guard blocked its main caller. gate.md's lint row now names the
  phase's changed files (`git diff --name-only --diff-filter=AM`) as in scope.
- "Who runs me" removed from linting-workflow-skill: the worker reads this
  file and cannot spawn subagents; routing stays in the description, gate.md
  and MIGRATION.md. The missing-linter-or-skill-is-reported rule kept as a
  Guardrails line.
- Size: 8997 → 6589 bytes (report template compacted to one block, "When to
  use me" dropped, Best Practices/Common Issues folded into the steps; no
  moved rule dropped, Iteration Protocol untouched). Test pins moved to
  rule-level wording.
- Config-file creation made caller-gated ("Create or change linter config
  only when asked"), mirroring the install rule.
- MIGRATION.md install commands merged into one
  `add civiltekk-worker-subagent linting-workflow-skill --dry-run` (#833
  multi-name add); README notice points at the single `add`.
- Test pin fixes during this round: two pins hit markdown line-wraps
  ('manual fixes needed', 'A missing linter…') — reworded to the on-line
  rule text.

Affected suites (fast + guards): 203 ok / 0 not ok. Exit-gate pre-checks:
`build-registry.mjs --check` → `registry OK (agents=33, skills=77, no
drift)`; `bash -n deploy/setup.sh` OK; `git diff --check` clean.

GATE f568d12a+staged tier=full lint=t typecheck=n.a build=- unit=t e2e=n.a

Round 2 review notes: live re-check passed for the 6589-byte skill (kept
byte-identical), but the #824 token saving did not repeat — cost is about
the same as the retired subagent. MIGRATION.md's claim replaced with what
holds (same lint results in live runs; the rules now live in one place); no
cost claim anywhere on the branch. Rebased onto origin/dev 075141da (#834,
clean). Affected suites re-run inside the gate.

GATE 8fa203cd+staged tier=full lint=t typecheck=n.a build=- unit=t e2e=n.a

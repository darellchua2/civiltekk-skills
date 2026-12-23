# PLAN: Replace linting-subagent with civiltekk-worker-subagent

**Branch**: feat/832
**Issue**: https://github.com/darellchua2/civiltekk-skills/issues/832
**Base**: dev

## Acceptance Criteria
- [ ] `agents/linting-subagent.md` is gone, following the `retire` route of `civiltekk-skills-assistant`
- [ ] Rules that exist only in the subagent move to `linting-workflow-skill`: Java and C# detection, several languages in one repo, no global tool installs, no auto-fix over uncommitted changes without approval, and the report format
- [ ] The skill commits only when asked
- [ ] `plan-execution-skill`, `verification-loop-skill`, `linting-inline-skill`, `language-linting-skill` and `opencode-tooling-subagent` no longer name it, and each delegation still works when the worker or the skill isn't installed
- [ ] `MIGRATION.md` names the replacement and how to install it
- [ ] Registry, tiers, counts and the full bats suite are correct

## Dependency & Consumer Map

| Node (file/module) | Depends on (must precede) | Consumers (who depends on this) | Change risk |
|---------------------|---------------------------|---------------------------------|-------------|
| `skills/linting-workflow-skill/SKILL.md` | — | the worker, workflow skills that extend it | medium |
| delegations (gate mode, tooling subagent) | the skill's new rules | plan execution | medium |
| `agents/linting-subagent.md`, tiers, registry, counts | delegations moved first | installer, README, tests | medium |

## Implementation Phases

### Phase 1: Move the rules, then retire
- [ ] **1.1** Tests: the skill carries each moved rule and has no unconditional commit step; no live file names `linting-subagent` (history and the migration note excepted); an install that has it is backed up and pruned by the next setup run without an error (follow the #822 test in `tests/test_install_on_request.bats`)
    — **Why:** a rule lost in the move is a silent change
    — **Done when:** they fail on the unmodified tree
    — **Consumers affected:** CI only
- [ ] **1.2** `linting-workflow-skill`: add the subagent's own rules in short form and make committing conditional on being asked. Point to `language-linting-skill` for per-language rules instead of copying them. Keep the file's size close to today's by removing text the moved rules replace
    — **Why:** the worker knows only what the skill tells it
    — **Done when:** its part of 1.1 passes
    — **Consumers affected:** every user of the skill
- [ ] **1.3** Re-point each reference in context. In the gate mode's delegate table, lint work goes to `civiltekk-worker-subagent` told to load `linting-workflow-skill`; if either isn't installed, handle it directly with the project's own lint command. `opencode-tooling-subagent` may launch the worker instead. Other prose names the skill rather than an agent
    — **Why:** a delegation to a missing agent stops plan execution
    — **Done when:** its part of 1.1 passes
    — **Consumers affected:** plan execution, tooling subagent
- [ ] **1.4** Retire per `skills/civiltekk-skills-assistant/references/retire.md`: agent file, tier entry, registry, README rows and counts, `AGENTS.md` tier table, `MIGRATION.md` (replacement, install commands for the worker and the skill, an example request, how to remove the old copy)
    — **Why:** the deliverable
    — **Done when:** `build-registry.mjs --check` is clean and 1.1 passes
    — **Consumers affected:** installs that have it

## Technical Notes
- Breaking: the commit carries `!` and a `BREAKING CHANGE:` paragraph.
- One phase, so its gate is the ticket exit gate (`tier=full`).

## Trace

# PLAN: remove deletes only what the installer recorded

**Branch**: feat/813
**Issue**: https://github.com/darellchua2/civiltekk-skills/issues/813
**Base**: dev

## Acceptance Criteria
- [ ] `remove <name>` deletes only the copies at targets recorded for that name in the user manifest
- [ ] A same-named skill or agent at an unrecorded target survives, and the user is told it was left
- [ ] Removing an item installed to several targets still removes all of its recorded copies
- [ ] `--dry-run` lists exactly the paths a real run would delete

## Dependency & Consumer Map

| Node (file/module) | Depends on (must precede) | Consumers (who depends on this) | Change risk |
|---------------------|---------------------------|---------------------------------|-------------|
| `installer/init.mjs` `cmdRemove` | manifest `entries[name].targets` written by `writeUserScopeInstall` | the `remove` and `rm` verbs; `tests/init.bats`, `tests/*_target.bats` | medium (deletes files) |
| `tests/init.bats` | — | CI | low |

## Implementation Phases

### Phase 1: Scope removal to recorded targets
- [ ] **1.1** Add tests to `tests/init.bats`, next to the existing remove tests: (a) add a skill to the OpenCode target, create a hand-written same-named skill under `~/.claude/skills`, run `remove`, assert the OpenCode copy is gone, the hand-written file is byte-identical, and the output names the copy it left; (b) the same for an agent; (c) `--dry-run` in state (a) lists only the OpenCode path under `paths`; (d) a legacy manifest (name arrays, no `entries`) removes the OpenCode copy only and leaves the `~/.claude` one
    — **Why:** this is data loss; the tests must exist before the fix
    — **Done when:** (a) to (d) fail on the unmodified tree, with the failures recorded in Trace
    — **Consumers affected:** CI only
- [ ] **1.2** In `cmdRemove`, build `paths` from the target keys in `prev.entries[name].targets` instead of every row of `TARGETS`. With no entry for the name (legacy manifest), use the `opencode` target only. Skip an unknown target key with the same warning wording `cmdPrune` uses
    — **Why:** only a recorded target proves the installer wrote that copy
    — **Done when:** tests (a) to (d) pass and every existing remove test in `tests/init.bats` and `tests/*_target.bats` still passes unedited
    — **Consumers affected:** `remove`, `rm`
- [ ] **1.3** Collect same-named copies found at unrecorded targets and report them: a `left in place (not installed by this tool): <path>` line on a real run, and a `leftInPlace` array in the `--dry-run` JSON, present only when non-empty
    — **Why:** otherwise a user who expected them gone gets no explanation
    — **Done when:** tests (a) and (c) assert the message and the array
    — **Consumers affected:** scripts reading the dry-run JSON (additive key)
- [ ] **1.4** Update the comment above the path-building loop so it describes the recorded-target rule
    — **Why:** it currently says removal cleans every target
    — **Done when:** no comment in `cmdRemove` claims that
    — **Consumers affected:** none

## Technical Notes
- Single phase, so its gate is the ticket exit gate (`tier=full`).
- `cmdPrune` and the prune arm of `cmdUpdate` already use recorded targets; leave them alone.
- Copilot has `skillsDir: null`; keep the null checks.

## Dependencies
None. #816 builds on this.

## Risks & Mitigation
- Multi-target installs could be left half removed → the existing tri-target tests cover that and stay unedited.

## Trace

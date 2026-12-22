# PLAN: remove deletes only what the installer recorded

**Branch**: feat/813
**Issue**: https://github.com/darellchua2/civiltekk-skills/issues/813
**Base**: dev

## Acceptance Criteria
- [x] `remove <name>` deletes only the copies at targets recorded for that name in the user manifest
- [x] A same-named skill or agent at an unrecorded target survives, and the user is told it was left
- [x] Removing an item installed to several targets still removes all of its recorded copies
- [x] `--dry-run` lists exactly the paths a real run would delete

## Dependency & Consumer Map

| Node (file/module) | Depends on (must precede) | Consumers (who depends on this) | Change risk |
|---------------------|---------------------------|---------------------------------|-------------|
| `installer/init.mjs` `cmdRemove` | manifest `entries[name].targets` written by `writeUserScopeInstall` | the `remove` and `rm` verbs; `tests/init.bats`, `tests/*_target.bats` | medium (deletes files) |
| `tests/init.bats` | — | CI | low |

## Implementation Phases

### Phase 1: Scope removal to recorded targets
- [x] **1.1** Add tests to `tests/init.bats`, next to the existing remove tests: (a) add a skill to the OpenCode target, create a hand-written same-named skill under `~/.claude/skills`, run `remove`, assert the OpenCode copy is gone, the hand-written file is byte-identical, and the output names the copy it left; (b) the same for an agent; (c) `--dry-run` in state (a) lists only the OpenCode path under `paths`; (d) a legacy manifest (name arrays, no `entries`) removes the OpenCode copy only and leaves the `~/.claude` one
    — **Why:** this is data loss; the tests must exist before the fix
    — **Done when:** (a) to (d) fail on the unmodified tree, with the failures recorded in Trace
    — **Consumers affected:** CI only
    — **Done:** added the four #813 tests after the #750 dry-run test in tests/init.bats; red on the unmodified tree (4/4 failed, see Trace); files: tests/init.bats; fixes: none
- [x] **1.2** In `cmdRemove`, build `paths` from the target keys in `prev.entries[name].targets` instead of every row of `TARGETS`. With no entry for the name (legacy manifest), use the `opencode` target only. Skip an unknown target key with the same warning wording `cmdPrune` uses
    — **Why:** only a recorded target proves the installer wrote that copy
    — **Done when:** tests (a) to (d) pass and every existing remove test in `tests/init.bats` and `tests/*_target.bats` still passes unedited
    — **Consumers affected:** `remove`, `rm`
    — **Done:** paths now come from `entries[name].targets` keys (legacy → opencode only); unknown keys warn with cmdPrune's wording adapted to `removing`; all 118 tests in init.bats + the 7 target files pass unedited; files: installer/init.mjs; fixes: none
- [x] **1.3** Collect same-named copies found at unrecorded targets and report them: a `left in place (not installed by this tool): <path>` line on a real run, and a `leftInPlace` array in the `--dry-run` JSON, present only when non-empty
    — **Why:** otherwise a user who expected them gone gets no explanation
    — **Done when:** tests (a) and (c) assert the message and the array
    — **Consumers affected:** scripts reading the dry-run JSON (additive key)
    — **Done:** unrecorded same-named copies are collected into leftInPlace, reported per-path on real runs and as a non-empty-only JSON key on dry runs; asserted by tests (a)/(b)/(c); files: installer/init.mjs; fixes: none
- [x] **1.4** Update the comment above the path-building loop so it describes the recorded-target rule
    — **Why:** it currently says removal cleans every target
    — **Done when:** no comment in `cmdRemove` claims that
    — **Consumers affected:** none
    — **Done:** replaced the "remove cleans all of them" comment with the recorded-target rule including the legacy-manifest default; files: installer/init.mjs; fixes: none

## Technical Notes
- Single phase, so its gate is the ticket exit gate (`tier=full`).
- `cmdPrune` and the prune arm of `cmdUpdate` already use recorded targets; leave them alone.
- Copilot has `skillsDir: null`; keep the null checks.

## Dependencies
None. #816 builds on this.

## Risks & Mitigation
- Multi-target installs could be left half removed → the existing tri-target tests cover that and stay unedited.

## Trace

- RED (pre-fix, unmodified tree at 5e7a9bb4): `bats --filter '#813' tests/init.bats` → 1..4, 4 not ok — remove deleted the hand-written `~/.claude` skill copy (tests 1 and 4) and agent copy (test 2); dry-run `paths` listed the unrecorded `~/.claude` path with no `leftInPlace` (test 3).
- GATE 5e7a9bb4+staged tier=full lint=n.a typecheck=t build=t unit=t e2e=n.a — `bash -n deploy/setup.sh` ok; `node --check installer/init.mjs` ok; `node installer/build-registry.mjs --check` OK (agents=34, skills=79, no drift); `git diff --check` clean; `/tmp/opencode/shard-suite.sh` planned=899 ok=899 not_ok=0.
- Note: maintain.md's "cleans all installed targets for that entry" and the installer help's "remove a user-scope install" stay true under the recorded-target rule (recorded targets are the entry's installed targets; user-authored same-named copies were never installed targets) — left unedited per ticket scope.

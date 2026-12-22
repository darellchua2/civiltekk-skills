# PLAN: Slim the shipped AGENTS.md to one-line rules

**Branch**: feat/814
**Issue**: https://github.com/darellchua2/civiltekk-skills/issues/814
**Base**: dev

## Acceptance Criteria
- [x] `deploy/.AGENTS.md` contains only the heading and eight one-line rules
- [x] No organisation-specific text
- [x] Tests that read the file pass

## Dependency & Consumer Map

| Node (file/module) | Depends on (must precede) | Consumers (who depends on this) | Change risk |
|---------------------|---------------------------|---------------------------------|-------------|
| `deploy/.AGENTS.md` | — | `deploy/setup.sh` `setup_config` (copies it, stale-checks the installed copy); `tests/test_docling_skill.bats`; `tests/test_pack_permissions.bats` | low |
| `tests/test_user_agents_md.bats` (new) | the slimmed file's shape | CI `bats tests/` | low |
| `AGENTS.md` (repo root, §Project Memory) | the Memory section leaving the shipped file | sessions in this repo | low |
| `MIGRATION.md` | — | people upgrading | low |

## Implementation Phases

### Phase 1: Slim the file and pin its shape
- [x] **1.1** Add `tests/test_user_agents_md.bats`: assert exactly one heading (`# Working Rules`), exactly eight `- ` lines, no other non-blank lines, and no organisation names from the ticket's intent (match case-insensitively, build the names from split strings so the test file does not itself advertise them)
    — **Why:** the file has grown back after earlier trims; a shape pin stops that
    — **Done when:** the test fails on the unmodified `deploy/.AGENTS.md` (record the failure in Trace)
    — **Consumers affected:** CI only
    — **Done:** wrote the 4-test shape pin; on the unmodified file tests 2–4 failed (heading count 5, non-blank 9≠, org names present); files: `tests/test_user_agents_md.bats`; fixes: none
- [x] **1.2** Replace the whole of `deploy/.AGENTS.md` with the exact block given in the ticket's Proposed solution
    — **Why:** the ticket's deliverable
    — **Done when:** the new test passes, and `tests/test_docling_skill.bats` and `tests/test_pack_permissions.bats` pass
    — **Consumers affected:** `setup.sh` offers existing installs the update on their next run
    — **Done:** replaced the file byte-for-byte with the ticket's fenced block (verified with `cmp`); new test 4/4 green plus docling and pack-permissions files 38/38; files: `deploy/.AGENTS.md`; fixes: none
- [x] **1.3** In root `AGENTS.md` §Project Memory, delete the last sentence, which points at the removed `deploy/.AGENTS.md` §Memory; in line 3, drop the claim that `deploy/.AGENTS.md` holds usage docs (they live in `README.md`) and say it holds the user-level working rules
    — **Why:** both would otherwise describe content that no longer exists
    — **Done when:** no tracked file outside PLANS/CHANGELOG/LEARNINGS cites a removed section of `deploy/.AGENTS.md`
    — **Consumers affected:** none
    — **Done:** deleted the §Memory pointer sentence and rewrote line 3 to call the shipped file the working rules; swept all tracked `.md` citations of `deploy/.AGENTS.md` — remaining hits are file-path references or repo-root AGENTS.md sections that still exist; files: `AGENTS.md`; fixes: none
- [x] **1.4** Add a short `MIGRATION.md` entry: the shipped user-level rules are now one line each; the removed detail lives in its owning skills; rules you added to your installed copy yourself should be saved before accepting the overwrite prompt
    — **Why:** people with personal rules in the installed copy can lose them on update
    — **Done when:** the entry is present and follows the file's existing heading style
    — **Consumers affected:** none
    — **Done:** appended `## Shipped user-level `AGENTS.md` slimmed to one-line rules (#814)` in the file's `## <change> (#issue)` style with the save-before-overwrite warning; files: `MIGRATION.md`; fixes: none

## Technical Notes
- Single phase, so its gate is the ticket exit gate (`tier=full`).

## Dependencies
None. #794 (protecting user-owned text) follows separately.

## Risks & Mitigation
- A consumer relies on a removed section → swept: only the root `AGENTS.md` pointer does.

## Trace
- Step 1.1 red on base: `bats tests/test_user_agents_md.bats` on the unmodified `deploy/.AGENTS.md` — 1/4 passed, `exactly one heading` failed (5 `#` lines), `exactly eight rule lines` failed (26 non-blank), `no organisation-specific names` failed.
- Review fix (orchestrator): the org-name ban now also covers downstream `…tekk` catalog brands — added `be`+`tekk` and `canvas`+`tekk` to the split-string list in `tests/test_user_agents_md.bats`. Bite proven: against a temp copy of `deploy/.AGENTS.md` with `canvastekk` injected into a rule line (not committed), only `no organisation-specific names` fails (3 ok / 1 not ok); the real file passes 4/4.
- GATE e069b681+staged tier=full lint=t typecheck=n.a build=- unit=t e2e=n.a (bats suite via shard runner: planned=899 ok=899 not_ok=0 = 895 base + 4 new; bash -n deploy/setup.sh ok; node installer/build-registry.mjs --check ok, agents=34 skills=79 no drift; git diff --check ok; no changed .mjs so node --check had no targets)

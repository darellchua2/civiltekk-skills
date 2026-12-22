# PLAN: Keep a user-owned section of AGENTS.md across deploys

**Branch**: feat/794
**Issue**: https://github.com/darellchua2/civiltekk-skills/issues/794
**Base**: dev

## Acceptance Criteria
- [x] With a local section in the installed file, a non-interactive config deploy updates the shipped part and leaves the local section byte-identical
- [x] An installed file whose shipped part matches is reported "up to date" even with a local section
- [x] A fresh install is unchanged in behaviour: the shipped rules are installed without a prompt
- [x] The mechanism is documented in the README

## Dependency & Consumer Map

| Node (file/module) | Depends on (must precede) | Consumers (who depends on this) | Change risk |
|---------------------|---------------------------|---------------------------------|-------------|
| `deploy/merge-agents-md.mjs` (new) | — | `deploy/setup.sh` `setup_config` | medium (writes a user file) |
| `deploy/setup.sh` `setup_config` | the helper | every config-deploy mode; `tests/test_plan_executor.bats` | medium |
| `tests/test_agents_md_local_section.bats` (new) | the helper's CLI | CI | low |
| `README.md`, `MIGRATION.md` | — | users upgrading | low |

## Design
Option A from the ticket: markers in the installed file. The source `deploy/.AGENTS.md` stays marker-free.

```
<!-- civiltekk:begin -->
<shipped content>
<!-- civiltekk:end -->
<anything else belongs to the user>
```

Helper CLI: `node deploy/merge-agents-md.mjs --shipped <file> --installed <file> [--write]`. Without `--write` it writes nothing. It prints one JSON object: `{ "state": ..., "kept": [headings], "replaced": [headings] }`.

| state | installed file | with `--write` |
|---|---|---|
| `missing` | absent | write markers + shipped |
| `current` | one marker pair, inner text equals shipped | nothing |
| `stale` | one marker pair, inner text differs | replace the inner text only; every byte outside the markers is preserved |
| `unmarked` | no markers | migrate, see below |
| `invalid` | lone, duplicate or reversed markers | refuse: exit 3, write nothing |

Migrating an unmarked file: split it at `## ` headings (ignoring headings inside code fences). Sections whose heading is in a fixed list of previously shipped headings are replaced. Every other section, and any text before the first heading that is not the shipped file's own content, is kept verbatim and in order after the end marker. If the unmarked file equals the shipped content, just wrap it. Unknown means the user's: when unsure, keep.

## Implementation Phases

### Phase 1: The merge helper
- [x] **1.1** Add helper-level tests in `tests/test_agents_md_local_section.bats` for each state in the table, plus: no trailing newline in the local section; CRLF in the local section; a `## ` line inside a code fence; local text above the begin marker; a second `--write` run is a no-op (byte-identical); without `--write` nothing changes
    — **Why:** the helper rewrites a file users own; its contract comes first
    — **Done when:** the tests fail on the unmodified tree because the helper is missing
    — **Consumers affected:** CI only
    — **Done:** 17 helper tests written covering every state plus the byte-preservation cases; all 17 failed on the unmodified tree (helper missing: 17x `not ok`, e.g. `[ "$status" -eq 0 ]' failed`); files: tests/test_agents_md_local_section.bats; fixes: none
- [x] **1.2** Add `deploy/merge-agents-md.mjs`, dependency-free, writing through a temp file in the same directory followed by a rename, and preserving the existing file mode. Derive the previously-shipped heading list from `git log -p -- deploy/.AGENTS.md` (added lines starting `## `) and embed it as a constant with a comment saying where it came from
    — **Why:** a pure text transform is safer and easier to test in node than in bash, and the installed tree has no git history to consult
    — **Done when:** 1.1 passes; the list contains every `## ` heading that history shows
    — **Consumers affected:** none until Phase 2
    — **Done:** helper added with temp-file+rename writes, mode preservation, EOL-insensitive shipped-prefix detection and the 29-heading history list; 1.1 green 17/17; package.json has no `files` field so the helper ships in the tarball by default (like the other deploy/*.mjs); files: deploy/merge-agents-md.mjs; fixes: none

### Phase 2: Wire it into setup
- [x] **2.1** Add setup-level tests that source `setup.sh` with a throwaway `HOME` and run `setup_config` with `AUTO_ACCEPT=true`: the three acceptance criteria; an unmarked file with one custom `## ` section keeps that section and backs the old file up; `DRY_RUN=true` changes nothing; an `invalid` file is left alone with a warning and the deploy continues
    — **Why:** the ticket's criteria are about the deploy, not the helper
    — **Done when:** the local-section tests fail on the unmodified `setup.sh`
    — **Consumers affected:** CI only
    — **Done:** 8 setup-level tests appended (3 acceptance criteria + unmarked-backup + dry-run + invalid + two no-node fallback pins); the six local-section pins failed on the unmodified `setup.sh` (see red-baseline LOG below); files: tests/test_agents_md_local_section.bats; fixes: run_config_setup now routes through bats `run` (status/output capture) and the two output assertions snapshot `$output` before `assert_same_bytes` clobbers it with `run cmp`
- [x] **2.2** Replace the AGENTS.md block in `setup_config` with a call to the helper, in a small function `deploy_user_agents_md`. `missing`: write, no prompt. `current`: the existing "already up to date" message. `stale`: existing prompt, default yes, reworded to say only the shipped section changes. `unmarked`: list the kept and replaced headings, then prompt, default yes. Back up with `create_backup` before any overwrite. If node is unavailable: copy when the file is missing, otherwise warn and leave it alone
    — **Why:** this is the behaviour change the ticket asks for
    — **Done when:** 2.1 passes and `tests/test_plan_executor.bats` still passes
    — **Consumers affected:** all config-deploy modes
    — **Done:** `deploy_user_agents_md` + `agents_merge_state` + `parse_agents_merge_json` added, AGENTS.md block in `setup_config` replaced with one call; write path rides `run_cmd` (dry-run safe) with `create_backup` before every overwrite; 2.1 green 25/25, test_plan_executor still green; files: deploy/setup.sh; fixes: merge-helper JSON captured with `|| true` (exit-3 invalid output is data, not failure) and parsed via herestring, not a pipeline stage (subshell assignments would be lost)
- [x] **2.3** Document it: a short README passage beside the existing "What setup does" text, and a `MIGRATION.md` entry. Correct the "save your own rules first" advice in the #814 MIGRATION entry, which this change makes obsolete
    — **Why:** users need to know where their own rules go
    — **Done when:** README names the markers and says text outside them is never touched
    — **Consumers affected:** none
    — **Done:** README passage beside "What setup does" names both markers and the never-touched guarantee; MIGRATION.md entry appended and the #814 advice marked obsolete with a #794 correction; files: README.md, MIGRATION.md; fixes: none

## Technical Notes
- `restore_from_dir` and the backup functions copy the whole file, so rollback needs no change.
- Check that `package.json` `files` ships the new helper in the npx tarball.
- Phase 1 gate light, Phase 2 is the ticket exit gate (`tier=full`).

## Dependencies
#814 merged first (same files).

## Risks & Mitigation
- A user edited a shipped section in place: that edit is replaced on migration. The prompt lists replaced headings and the old file is backed up.

## Trace

GATE 542c690a+staged tier=light lint=t typecheck=n.a build=- unit=t e2e=n.a
LOG 2.1 red baseline: setup-level tests appended (8 new); on the unmodified setup.sh the six local-section pins fail (18,19,20,21,23,25 — whole-file overwrite loses user text) and the two guard pins pass by design (22 dry-run, 24 no-node fresh copy)
LOG 2.2 fix-on-fail #1: merge-helper JSON lost in `agents_merge_state` — parser ran as a pipeline stage (subshell, assignments discarded) and nounset then killed the run; now parsed from a captured string via herestring. Invalid-state detection: helper exit 3 was treated as a crash and `|| merge_json=""` wiped the captured JSON; now `|| true` guards only the ERR trap and the JSON is judged by content.
LOG 2.2 fix-on-fail #2: tests 23/25 failed on output assertions — `assert_same_bytes` runs `run cmp`, which clobbers `$output`; tests now snapshot the setup output before the byte check.
GATE 8c8d0560+staged tier=full lint=t typecheck=n.a build=- unit=t e2e=n.a — bash -n setup.sh ok; node --check merge-agents-md.mjs ok; build-registry --check ok (agents=34, skills=79, no drift); git diff --check clean; shard-suite planned=924 ok=924 not_ok=0, 10/10 shards exit=0
LOG review r1 red baseline (on f0b92b27): 14 new tests appended, all red — item 1: #26 (`kept` assertion — H1 user section swallowed), #27 (`replaced` assertion — OpenCode Configuration H1 not recognised); item 2: #28/#29 (status 0/1, not 2 — dangling symlink and EISDIR read both treated as missing), #35 (dangling link replaced at setup level); item 3: #30 (test -L fails — symlink replaced by regular file); item 4: #31/#32 (`replaced` assertions — fenced `## Memory` counted as heading); item 5: #33 (status 0 — invalid UTF-8 re-encoded); item 6: #36 (byte assert — no backup, still wrote), #37/#38 (success logged despite stubbed write failure); item 7: #34/#39 (keptOther/message missing)
LOG review r1 fixes green — item 1: H1 boundaries after the first `## ` boundary, replaced only when `# OpenCode Configuration` (the historical H1 list); head handling untouched. item 2: lstat gates `missing` (ENOENT only); dangling symlink, EISDIR and any read error exit 2 without writing. item 3: writeInstalled resolves realpath, so symlinked AGENTS.md writes through the link. item 4: CommonMark fence tracking (char + length, closes only on same char at least as long with trailing whitespace only). item 5: decode/encode round-trip check refuses non-UTF-8 with exit 2. item 6: setup verifies the backup file exists (non-dry-run) before writing, wraps every helper --write in if/else so failures warn and the deploy continues. item 7: `keptOther` in the helper JSON, parsed and surfaced as "Keeps your other text". item 8: #814 MIGRATION "Affected" paragraph rewritten, correction parenthetical dropped. Test-side: #26's `kept` assertion corrected (Memory is replaced, not kept); #35 snapshot pattern. All 39 file tests green.
GATE f0b92b27+staged tier=full lint=t typecheck=n.a build=- unit=t e2e=n.a — bash -n setup.sh ok; node --check merge-agents-md.mjs ok; build-registry --check ok (agents=34, skills=79, no drift); git diff --check clean; shard-suite planned=938 ok=938 not_ok=0, 10/10 shards exit=0

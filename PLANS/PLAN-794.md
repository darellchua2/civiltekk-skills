# PLAN: Keep a user-owned section of AGENTS.md across deploys

**Branch**: feat/794
**Issue**: https://github.com/darellchua2/civiltekk-skills/issues/794
**Base**: dev

## Acceptance Criteria
- [ ] With a local section in the installed file, a non-interactive config deploy updates the shipped part and leaves the local section byte-identical
- [ ] An installed file whose shipped part matches is reported "up to date" even with a local section
- [ ] A fresh install is unchanged in behaviour: the shipped rules are installed without a prompt
- [ ] The mechanism is documented in the README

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
- [ ] **2.1** Add setup-level tests that source `setup.sh` with a throwaway `HOME` and run `setup_config` with `AUTO_ACCEPT=true`: the three acceptance criteria; an unmarked file with one custom `## ` section keeps that section and backs the old file up; `DRY_RUN=true` changes nothing; an `invalid` file is left alone with a warning and the deploy continues
    — **Why:** the ticket's criteria are about the deploy, not the helper
    — **Done when:** the local-section tests fail on the unmodified `setup.sh`
    — **Consumers affected:** CI only
- [ ] **2.2** Replace the AGENTS.md block in `setup_config` with a call to the helper, in a small function `deploy_user_agents_md`. `missing`: write, no prompt. `current`: the existing "already up to date" message. `stale`: existing prompt, default yes, reworded to say only the shipped section changes. `unmarked`: list the kept and replaced headings, then prompt, default yes. Back up with `create_backup` before any overwrite. If node is unavailable: copy when the file is missing, otherwise warn and leave it alone
    — **Why:** this is the behaviour change the ticket asks for
    — **Done when:** 2.1 passes and `tests/test_plan_executor.bats` still passes
    — **Consumers affected:** all config-deploy modes
- [ ] **2.3** Document it: a short README passage beside the existing "What setup does" text, and a `MIGRATION.md` entry. Correct the "save your own rules first" advice in the #814 MIGRATION entry, which this change makes obsolete
    — **Why:** users need to know where their own rules go
    — **Done when:** README names the markers and says text outside them is never touched
    — **Consumers affected:** none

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

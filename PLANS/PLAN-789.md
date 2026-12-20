# PLAN: Ship the Subagents Ask rule in deploy/.AGENTS.md

**Branch**: feat/789
**Issue**: https://github.com/darellchua2/civiltekk-skills/issues/789
**Base**: dev

## Acceptance Criteria
- [x] `deploy/.AGENTS.md` gains exactly one new section, `## Subagents Ask, They Do Not Guess`, after the existing "Skill & Agent Installation" section; rule text verbatim from the owner config (`/home/silentx/.config/opencode/AGENTS.md`) minus the trailing `(owner directive 2026-12-11)` parenthetical; nothing else in the file changes; the org-specific "Infrastructure Changes" section is NOT added.
- [x] The bats tests that read `deploy/.AGENTS.md` pass, and `git diff --check` is clean.

## Dependency & Consumer Map

| Node (file/module) | Depends on (must precede) | Consumers (who depends on this) | Change risk |
|---------------------|---------------------------|---------------------------------|-------------|
| `deploy/.AGENTS.md` | — | `deploy/setup.sh:2890-2899` (copies it to `~/.config/opencode/AGENTS.md`, stale-checks the deployed copy); `tests/test_docling_skill.bats:120` `deploy_agents_md_has_no_routing_duplicate` (asserts "Office Document Extraction Routing" stays absent); `tests/test_pack_permissions.bats:246` (dead-keys scan over `*.md` incl. this file) | low |

## Implementation Phases

### Phase 1: Add the section
- [x] **1.1** Append the `## Subagents Ask, They Do Not Guess` section to `deploy/.AGENTS.md` after the "Skill & Agent Installation" section, rule text verbatim from the owner config minus the `(owner directive 2026-12-11)` parenthetical
    — **Why:** the ticket's deliverable; a single-file append keeps the diff reviewable, and omitting the owner/date tag plus the org-specific "Infrastructure Changes" rule keeps the shipped file generic (that rule already lives in canvastekk-devops/AGENTS.md)
    — **Done when:** staged-tree evidence — `git grep --cached -c "Subagents Ask, They Do Not Guess" -- deploy/.AGENTS.md` prints 1, `git grep --cached -c "owner directive" -- deploy/.AGENTS.md` prints nothing, and `git diff --stat origin/dev...HEAD` names only `deploy/.AGENTS.md`
    — **Consumers affected:** `deploy/setup.sh` stale-check — existing installs see an update prompt on next setup (intended propagation); both reading tests keep passing (no "Office Document Extraction Routing", no `tools`-block patterns in the added text)
    — **Done:** section appended verbatim minus the `(owner directive 2026-12-11)` tag (byte-diff vs source clean); files: deploy/.AGENTS.md; fixes: none

### Phase 2: Gate (tier=light)
- [x] **2.1** Run the light gate: `bats tests/test_pack_permissions.bats`, `bats tests/test_docling_skill.bats`, `git diff --check`; commitlint leg N/A (no commitlint config in this repo)
    — **Why:** the ticket's second AC names the bats tests; these two files are the only tests that read the changed file (pipeline brief: never the whole suite for a docs diff), and `git diff --check` catches whitespace damage
    — **Done when:** both bats files exit 0, `git diff --check` output is empty, and the gate memo is recorded as `tier=light`
    — **Consumers affected:** none (read-only checks)
    — **Done:** bats test_pack_permissions.bats 15/15 ok, bats test_docling_skill.bats 19/19 ok, git diff --check clean, commitlint leg N/A (no commitlint config in the repo); files: none (read-only); fixes: none

## Trace
- Exit gate ran tier=light per the orchestrator brief (docs-only diff; the full bats suite is out of scope for this ticket and carries a machine-dependent red outside CI — docs/runbooks.md, 2026-12-19). No new source code → 4b test-generation exempt; no Playwright → e2e skipped by rule.

## Technical Notes
- Source section (read-only): `/home/silentx/.config/opencode/AGENTS.md`, heading `## Subagents Ask, They Do Not Guess`, one body paragraph. The edit drops only the parenthetical `(owner directive 2026-12-11)` at the paragraph's end.
- `deploy/.AGENTS.md` currently ends after the "Skill & Agent Installation" paragraph; the new section follows it with the file's `## ` heading style and a blank line between sections.
- No doc-count impact: the file carries no skill/agent counts, and no test counts its sections.

## Dependencies
None (no blocked-by tickets).

## Risks & Mitigation
- Existing deployed copies go stale → `deploy/setup.sh` already detects and offers an update (`deploy/setup.sh:2890-2899`); no code change needed.
- Guard tests could trip on the added text → verified the added text contains neither the banned routing-table heading (`tests/test_docling_skill.bats:120`) nor the dead `tools`-key patterns (`tests/test_pack_permissions.bats:246`).
- GATE 75ca02f9 tier=light lint=n.a typecheck=n.a build=- unit=t e2e=-

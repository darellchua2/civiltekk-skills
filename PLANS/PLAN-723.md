# PLAN: Consolidate horseshoe-paper-writing into research-paper-generation

**Branch**: feat/723
**Issue**: https://github.com/darellchua2/civiltekk-skills/issues/723
**Base**: dev

## Acceptance Criteria

- [x] AC1 — old ID `horseshoe-paper-writing-skill` appears nowhere outside LEARNINGS/PLANS history.
- [x] AC2 — horseshoe body + all 15 side files preserved verbatim in the survivor tree (`references/horseshoe-structure.md`, `templates/horseshoe/` ×11, `assets/` ×2, `scripts/` ×1); internal `section-templates/` paths updated; survivor description ≤ 50 words with absorbed triggers.
- [x] AC3 — docx-creation-subagent allowlist and opencode.json point at the survivor; preset packs list the survivor once without horseshoe.
- [x] AC4 — roster 81→80 in one atomic commit: registry regenerated, README counts + Academic & Research Writing row (2)→(1).
- [x] AC5 — full `bats tests/` green.

## Dependency & Consumer Map

| Node (file/module) | Depends on (must precede) | Consumers (who depends on this) | Change risk |
|---------------------|---------------------------|---------------------------------|-------------|
| `skills/horseshoe-paper-writing-skill/` | — | docx-creation-subagent:39 (allow), opencode.json:140, pack-research:16, pack-docs:20, README row, registry | med |
| `skills/research-paper-generation-skill/**` (survivor) | 1.1 route before 1.2 rewire | documentation-subagent (allow), 3 name-level citers, presets, registry | med |

## Implementation Phases

### Phase 1: Move + transform + rewire (one atomic roster commit)

- [x] **1.1** Move: horseshoe SKILL.md body → survivor `references/horseshoe-structure.md` (verbatim + WHEN+WHAT header; `section-templates/` paths → `templates/horseshoe/`); section templates → `templates/horseshoe/`; assets → `assets/`; script → `scripts/`; delete old dir; survivor SKILL.md gains the route table + absorbed description (≤50 words, script-checked).
    — **Why:** AC2 — the routes and verbatim moves are the substance.
    — **Done when:** old dir gone; all 15 side files in the survivor tree; description ≤ 50 words.
    — **Consumers affected:** 1.2
    — **Done:** route file + 11 templates + 2 assets + 1 script moved; internal paths updated (2 sites); old frontmatter stripped from the route (resume bug: raw-file move carried it); survivor description 36 words; route table added
- [x] **1.2** Rewire: docx-creation allow horseshoe → survivor; opencode.json horseshoe allow block removed (survivor already allowed); both preset packs drop the horseshoe entry; README counts 81→80 + row (2)→(1); registry regen (skills 80). ONE atomic commit.
    — **Why:** AC4 — roster-change rule.
    — **Done when:** AC1 grep clean; commit pushed.
    — **Consumers affected:** installer users (breaking; orphan on npx update)
    — **Done:** agent allow → survivor; opencode.json block removed; both preset packs cleaned; README 80 ×6 + row (1); registry skills=80; ONE atomic commit; fixes: none

### Phase 2: Verification

- [x] **2.1** Full `bats tests/` (exit gate tier=full); AC re-greps; route-table path check.
    — **Why:** AC5 + exit gate.
    — **Done when:** bats 0 failures; memo appended.
    — **Consumers affected:** PR citation
    — **Done:** full bats 750/750 exit 0 (persisted log); AC re-greps clean; route-table paths verified; fixes: none
    — **Done:** full bats 750/750 exit 0 (persisted log); AC re-greps clean; route-table paths verified; fixes: none

## Technical Notes

- Both skills are lean-hidden — no skill-profiles or lean-literal change.
- The horseshoe body's `section-templates/pairing-table.md` reference (+ any others) must be path-updated in the moved file.
- No tests pin either ID; no dependency-map edges.

## Risks & Mitigation

| Risk | Mitigation |
|------|------------|
| Missed internal path references | grep `section-templates` in the moved file post-rename |
| Missed surface | AC1 grep at exit |

## Trace

Appended per gate, oldest last.
GATE undefined tier=full lint=- typecheck=n.a. build=n.a. unit=t e2e=n.a. (exit gate; bats 750/750; delta to final SHA is PLAN prose only)

GATE bb991885 tier=full lint=- typecheck=n.a. build=n.a. unit=t e2e=n.a. (exit gate; bats 750/750; delta to final SHA is PLAN prose only)


GATE 1.1 tier=light lint=- typecheck=n.a. build=n.a. unit=t e2e=n.a. (AC1 grep 0; registry --check skills=80; description 36 words; AC2 file census 1+11+2+1)

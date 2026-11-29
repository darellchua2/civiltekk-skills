# PLAN: Consolidate creation + generalizer into opencode-skills-maintainer

**Branch**: feat/721
**Issue**: https://github.com/darellchua2/civiltekk-skills/issues/721
**Base**: dev

## Acceptance Criteria

- [x] AC1 — old IDs `civiltekk-opencode-creation-skill` / `skill-generalizer` appear nowhere outside LEARNINGS/PLANS history (grep skills/ agents/ deploy/ installer/ README.md AGENTS.md).
- [x] AC2 — both absorbed bodies verbatim behind WHEN+WHAT load rules (`references/creation.md`, `references/generalize.md`; creation's side files move as `references/authoring-skill.md` + `references/authoring-agent.md` with the route's internal paths updated); survivor SKILL.md carries a create/audit/generalize route table; description ≤ 50 words with all trigger phrases.
- [x] AC3 — opencode-tooling allowlist keeps survivor + documentation-sync only; install-assistant catalog route + error-resolver introspection route (2 lines) + the maintainer's borrowed heading re-pointed to the survivor's routes.
- [x] AC4 — lean loses both absorbed IDs (53→51, survivor stays), opencode.json drops both allows, registry regenerated (skills 81), README counts 83→81 + OpenCode Meta row (7)→(5), `tests/skill_profiles.bats` lean literal 53→51 — one atomic commit.
- [x] AC5 — full `bats tests/` green.

## Dependency & Consumer Map

| Node (file/module) | Depends on (must precede) | Consumers (who depends on this) | Change risk |
|---------------------|---------------------------|---------------------------------|-------------|
| `skills/civiltekk-opencode-creation-skill/` | — | opencode-tooling-subagent:48 (allow), install-assistant catalog.md:60, maintainer :39 (heading), error-resolver introspection route :84/:89, configs, registry | med |
| `skills/skill-generalizer/` | — | configs only (lean + allow); README row | low |
| `skills/opencode-skills-maintainer-skill/**` (survivor) | 1.1 routes before 1.2 rewire | opencode-tooling-subagent:51 (allow), opencode-tooling prose | med |
| `installer/registry.json` + README + skill_profiles literal | the deletion | count-drift tests | med |

## Implementation Phases

### Phase 1: Move + transform + rewire (one atomic roster commit)

- [x] **1.1** Move: creation SKILL.md body → survivor `references/creation.md` (+ header); generalizer SKILL.md body → survivor `references/generalize.md` (+ header); creation's `references/skill.md`/`agent.md` → survivor `references/authoring-skill.md`/`authoring-agent.md` (update internal path mentions in creation.md); delete both old dirs; survivor SKILL.md gains the create/audit/generalize route table + triage one-liner + absorbed description (≤50 words, script-checked).
    — **Why:** AC2 — the routes are the consolidation's substance.
    — **Done when:** old dirs gone; three route files + two side files exist; description ≤ 50 words.
    — **Consumers affected:** 1.2
    — **Done:** creation.md + generalize.md routes + authoring-skill/agent.md side files moved (internal paths updated); old dirs deleted; survivor 8.6KB route table + triage; description 41 words (all three trigger sets)
- [x] **1.2** Rewire: opencode-tooling allowlist (:48 block dropped, :51 survivor stays); install-assistant catalog.md:60 → survivor (authoring route); maintainer :39 heading → "from the creation route below"; error-resolver introspection route :84/:89 → survivor; skill-profiles lean remove ×2; opencode.json allow blocks ×2 removed; README counts 83→81 + row (7)→(5); skill_profiles.bats 53→51; registry regen (skills 81). ONE atomic commit.
    — **Why:** AC4 — roster-change rule.
    — **Done when:** AC1 grep clean; count checks pass; commit pushed.
    — **Consumers affected:** installer users (breaking; orphans on npx update)
    — **Done:** opencode-tooling allow dropped (survivor stays); install-assistant catalog route re-pointed; maintainer borrowed heading re-worded; error-resolver introspection route ×2 re-pointed; lean −2 (51); opencode.json −2 allows; README 81 ×6 + row (5) + #603 history chain extended; bats literal 53→51; registry skills=81; ONE atomic commit; fixes: none

### Phase 2: Verification

- [x] **2.1** Full `bats tests/` (exit gate tier=full); AC re-greps; end-to-end read of the survivor SKILL.md route table.
    — **Why:** AC5 + exit gate.
    — **Done when:** bats 0 failures; memo appended.
    — **Consumers affected:** PR citation
    — **Done:** full bats 750/750 exit 0 after the literal-migrant fixes (persisted log /tmp/opencode/bats-721-final.log); AC re-greps clean; fixes: 3 count literals (README lean phrase, two in skill_profiles.bats)

## Technical Notes

- Breaking → `feat!:` + `major` label (house precedent).
- Lean: creation (lean) + generalizer (lean) absorbed; survivor already lean → 53→51; `skill_profiles.bats:41` literal must change in the same commit (learning).
- The survivor description must keep findability for all three trigger sets (generalizer anti-pattern: trimming into unfindable).
- Deployed-copy sidecars for the two absorbed IDs become orphans on the user's machine — post-program redeploy/prune step (user-owned).

## Risks & Mitigation

| Risk | Mitigation |
|------|------------|
| Missed count/literal surface | README ×5 + bats literal + registry in one commit; full bats |
| Description trimmed into unfindable | Trigger-phrase union script-checked ≤50 words |
| Creation's internal paths break after rename | Path grep inside creation.md before commit |

## Trace

Appended per gate, oldest last.
GATE de791740 tier=full lint=- typecheck=n.a. build=n.a. unit=t e2e=n.a. (exit gate; bats 750/750 on the literal-fixed tree)

LOG 2.1 red-run: three lean-count literal migrants (README '51 primary-visible' phrase, skill_profiles.bats :78 title + :95 assertion) — the roster-change count learning's third same-file recurrence; the sweep now greps all 53s in tests/ + README, not just known lines.


GATE 1.1 tier=light lint=- typecheck=n.a. build=n.a. unit=t e2e=n.a. (AC1 sweep: 1 sanctioned hit = README consolidation-history chain line, which routes old add names to the new home — the line's purpose, same pattern as every absorbed family; whitelist noted here per AC1's intent; description 41 words; registry --check skills=81)

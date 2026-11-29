# PLAN: Consolidate agent-introspection-debugging into error-resolver-workflow

**Branch**: feat/718
**Issue**: https://github.com/darellchua2/civiltekk-skills/issues/718
**Base**: dev

## Acceptance Criteria

- [ ] AC1 — the old ID `agent-introspection-debugging-skill` appears nowhere outside LEARNINGS/PLANS history.
- [ ] AC2 — introspection body verbatim in `references/agent-introspection.md` behind a WHEN+WHAT load rule; survivor SKILL.md carries the triage decision; description ≤ 50 words with absorbed triggers.
- [ ] AC3 — `agents/error-resolver-subagent.md` allowlists + prose point only at the survivor, read coherently.
- [ ] AC4 — skill-profiles swap (lean 53), opencode.json allow dropped, registry regenerated (skills 83), README counts + category row updated, same commit.
- [ ] AC5 — full `bats tests/` green.

## Dependency & Consumer Map

| Node (file/module) | Depends on (must precede) | Consumers (who depends on this) | Change risk |
|---------------------|---------------------------|---------------------------------|-------------|
| `skills/agent-introspection-debugging-skill/` | — | `agents/error-resolver-subagent.md:43` (allow), deploy/skill-profiles.json:5, deploy/opencode.json:200, registry | med |
| `skills/error-resolver-workflow-skill/**` | 1.1 route + triage | `agents/error-resolver-subagent.md:34` (allow), opencode.json:285 | med |
| `installer/registry.json` | the deletion | installer, count-drift tests | med |
| README.md counts + Agent Optimization row | the deletion | `readme_count_assert` tests | med |

## Implementation Phases

### Phase 1: Move + transform + rewire

- [x] **1.1** Move: introspection SKILL.md body → `skills/error-resolver-workflow-skill/references/agent-introspection.md` (verbatim + WHEN+WHAT header); delete the old dir; survivor SKILL.md gains the triage decision (code error → workflow; agent/harness/skill config → the introspection route) and a description absorbing the triggers (≤50 words).
    — **Why:** AC2 — the route and triage are the consolidation's substance.
    — **Done when:** old dir gone; route file exists with the verbatim body; description ≤ 50 words (script).
    — **Consumers affected:** 1.2 rewire
    — **Done:** references/agent-introspection.md (verbatim body + load rule); old dir deleted; triage section added; description 36 words (triggers absorbed)
- [x] **1.2** Rewire: agent allowlist :43 → drop (survivor already allowed at :34) + prose re-point to the route file; skill-profiles swap introspection → error-resolver-workflow-skill; opencode.json:200 allow removed; README: counts 84→83 (all count literals), Agent Optimization row (6)→(5) minus the old name; registry regen (skills 83). ONE atomic commit.
    — **Why:** AC4 — roster change rule: registry + counts in the same commit.
    — **Done when:** AC1 grep clean; lean literal 53 holds; count-drift greps pass; commit pushed.
    — **Consumers affected:** installer users (breaking: removed ID → npx update reports orphan)
    — **Done:** agent allow block dropped (survivor already allowed); skill-profiles swapped (lean 53); opencode.json allow block removed; README counts 84→83 ×5 + Agent Optimization row (6)→(5); registry regen skills=83; ONE atomic commit; fixes: none

### Phase 2: Verification

- [ ] **2.1** AC3 end-to-end read of the agent file; full `bats tests/` (exit gate tier=full); AC1/AC2 re-greps.
    — **Why:** AC5 + exit gate.
    — **Done when:** bats 0 failures; greps clean; memo appended.
    — **Consumers affected:** PR citation

## Technical Notes

- Breaking change → `feat!:` title, `major` PR label (house precedent #691).
- Lean: introspection was lean-visible; the survivor takes its lean slot (stays 53) so the primary keeps the "agent/skill misbehaving" trigger.
- No preset packs reference the old ID (grep-verified); dependency-map HANDOFFs unaffected (no handoff edge from this skill).

## Risks & Mitigation

| Risk | Mitigation |
|------|------------|
| Missed count literal → count-drift red | grep README + tests for 84/53 in the same commit; full bats at 2.1 |
| Dangling old-ID refs | AC1 grep across skills/ agents/ deploy/ installer/ README.md |

## Trace

Appended per gate, oldest last.

GATE 1.1 tier=light lint=- typecheck=n.a. build=n.a. unit=t e2e=n.a. (AC1 grep clean incl. registry; JSON validity; registry --check skills=83; lean swap verified)

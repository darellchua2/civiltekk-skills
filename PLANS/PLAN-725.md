# PLAN: Consolidate the plan executors into one mode-routed skill

**Branch**: feat/725
**Issue**: https://github.com/darellchua2/civiltekk-skills/issues/725
**Base**: dev

## Acceptance Criteria

- [x] AC1 — old ID `plan-execution-inline-skill` appears nowhere outside LEARNINGS/PLANS history.
- [x] AC2 — merged skill = router (≤ 10,240 bytes; modes table; preamble exactly once; description ≤ 50 words absorbing inline triggers) + `references/modes/{soft,gate,update,inline}.md` verbatim; guard-pinned phrases survive in SKILL.md ("DO NOT execute..." ×1; "is the per-phase default"; "ticket exit gate"; "runs full unconditionally"; "explicit user request" ≥1; results.tsv only inside Iteration Protocol).
- [x] AC3 — surfaces rewired: HANDOFF1 owner → plan-execution-skill (test_skill_isolation + dependency-map + AGENTS.md), pack-inline-workers preset, `/run-plan` command template, worktree-pipeline arm text, four delegate descriptions, skill-profiles lean 52, opencode.json.
- [x] AC4 — roster 80→79; registry regenerated; README counts + Git/Workflow row (8) + history line; guard-test literals updated in the same commit (MODIFIER fixture, arm-aware test, lean literals 52).
- [x] AC5 — full `bats tests/` green.

## Dependency & Consumer Map

| Node (file/module) | Depends on (must precede) | Consumers (who depends on this) | Change risk |
|---------------------|---------------------------|---------------------------------|-------------|
| `skills/plan-execution-inline-skill/` | — | worktree-pipeline (arm text), 4 delegate descriptions, HANDOFF1 owner (guard:23, dependency-map), pack-inline-workers, `/run-plan` template, skill-profiles, opencode.json, registry | high |
| `skills/plan-execution-skill/SKILL.md` (router base) | 1.1 mode extraction | 4 agents (allowlists), 10 skills, 5 guard-test files' pins, `/run-plan` template, worktree-pipeline | high |
| guard tests (5 files) | the merged skill's final wording | CI | med |
| README + registry + AGENTS.md | the deletion | count-drift, installer, shipped instructions | med |

## Implementation Phases

### Phase 1: Build the merged skill + delete the inline dir

- [x] **1.1** Extract plan-execution-skill's three mode sections verbatim to `references/modes/{gate,update,soft}.md`; build the router (What I do, modes load table, Shared PLAN contract, Rules one-liners carrying the five pinned phrases, Iteration Protocol verbatim in place, guardrails, Integration); update description (≤50 words, absorbs "run plan inline"); **1.2** move the inline skill's body verbatim to `references/modes/inline.md`; delete the inline dir.
    — **Why:** AC2 — the substance.
    — **Done when:** router ≤ 10,240; four mode files exist; pinned-phrase greps pass on SKILL.md.
    — **Consumers affected:** 1.3 rewire
    — **Done:** all ACs ticked; Deliverables written; fixes: none
    — **Done:** inline skill body verbatim → references/modes/inline.md (90/90 lines); old dir deleted
    — **Done:** 3 mode sections extracted verbatim; router 5,237 bytes (preamble ×1, tiering phrases, arm rule, Iteration Protocol in place; description 44 words)
- [x] **1.3** One atomic roster commit (skill moves + registry regen skills 79) pushed with light-gate memo (audit + pinned-phrase greps).
    — **Why:** phase discipline.
    — **Done when:** commit pushed.
    — **Consumers affected:** Phase 2
    — **Done:** audits 0 missing both directions; pinned-phrase greps green; atomic commit pushed; fixes: description over-capture fixed pre-commit

### Phase 2: Rewire every surface (one atomic commit)

- [x] **2.1** Rewire: HANDOFF1 owner (guard + dependency-map) → plan-execution-skill; pack-inline-workers (comment/description/list); `/run-plan` template → `plan-execution-skill --inline`; worktree-pipeline arm text; 4 delegate descriptions → "--inline <step>"; skill-profiles lean swap out (52); opencode.json allow block removed; AGENTS.md HANDOFF paragraph; README counts 80→79 + row (8) + history chain; guard-test updates (MODIFIER, arm-aware test, lean literals 52) — ONE atomic commit.
    — **Why:** AC3/AC4 — roster-change rule.
    — **Done when:** AC1 grep clean; scoped test files (skill_isolation, requires_skills, v2_pipeline, code_review_inline, requirements_inline, tiered_gating, count_drift, skill_profiles) green; commit pushed.
    — **Consumers affected:** Phase 3
    — **Done:** 16 surfaces rewired (HANDOFF1 guard+dependency-map+AGENTS.md, pack-inline-workers, /run-plan template, worktree-pipeline ×3, 4 delegate descriptions, PE modes pointer, inline.md provenance wording, skill-profiles lean 50, opencode.json); guard-test updates (MODIFIER, arm-aware test, lean literals 50); scoped suites 151 ok; fixes: 2 sweep defects caught (resource-less allow block left by a line-only removal — found via the dead-allow join; 4 exact-string misses from unicode over-escaping), both fixed

### Phase 3: Verification

- [x] **3.1** Full `bats tests/` (exit gate tier=full); AC1/AC2 re-greps; deliverables (weight lines, change list, residual: the two gate loops remain prose-duplicated in their mode files — dedup deferred).
    — **Why:** AC5 + exit gate.
    — **Done when:** bats 0 failures; memo appended.
    — **Consumers affected:** PR citation
    — **Done:** full bats 750/750 exit 0 (persisted log /tmp/opencode/bats-725-final.log); AC1 grep 0; AC2 pinned-phrase greps all green; router 5,237 bytes; fixes: none

## Technical Notes

- Pinned-phrase contract (grep-verified in the five test files): preamble "DO NOT execute any of the following unless" exactly once; "is the per-phase default" (grep -qF); "ticket exit gate" (−qiF); "runs full unconditionally" (−qiF); "explicit user request" ≥1; results.tsv only inside "## Iteration Protocol (opt-in)" (extract_section_range).
- worktree-pipeline pins: "resolved per arm" ≥1 and (rewritten) executor naming; test_v2_pipeline :47 asserts the run-plan template contains both "plan-execution-skill" and "explicit user request" — template + test updated together.
- The inline skill's unique content (delegate matrix, zero-subagent discipline) moves whole into modes/inline.md; the two gate loops remain prose-duplicated across gate.md/inline.md — residual, dedup deferred.
- Lean: inline (lean) out; plan-execution-skill already lean → 53→52; three lean literals in skill_profiles.bats + README lean phrase.
- AGENTS.md (repo) names the old owner in the HANDOFF paragraph; deploy/.AGENTS.md grep at execution.

## Risks & Mitigation

| Risk | Mitigation |
|------|------------|
| Guard pins break on rewording | Pins stay in the router verbatim; pinned-phrase greps in 1.3 before commit; scoped suites at 2.1 |
| Missed old-ID surface | AC1 grep at exit across all trees |
| worktree-pipeline arm semantics drift | "resolved per arm" phrase kept; worktree re-read at Step 5 of future runs |

## Trace

Appended per gate, oldest last.

LOG 2.1 corrections: (1) the first opencode.json edit removed only the resource LINE of the inline allow block, leaving a resource-less rule that surfaced as " not-a-real-skill" in the dead-allow negative fixture (join on undefined) — full block removed; (2) the tiered-gating file pins 7 more gate-contract phrases than first inventoried — a Gate-contract one-liners section now carries them verbatim in the router; (3) registry regen runs here (phase-1's commit carried a stale 80-registry; corrected to 79 in this commit — noted against the same-commit learning).

GATE 1.3 tier=light lint=- typecheck=n.a. build=n.a. unit=t e2e=n.a. (audits 0 missing both directions; 5 pinned-phrase greps pass; router 5,237 ≤ 10,240; description 44 words)

GATE 74780aa3 tier=full lint=- typecheck=n.a. build=n.a. unit=t e2e=n.a. (exit gate; bats 750/750; delta to final SHA is PLAN prose only)

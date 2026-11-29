# PLAN: Stale codegraph tool names across shipped skills and agents

**Branch**: feat/712
**Issue**: https://github.com/darellchua2/civiltekk-skills/issues/712
**Base**: dev

## Acceptance Criteria

- [x] AC1 — `grep -rnE "codegraph_(callers|callees|search|impact|node|files|status)" skills agents --include="*.md"` returns zero MCP-tool-shaped references; any surviving hit names the CLI form (`codegraph <verb>`), not `codegraph_<verb>`. The grep is the contract, not any site enumeration.
- [x] AC2 — every rewritten site preserves its instruction's intent (enumeration/impact gates still direct the review); verified hunk-by-hunk in this PLAN's Trace.
- [x] AC3 — after the rewrite, each reviewer gate (code-review-subagent, architecture-review-skill §2/§5, language-reviewer-subagent, uiux-reviewer-subagent, technical-design-specialist-subagent) retains a complete traversal path: primary (`codegraph_explore`) + no-CodeGraph fallback.
- [x] AC4 — full `bats tests/` green; `installer/registry.json` regenerated with no content drift beyond the timestamp.

## Dependency & Consumer Map

_Consumers located by grep (CodeGraph init skipped: `.codegraph/` not ignored — grep fallback per pipeline Step 4). The inventory below is the authoring-time lower bound; AC1's grep is the contract._

| Node (file/module) | Depends on (must precede) | Consumers (who depends on this) | Change risk |
|---------------------|---------------------------|---------------------------------|-------------|
| `agents/code-review-subagent.md`, `agents/language-reviewer-subagent.md`, `agents/uiux-reviewer-subagent.md`, `skills/architecture-review-skill/SKILL.md`, `agents/technical-design-specialist-subagent.md` (gate texts) | — | reviewer subagents at runtime (behavioral, not textual citers); `code-review-inline-skill` resolves the code-review checklist; guard tests pin names/phrases elsewhere in these files (tiered gating, HANDOFF — untouched lines) | med |
| remaining 20 files (agents ×15, skills ×5 — inventory below) | — | same class: runtime instructions | low |
| `installer/registry.json` | every edit above | installer, count-drift tests | med |
| server truth: installed `@colbymchenry/codegraph` 1.6.4 README:603/:609 | — | the rewrite wording (single MCP tool; unlisted names; CLI equivalents) | — |

Inventory (occurrences): explorer-subagent 9 · technical-design-specialist 8 · solution-docs technical-design route 5 · uiux-reviewer 5 · testing 5 · nextjs-specialist 5 · code-review 5 · opencode-repo-setup 4 · architecture-review-skill 4 · loop-operator 4 · language-reviewer 4 · autoresearch-code 4 · tdd 3 · opencode-tooling 3 · error-resolver 3 · documentation 3 · coverage 3 · cad-specialist 3 · architecture-review-subagent 3 · linting 2 · autoresearch-ml 2 · worktree-pipeline 1 · search-first 1 · autoresearch code route 1 · code-review overlay 1.

## Implementation Phases

### Phase 1: Reviewer gate texts (AC3 files)

- [x] **1.1** Rewrite `agents/code-review-subagent.md` (5 sites): the Direct-Caller Verification gate keeps primary = `codegraph_explore` per changed symbol (call paths + blast-radius arrive inline) and keeps its no-CodeGraph grep fallback intact.
    — **Why:** AC2/AC3 — the blocking direct-consumer gate must survive with a servable primary tool.
    — **Done when:** file grep for unlisted `codegraph_*` names = 0; hunk recorded in Trace.
    — **Consumers affected:** code-review-subagent runtime; code-review-inline-skill
    — **Done:** Direct-Caller gate: primary now codegraph_explore (call paths inline); CLI codegraph search for pattern detection; explore-per-symbol for symbol analysis; fallback untouched; 5 sites; grep 0
- [x] **1.2** Rewrite `skills/architecture-review-skill/SKILL.md` (4 sites; §2 step 5 tooling route + §5 primary): `codegraph_impact`/`codegraph_callers` → `codegraph_explore` (transitive call paths + blast-radius section inline; one call per changed symbol or area).
    — **Why:** AC3 — the blast-radius gate's primary evidence source must be servable.
    — **Done when:** file grep = 0; §5 gate still names evidence tiers + fallback; hunk recorded.
    — **Consumers affected:** architecture-review-subagent, pipeline Step 7 inline arm
    — **Done:** §2 route + §5 primary rewritten to explore-per-changed-symbol (transitive call paths + blast-radius inline); evidence tiers + fallback untouched; 4 sites; grep 0
- [x] **1.3** Rewrite `agents/language-reviewer-subagent.md` (4 sites), `agents/uiux-reviewer-subagent.md` (5), `agents/technical-design-specialist-subagent.md` (8): same explore-primary rewrite per site; keep every no-CodeGraph grep/glob fallback; keep each gate's blocking semantics.
    — **Why:** AC3 — all five gate-bearing texts together.
    — **Done when:** per-file greps = 0; each gate read end-to-end retains primary + fallback; hunks recorded.
    — **Consumers affected:** the five reviewer/design agents
    — **Done:** language-reviewer 4, uiux-reviewer 5, technical-design 8 sites rewritten (explore-primary/blast-radius + CLI search); all no-CodeGraph fallbacks verbatim; per-file grep 0
- [x] **1.4** Commit Phase 1 and push (agents + skills gate texts + this PLAN's ticks/Trace in one atomic commit).
    — **Why:** per-phase atomic commit discipline; PLAN updates ride phase commits.
    — **Done when:** commit pushed with its tier=light memo in Trace.
    — **Consumers affected:** Phase 2
    — **Done:** scoped bats (skill_isolation, code_review_inline, tiered_gating, autoresearch_protocol) green; commit pushed; fixes: none

### Phase 2: Remaining 20 files (mechanical rewrites)

- [x] **2.1** Rewrite the 12 agent files with ≥3 sites (explorer-subagent 9, testing 5, nextjs-specialist 5, loop-operator 4, autoresearch-code 4, tdd 3, opencode-tooling 3, error-resolver 3, documentation 3, coverage 3, cad-specialist 3, architecture-review-subagent 3): explore-primary or CLI-form wording per site, per-site judgment.
    — **Why:** AC1 — the bulk of the stale references.
    — **Done when:** per-file greps = 0; hunks recorded.
    — **Consumers affected:** those agents' runtime instructions
    — **Done:** 12 agent files rewritten (47 sites) — explore-primary/blast-radius wording or CLI forms per site; per-file greps 0
- [x] **2.2** Rewrite the 3 remaining low-count agent files (linting 2, autoresearch-ml 2, `agents/overlays/code-review-subagent.opencode.md` 1).
    — **Why:** AC1 — complete the agents tree.
    — **Done when:** per-file greps = 0; hunks recorded.
    — **Consumers affected:** those agents' runtime instructions
    — **Done:** linting 2, autoresearch-ml 2, opencode overlay 1 rewritten; greps 0
- [x] **2.3** Rewrite the 5 remaining skill files (`solution-docs-skill/references/routes/technical-design.md` 5, `opencode-repo-setup-skill/SKILL.md` 4, `worktree-pipeline-skill/SKILL.md` 1 — the PLAN-template `codegraph_callers` line, `search-first-skill/SKILL.md` 1, `autoresearch-skill/references/routes/code.md` 1).
    — **Why:** AC1 — the worktree-pipeline site is the PLAN template itself; future PLANs inherit its wording.
    — **Done when:** per-file greps = 0; hunks recorded.
    — **Consumers affected:** solution-docs, opencode-repo-setup, future pipeline PLANs
    — **Done:** solution-docs route 4 sites, opencode-repo-setup 1 (server misdocumentation corrected: one MCP tool, CLI-only verbs), worktree-pipeline PLAN template 1, search-first 1, autoresearch code route 1; greps 0
- [x] **2.4** Commit Phase 2 and push (tier=light memo).
    — **Why:** phase discipline.
    — **Done when:** commit pushed; Trace carries per-file grep results.
    — **Consumers affected:** Phase 3
    — **Done:** scoped bats (tiered_gating, v2_pipeline_contract, autoresearch_protocol, default_behavior) green; commit pushed; fixes: none

### Phase 3: Verification + deliverables

- [x] **3.1** Full gate (ticket exit gate): AC1 sweep grep, AC3 end-to-end gate reads, full `bats tests/`, `node installer/build-registry.mjs` regen + `--check`.
    — **Why:** AC4 + exit gate is full per tiered gating.
    — **Done when:** sweep = 0 MCP-shaped hits; bats 0 failures; registry check clean; memo appended.
    — **Consumers affected:** PR gate citation (Step 10a)
    — **Done:** full bats 750/750 green (exit 0); AC1 sweep 0; AC3 gate reads verified (all five keep primary+fallback); registry regen — content drift timestamp-only; fixes: none
- [x] **3.2** Tick all ACs; write Deliverables (weight line, change list, residual list incl. the out-of-scope `Task tool` fallback found at `technical-design-specialist-subagent.md:137`); final commit.
    — **Why:** AC2's hunk record + the generalizer output contract.
    — **Done when:** zero unchecked AC boxes; deliverables complete.
    — **Consumers affected:** PR body
    — **Done:** all ACs ticked; Deliverables written; files: PLANS/PLAN-712.md; fixes: none

## Technical Notes

- Server truth (verified 2026-11-29): installed package 1.6.4 README:603 "exposes a single tool — `codegraph_explore`"; :609 the other names "stay fully functional but **unlisted by default**"; re-enablement exists via `CODEGRAPH_MCP_TOOLS` but this deployment does not set it (this session's tool list shows exactly one codegraph tool).
- Rewrite vocabulary: enumeration → "`codegraph_explore` (call paths + blast-radius inline)"; impact → "read explore's blast-radius section"; shell-level enumeration → the CLI (`codegraph callers|impact|files|node <arg>`). Every no-CodeGraph grep/glob fallback is preserved verbatim.
- Out of scope, flagged: `technical-design-specialist-subagent.md:137` says "fall back to `explore` (Task tool)" — a capability-binding violation of the same "mechanism that doesn't exist" family, but not a codegraph tool name; recorded in Deliverables for the owner.
- Guard pins: `tests/test_tiered_gating.bats` and `test_default_behavior.bats` pin gate *phrases* ("ticket exit gate", "is the per-phase default"), not codegraph tool names (grep-verified 0 test references) — internal wording changes cannot break them; full bats at 3.1 backstops.
- Registry: agent body edits do not change frontmatter-derived fields, but the regen runs per the registry-drift learning; content drift must be timestamp-only.

## Dependencies

None (ticket B of the sequence; #710 merged as bd4472fc).

## Risks & Mitigation

| Risk | Mitigation |
|------|------------|
| Rewrite drops a gate's enumeration path (AC2) | Hunk-by-hunk Trace + AC3 end-to-end gate reads |
| Inventory is stale by execution time (sites drift) | AC1's grep is the contract; per-file greps re-run at each step |
| Blind sed mangles prose | Per-site judgment; no bulk replace; hunks reviewed |
| Registry drifts | Regen + `--check` in 3.1, same commit discipline |

## Deliverables (generalizer output contract)

**Weight line:** 91 stale tool references → 0, across 25 files (75 judged edits); every reviewer gate kept primary (explore) + fallback; description strings unchanged (no registry content drift — timestamp only).

**Change list:**
- Corrected: all six unlisted-tool names (`codegraph_callers/callees/search/impact/files/node`) rewritten to the deployed server's single-tool surface (`codegraph_explore`, call paths + blast-radius inline) or its CLI verbs where shell enumeration is the point.
- Corrected documentation: `opencode-repo-setup-skill/SKILL.md:154` claimed five MCP tools plus a nonexistent `codegraph_context`; now states the single-tool truth.
- Deleted: nothing (no roster change; 84 skills; lean 53).

**Residual list:**
- `agents/technical-design-specialist-subagent.md:116,137` and `agents/overlays/code-review-subagent.opencode.md:4` still carry "Task tool" / `subagent_type=` delegation wording — capability-binding violations outside #712's token scope, flagged for the owner (the OpenCode overlay using Claude vocabulary is its own oddity).
- The server is unpinned (`npx -y @colbymchenry/codegraph`); if a future version changes the surface, this wording needs re-verification.

## Trace

Appended per gate, oldest last.

LOG Step 9 review: 0 Critical / 0 Major / 1 Minor — residual list missed a third Task-tool site (:116), list corrected (grep-derived, same class as the #710 recurrence). Direct-caller coverage: runtime-behavioral consumers marked uninspectable, guard greps 0, full bats green. PLAN atomicity not re-checked here (Step 7 gate).

LOG 2.x hunks (AC2): 54 edits across 20 files, per-site judgment (no bulk replace); every fallback preserved; opencode-repo-setup:154 corrected from a five-tool MCP claim to the single-tool truth.

LOG 1.x hunks (AC2): 21 edits across 5 files — every site kept its enumeration intent (explore-primary + inline call paths/blast-radius; CLI `codegraph search` for pattern lookup); all no-CodeGraph fallbacks untouched. Full diff = phase commit.

GATE 84e51ebb tier=light lint=- typecheck=n.a. build=n.a. unit=t e2e=n.a. (scoped: 4 named bats files, per-file greps 0)

GATE 56073111 tier=light lint=- typecheck=n.a. build=n.a. unit=t e2e=n.a. (scoped: 4 named bats files, whole-tree sweep 0)

GATE bf705b77 tier=full lint=- typecheck=n.a. build=n.a. unit=t e2e=n.a. (exit gate; bats 750/750; delta to final SHA is this PLAN prose only)

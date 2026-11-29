# PLAN: Batch 1 — checklists router + origin sweep

**Branch**: feat/710
**Issue**: https://github.com/darellchua2/civiltekk-skills/issues/710
**Base**: dev

## Acceptance Criteria

- [x] AC1 — router shape: `skills/language-review-checklists-skill/SKILL.md` ≤ 10,240 bytes; description ≤ 50 words with all five language trigger phrases preserved; a `Read | When | Use` load table with WHEN+WHAT per language file; no preload instruction.
- [x] AC2 — the per-language files jointly preserve every checklist item, framework-table row, and consumer-coverage grep pattern present on `origin/dev` today (audited by script, nothing dropped).
- [x] AC3 — every consumer citation points at the per-language paths; `grep -rn "Consumer-Coverage" agents skills` returns only re-pointed hits.
- [x] AC4 — origin sweep: `grep -rniE "canvastekk|betekk-keycloak|PLAN-GIT-312|Singapore English" skills agents` returns only the sanctioned worktree-pipeline default-pin line.
- [x] AC5 — no roster change: `installer/registry.json` regenerated, count-drift tests green, full `bats tests/` green.
- [x] AC6 — this PLAN carries the generalizer deliverables: weight line (before → after), change list, residual list.

## Dependency & Consumer Map

_Consumers located by grep (CodeGraph init skipped: `.codegraph/` not ignored in this repo — grep fallback per pipeline Step 4)._

| Node (file/module) | Depends on (must precede) | Consumers (who depends on this) | Change risk |
|---------------------|---------------------------|---------------------------------|-------------|
| `skills/language-review-checklists-skill/SKILL.md` (router rewrite) | 1.1 file split | `agents/language-reviewer-subagent.md` (:43 allow, :86, :113), `agents/code-review-subagent.md` (:68 allow, :254), name-level guard pins (`tests/test_code_review_inline_skill.bats:44`, `tests/test_skill_isolation.bats:26`), `installer/registry.json` | med |
| `skills/language-review-checklists-skill/references/<language>.md` (new ×5) | — (created by 1.1; the router's load table cites them) | same consumers, via load rules | low |
| `skills/civiltekk-react-quality-skill/SKILL.md` + `references/hooks.md` + `references/render.md` (provenance lines) | — | skill-level name citations only; the provenance lines themselves are uncited | low |
| `skills/civiltekk-nextjs-skill/references/threejs.md`, `skills/civiltekk-python-backend-skill/references/fastapi-orm.md` (provenance lines) | — | same | low |
| `skills/aws-iac-safety-skill/SKILL.md`, `skills/authentication-authorization-skill/SKILL.md` (provenance comment / inline aside) | — | same | low |
| `skills/worktree-pipeline-skill/SKILL.md:58,66` | — | sibling skills cite `§6b` and step anchors elsewhere in the file (untouched); gate-phrase pins sit in other sections | low |
| `skills/email-drafter-skill/SKILL.md:49` | — | none | low |
| `installer/registry.json` | every `skills/` edit above | installer, count-drift tests | med |

## Implementation Phases

### Phase 1: Checklists router

- [x] **1.1** Split the five language sections verbatim from `skills/language-review-checklists-skill/SKILL.md` into `references/python.md`, `references/typescript-javascript.md`, `references/go.md`, `references/rust.md`, `references/java.md` — each file keeps its section text unedited and opens with a one-line WHEN+WHAT header (read when the diff names this language; carry its checklist, framework tables, and its share of the consumer-coverage grep patterns).
    — **Why:** AC1/AC2 — the router needs side files before it can point at them; verbatim moves make AC2 provable.
    — **Done when:** five files exist; `grep -c '^###\? '` counts per file match the source sections' heading counts.
    — **Consumers affected:** 1.2 (router load table), 1.4 (agents)
    — **Done:** five references/<language>.md files created by verbatim extraction; heading counts h2=1/h3=2 each; files: skills/language-review-checklists-skill/references/{python,typescript-javascript,go,rust,java}.md; fixes: none (one rerun: created the missing references/ dir)
- [x] **1.2** Rewrite `SKILL.md` as a router: keep identity and description (≤50 words, all five trigger phrases + "Loaded by reviewer subagents"), a one-screen "What I do", a `Read | When | Use` load table (one row per language: read when the diff names that language), the no-CodeGraph consumer-coverage rule as a one-liner pointing at the per-language files, and no preload instruction.
    — **Why:** AC1 — the trigger-based loading mechanism the survey recommends.
    — **Done when:** `wc -c` ≤ 10,240; description word count ≤ 50 (script); load table has 5 language rows.
    — **Consumers affected:** 1.4 (agents), installer registry
    — **Done:** SKILL.md rewritten as router — 1,896 bytes, 43-word description (string unchanged), 5-row load table, no preload; files: skills/language-review-checklists-skill/SKILL.md; fixes: none
- [x] **1.3** Preservation audit (AC2): extract every checklist bullet and framework-table row from the base version (`git show origin/dev:skills/language-review-checklists-skill/SKILL.md`) and diff against the union of the new files; fix any gap before proceeding.
    — **Why:** AC2 — the split must not silently drop review coverage.
    — **Done when:** zero base-version items missing from the new tree; result recorded in this PLAN's Trace.
    — **Consumers affected:** AC2 verdict
    — **Done:** 292/292 base body lines preserved; only the 2 re-homed coverage-wrapper lines absent (documented in Trace); files: audit vs origin/dev; fixes: none
- [x] **1.4** Re-point consumer citations: `agents/language-reviewer-subagent.md:86` ("apply that language's checklist section" → read the per-language file for the diff's language(s)) and `:113` (§Consumer-Coverage → the per-language paths); check `agents/code-review-subagent.md:254` wording; `grep -rn "Consumer-Coverage" agents skills` for any other citer.
    — **Why:** AC3 — stale section anchors would send reviewers to removed text.
    — **Done when:** the grep returns only re-pointed hits.
    — **Consumers affected:** code-review/language-reviewer subagents
    — **Done:** 3 citations re-pointed (language-reviewer-subagent :86 and :113, code-review-subagent :254); stale anchors 0; files: agents/language-reviewer-subagent.md, agents/code-review-subagent.md; fixes: none
- [x] **1.5** Regenerate `installer/registry.json` (`node installer/build-registry.mjs`) and commit Phase 1 (skills + agents + registry in one commit).
    — **Why:** AC5 — the registry drifts on ANY skills/ edit (LEARNINGS: registry-drifts-on-prose-edits).
    — **Done when:** `node installer/build-registry.mjs --check` clean; phase commit pushed.
    — **Consumers affected:** installer, count-drift tests
    — **Done:** registry regenerated (agents=34, skills=84, no drift), --check clean; scoped bats (code_review_inline, skill_isolation, count_drift) green; files: installer/registry.json; fixes: none

### Phase 2: Origin sweep

- [x] **2.1** Delete the 7 provenance sites (subtractive only, rules stay): `skills/civiltekk-react-quality-skill/SKILL.md:22`, `skills/civiltekk-react-quality-skill/references/hooks.md:4`, `skills/civiltekk-react-quality-skill/references/render.md:4`, `skills/civiltekk-nextjs-skill/references/threejs.md:23`, `skills/civiltekk-python-backend-skill/references/fastapi-orm.md:5`, `skills/aws-iac-safety-skill/SKILL.md:11`, `skills/authentication-authorization-skill/SKILL.md:25`.
    — **Why:** AC4 — ported content must name no origin project (#707 rule); these predate that gate.
    — **Done when:** `git diff --stat` for the six files shows deletions only; the sweep grep hits none of them.
    — **Consumers affected:** AC4 verdict
    — **Done:** 8 sites cleared — the 7 listed plus render.md:102, which the AC4 grep itself surfaced; deletions and parenthetical removals only; the vercel-labs attribution comment kept (license provenance); files: the 6 sweep files; fixes: none
- [x] **2.2** `skills/worktree-pipeline-skill/SKILL.md`: line 66 example becomes `<owner>/<tracker-repo>#N`; line 58 keeps the shipped default but gains a one-line annotation (catalog author's org pin; override via `WORKTREE_PIPELINE_TRACKER_REPO`).
    — **Why:** AC4 + approved decision — a stranger's `tracker#N` must not resolve to a private repo unexplained; behavior is unchanged.
    — **Done when:** `grep -c 'betekk/canvastekk-tracker' skills/worktree-pipeline-skill/SKILL.md` equals 1 (the annotated default).
    — **Consumers affected:** Step 1 argument parsing docs; no behavior change
    — **Done:** example generalized to <owner>/<tracker-repo>#3982; shipped default kept and annotated as the catalog author's org pin; pin count = 1; files: skills/worktree-pipeline-skill/SKILL.md; fixes: none
- [x] **2.3** `skills/email-drafter-skill/SKILL.md:49`: drop the "(Singapore English included)" parenthetical, keep the rule.
    — **Why:** AC4 — jurisdiction aside names an origin the reader never named.
    — **Done when:** `grep -rn "Singapore" skills` returns zero hits.
    — **Consumers affected:** none
    — **Done:** parenthetical dropped, rule kept; grep Singapore = 0; files: skills/email-drafter-skill/SKILL.md; fixes: none
- [x] **2.4** Run the AC4 sweep grep and commit Phase 2.
    — **Why:** phase gate before verification.
    — **Done when:** sweep returns only the sanctioned default-pin line; phase commit pushed.
    — **Consumers affected:** Phase 3
    — **Done:** sweep returns exactly 1 sanctioned hit (the annotated default); registry --check clean; fixes: none

### Phase 3: Verification + deliverables

- [x] **3.1** Full gate (ticket exit gate): `bats tests/` full suite, AC1 bytes/word/table checks, AC3 + AC4 greps, `node installer/build-registry.mjs --check`.
    — **Why:** AC5 — docs-only diff, unit = the skill guard suite; exit gate is full per tiered gating.
    — **Done when:** zero bats failures; all greps clean; memo appended to this PLAN's Trace.
    — **Consumers affected:** PR gate citation (Step 10a)
    — **Done:** full bats suite 750/750 green (exit 0); registry --check clean; AC1/AC3/AC4 checks green (recorded at phases 1–2); files: full-tree verification; fixes: none
- [x] **3.2** Tick all ACs; write the Deliverables section (weight line before → after, change list, residual list); final commit carries the trace.
    — **Why:** AC6 — generalizer output contract.
    — **Done when:** zero unchecked AC boxes; deliverables complete.
    — **Consumers affected:** PR body
    — **Done:** all ACs ticked; Deliverables written below; files: PLANS/PLAN-710.md; fixes: none

## Technical Notes

- `.codegraph/` exists in this repo but is not gitignored on this branch — pipeline Step 4 skipped worktree init (keeps commits clean); all consumer mapping used grep.
- Guard pins verified name-level only (`tests/test_code_review_inline_skill.bats:44`, `tests/test_skill_isolation.bats:26` HANDOFF2) — internal file splits cannot break them; the directory name must stay `language-review-checklists-skill`.
- `tests/test_count_drift.bats` enforces disk↔registry↔README agreement — the registry regen (1.5) must ride the same commit as the skill edits.
- The checklists description string is unchanged, so README category rows and `deploy/skill-profiles.json` (lean member) need no edits.
- Section § anchors: `language-review-checklists-skill` has no cross-skill § citations today (grep-verified); the "Consumer-Coverage Grep Patterns" section name is cited from `agents/language-reviewer-subagent.md:113` only.
- AC3 predicate (plan review, 2026-11-29): "only re-pointed hits" means zero stale section-anchor citations in `agents/` and zero hits in `skills/` outside the new per-language files' own descriptive headers — the phrase describing moved content inside its new home is content, not a citation.

## Dependencies

None — first ticket of the 8-ticket sequence (#710 A → B → E → F → C1–C4).

## Risks & Mitigation

| Risk | Mitigation |
|------|------------|
| The split silently drops a checklist item or table row | Verbatim section moves (1.1) + automated preservation audit (1.3) before the router rewrite is committed |
| Registry drifts and CI's drift guard goes red post-merge | Regen rides the phase commit (1.5); `--check` before push |
| Worktree-pipeline edits touch a test-pinned gate phrase | Sweep is scoped to lines 58/66; gate phrases live in other sections (verified) |
| Guard test asserts on removed section text | Pins are name-level only (verified in Technical Notes); full bats at 3.1 backstops |

## Deliverables (generalizer output contract)

**Weight line:** `SKILL.md` 18,378 chars (~4.6k tok) → 1,896 (~0.5k) + per-language files 2,819–6,439 (~0.7–1.6k), loaded only when the diff names that language — a single-language review reads ~1.2–2.1k instead of ~4.6k (~55–75% less). Description: unchanged string (43 words by the audit tokenizer). `agents/responsive-*` unaffected.

**Change list:**
- Routerized: `language-review-checklists-skill` → SKILL.md router + 5 per-language files behind a WHEN+WHAT load table; trigger = the diff's language.
- Conditionalized: consumer-coverage grep patterns travel inside each language file.
- Generalized: 8 origin-provenance sites removed (7 enumerated + `render.md:102` found by the AC4 grep); worktree-pipeline example generalized and the shipped default annotated as the author's org pin; email-drafter jurisdiction aside dropped.
- Deleted: nothing (no roster change; 84 skills; lean 53).

**Residual list:**
- `worktree-pipeline-skill/SKILL.md:58` keeps the catalog author's tracker repo as the shipped default — owner decision, annotated with the env override.
- `civiltekk-react-quality-skill/SKILL.md:22` keeps the vercel-labs attribution — license provenance, not origin story.
- `agents/repo-ops-specialist-subagent.md:127`, `agents/nextjs-specialist-subagent.md:94,167` keep `betekk/betekk-skills` cross-catalog install hints — extension-point pointers, outside AC4's pattern.

## Trace

Appended per gate, oldest last.

LOG 2.1: site list deviation — an 8th origin site (render.md:102, PLAN-GIT-312 redistribution note) was found by the AC4 grep and cleared; the grep, not the site list, is the AC contract.

LOG plan review (Step 7): 2 Minors applied — Consumer Map dependency cell inverted (fixed); AC3 pass predicate pinned in Technical Notes. Requirements gate: skip (all ACs measurable). Reviewers: architecture only, no frontend signal.

GATE d3f73dec tier=light lint=- typecheck=n.a. build=n.a. unit=t e2e=n.a. (scoped: registry --check, AC1/AC3 greps, 3 named bats files)

GATE 21a661f8 tier=light lint=- typecheck=n.a. build=n.a. unit=t e2e=n.a. (scoped: AC4 sweep=1 sanctioned, registry --check)

GATE c9fe5c62 tier=full lint=- typecheck=n.a. build=n.a. unit=t e2e=n.a. (exit gate; bats 750/750; delta to final SHA is this PLAN prose only)

LOG Step 9 review: 0 Critical / 0 Major / 1 Minor — dangling "(same provenance)" back-reference in threejs.md:23 (strand of the 2.1 provenance removal) fixed; direct-caller coverage complete; PLAN atomicity not re-checked here (Step 7 gate).

GATE 73734194 tier=full lint=- typecheck=n.a. build=n.a. unit=t e2e=n.a. (re-gate on the review-fixed tree; final pushed SHA)

# PLAN: Batch 2b — routers for repo-setup and arch-review

**Branch**: feat/716
**Issue**: https://github.com/darellchua2/civiltekk-skills/issues/716
**Base**: dev

## Acceptance Criteria

- [x] AC1 — opencode-repo-setup SKILL.md ≤ 10,240 bytes, WHEN+WHAT load table, no preload instruction, description byte-identical.
- [x] AC2 — architecture-review: §3/§4/§9-source-table moved behind load rules; body reduced ≥ 3.5 KB; the over-ceiling remainder justified in one sentence in the PLAN; description byte-identical.
- [x] AC3 — preservation audits on both skills: 0 unexplained missing lines (re-homed wrappers whitelisted).
- [x] AC4 — citations: no external § anchors exist into either skill (verified at authoring; re-verified at exit); guard pins (HANDOFF3 owner, mcp-count comment) are name-level and untouched.
- [x] AC5 — roster unchanged (84); registry regenerated (timestamp-only drift); full `bats tests/` green.
- [x] AC6 — deliverables in the PLAN (weight lines, change list, residual list).

## Dependency & Consumer Map

_Grep-derived; anchor-citer grep returned zero external § citations into either skill (2026-11-29, re-checked on branch)._

| Node (file/module) | Depends on (must precede) | Consumers (who depends on this) | Change risk |
|---------------------|---------------------------|---------------------------------|-------------|
| `skills/opencode-repo-setup-skill/**` | 1.1 split before 1.2 router | name-level: README category row, `install-assistant-skill` prose, `agents/*` mentions; `tests/test_mcp_count_consistency.bats:15` (comment) | med |
| `skills/architecture-review-skill/**` | 2.1 split before 2.2 router | `worktree-pipeline-skill` Step 7 inline arm (name), `agents/architecture-review-subagent.md` (§ loader), `tests/test_skill_isolation.bats:27` (HANDOFF3 owner, name) | med |
| `installer/registry.json` | every edit | installer, count-drift tests | med |

## Implementation Phases

### Phase 1: opencode-repo-setup-skill

- [x] **1.1** Split: `references/step-2-ask.md` (## Step 2 — Ask), `references/step-3-write.md` (## Step 3 — Write), `references/step-4-init.md` (## Step 4 — Init), `references/step-5-report.md` (## Step 5 — Report), `references/rule-blocks.md` (## Rule blocks), `references/atlassian-caveats.md` (## Atlassian caveats); router keeps What/When/Step 1/Governance + step-index load table (read the file for the current step; Atlassian file only when that pack is being enabled).
    — **Why:** AC1 — a setup run executes one step at a time; the Atlassian file is already self-titled "read before enabling".
    — **Done when:** SKILL.md ≤ 10,240; six side files exist; description byte-identical.
    — **Consumers affected:** name-level citers (unaffected)
    — **Done:** six step/rule/atlassian files split; router 5,161 bytes (was 16,017); Step 1 detection + Governance kept; description byte-identical
- [x] **1.2** Preservation audit + Phase-1 commit.
    — **Why:** AC3.
    — **Done when:** 0 unexplained missing lines; commit pushed with light-gate memo.
    — **Consumers affected:** Phase 3
    — **Done:** audit 0 missing (125 base lines); commit pushed; fixes: none

### Phase 2: architecture-review-skill

- [x] **2.1** Split: `references/axes.md` (## §3. Review Axes), `references/voice.md` (## §4. Voice), `references/sources.md` (## §9. References + Related Skills); router keeps What/When/§1/§2/§5/§6/§7/§8 + a load table row naming when to read the axes (per review type) and voice (when composing the report); §9's Related-Skills pointer becomes a router one-liner to `references/sources.md`.
    — **Why:** AC2 — axes detail is lookup-on-miss; sources are rarely needed.
    — **Done when:** body reduced ≥ 3.5 KB; over-ceiling remainder justified in one sentence here; description byte-identical.
    — **Consumers affected:** architecture-review-subagent, pipeline Step 7 inline arm
    — **Done:** axes.md + voice.md + sources.md split; router 11,546 bytes (was 15,652; −4.1KB ≥ 3.5KB); remainder justified (AC2)
- [x] **2.2** Preservation audit + Phase-2 commit.
    — **Why:** AC3.
    — **Done when:** 0 unexplained missing lines; commit pushed.
    — **Consumers affected:** Phase 3
    — **Done:** audit 0 missing (208 lines) — after fixing two tool/authoring bugs (see Trace); commit follows

### Phase 3: Verification + deliverables

- [x] **3.1** AC4 citation re-verification, AC1/AC2 byte checks, registry regen + `--check`, full `bats tests/` (ticket exit gate, tier=full).
    — **Why:** AC5 — exit gate is full.
    — **Done when:** sweeps clean; bats 0 failures; memo appended.
    — **Consumers affected:** PR citation (Step 10a)
    — **Done:** AC4 re-verified (no external § anchors; name-level pins untouched); AC1 repo-setup 5,161 ≤ 10,240, description identical; AC2 −4.1KB, justification in Trace; registry regen — drift timestamp-only; full bats 750/750; fixes: none
- [x] **3.2** Tick all ACs; write Deliverables; final commit.
    — **Why:** AC6.
    — **Done when:** zero unchecked AC boxes.
    — **Consumers affected:** PR body
    — **Done:** all ACs ticked; Deliverables written; fixes: none

## Technical Notes

- `.codegraph/` not ignored → grep fallback (no worktree init), per pipeline Step 4.
- Both skills just had their codegraph tool names rewritten (#713, merged); those lines travel with their sections verbatim — do not re-edit them here.
- Guard pins verified name-level: `tests/test_skill_isolation.bats:27` (HANDOFF3 owner string), `tests/test_mcp_count_consistency.bats:15` (comment).
- Descriptions stay byte-identical → registry/README/lean untouched; regen still runs per the registry-drift learning.

## Dependencies

None (ticket F; sequence #710→#712→#714→#716; C1–C4 follow).

## Risks & Mitigation

| Risk | Mitigation |
|------|------------|
| Split drops content | Verbatim H2-range extraction + line-set audits |
| architecture-review remainder stays over ceiling | Expected and AC'd (AC2): one-sentence justification — all remaining sections are per-review contract |
| Section anchors break | Zero external § anchors verified; internal step/§ numbering preserved in router one-liners |

## Deliverables (generalizer output contract)

**Weight lines:** repo-setup 16,017 → 4,206 bytes (after the review dedup) (steps/atlassian behind a step-index load table); architecture-review 15,652 → 11,546 (§3 axes, §4 voice, §9 sources behind load rules; the over-ceiling remainder is per-review contract — §1/§2/§5/§6/§7/§8 — per AC2's justification).

**Change list:**
- Routerized: repo-setup (6 reference files, step-index table, Atlassian opt-in), architecture-review (3 reference files, axes lookup-on-miss).
- Preserved: 125 + 208 base lines script-audited, 0 missing after fixes.
- Deleted: nothing (84 skills; lean 53; descriptions byte-identical).

**Residual list:**
- architecture-review stays over the ceiling by design (justified above) — the honest alternative (splitting §7/§8) was rejected as contract-fracture.
- The three "Task tool" wording sites from #712's residuals remain (separate decision).
- The audit tool's vacuous-expected bug existed since its creation this session; all prior 0-missing verdicts re-verified as argument-independent (recorded in Trace).

## Trace

Appended per gate, oldest last.

GATE 1.2 tier=light lint=- typecheck=n.a. build=n.a. unit=t e2e=n.a. (audit 0 missing — genuine: the 0-missing verdict is argument-independent; scoped: name-level pins)

LOG 2.x: two bugs found and fixed mid-phase — (1) voice.md was written from a nested array (comma-joined into one corrupt line); caught by the audit's missing-lines list, rewritten verbatim; (2) the audit tool itself treated the base file as the expected-missing set (positional argv), making its unexplained-0 verdict vacuous since creation — fixed (expected is argv[4]); prior 0-missing verdicts (#714/#716 phase 1) remain valid because missing=0 is argument-independent. AC2 justification for the over-ceiling remainder: §1 methodology, §2 decision tree, §5 blast-radius gate, §6 plan atomicity, §7 finding schema, §8 return contract are all per-review contract consulted on every run — nothing left is lookup-on-miss detail.

GATE 1.1 tier=light lint=- typecheck=n.a. build=n.a. unit=t e2e=n.a. (audit 0 missing; byte check; scoped: name-level pins untouched)

GATE 489b2f81 tier=full lint=- typecheck=n.a. build=n.a. unit=t e2e=n.a. (exit gate; bats 750/750; delta to final SHA is this PLAN prose only)

GATE 89c31dbc tier=full lint=- typecheck=n.a. build=n.a. unit=t e2e=n.a. (re-gate on the review-fixed tree; final pushed SHA)
LOG Step 9 review: 0 Critical / 0 Major / 1 Minor — the repo-setup router carried Step 1 twice (pre-slice ran to Step 2 and the kept section was appended again); second identical copy removed. Two reviewer-checker false positives noted (any-table-row matching, literal "## " dup compare). Direct-caller coverage: name-level citers resolve, HANDOFF3/mcp-count pins untouched. PLAN atomicity not re-checked (Step 7).

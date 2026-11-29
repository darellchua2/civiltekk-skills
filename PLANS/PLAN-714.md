# PLAN: Batch 2a — trigger routers for five monolith skills

**Branch**: feat/714
**Issue**: https://github.com/darellchua2/civiltekk-skills/issues/714
**Base**: dev

## Acceptance Criteria

- [x] AC1 — each of the five SKILL.md bodies ≤ 10,240 bytes with a WHEN+WHAT load table and no preload instruction; descriptions byte-identical to origin/dev.
- [x] AC2 — per-skill preservation audits: every base-version rule/checklist/table row/template line appears in the new tree (script audit; wrapper/re-homed lines listed explicitly in Trace).
- [x] AC3 — zero stale section anchors: external citations of these five skills are name-level only (grep-verified at authoring: nextjs-specialist + civiltekk-nextjs → amplify; pr-workflow/ticketing/git-commits → semantic-release; logging↔docker, aws-iac-safety, opentofu, database-migration → docker; solution-docs technical-design route + code-review allowlist → logging; startup-docs + startup-founder → construction-bd). Content moves must not break any of them.
- [x] AC4 — no roster change (84 skills); `installer/registry.json` regenerated (timestamp-only drift); full `bats tests/` green.
- [x] AC5 — per-skill weight lines, change list, residual list in this PLAN.

## Dependency & Consumer Map

_Grep-derived (CodeGraph init skipped: `.codegraph/` not ignored)._

| Node (file/module) | Depends on (must precede) | Consumers (who depends on this) | Change risk |
|---------------------|---------------------------|---------------------------------|-------------|
| `skills/amplify-nextjs-deployment-skill/**` | 1.1 split before 1.2 router | `civiltekk-nextjs-skill/SKILL.md:109` (name), `agents/nextjs-specialist-subagent.md:49` (allowlist) | med |
| `skills/semantic-release-convention-skill/**` | 2.1 before 2.2 | `civiltekk-pr-workflow-skill` (:81, create.md:19, merge.md:38), `ticketing-skill` (:32, :123, github.md:128, README:53), `civiltekk-git-commits-skill:9` — all name-level | med |
| `skills/docker-containerization-skill/**` | 3.1 before 3.2 | `logging-observability:37`, `aws-iac-safety:29`, `civiltekk-opentofu:90`, `database-migration:40` (names), `agents/opentofu-explorer-subagent.md:39` (allowlist) | med |
| `skills/logging-observability-skill/**` | 4.1 before 4.2 | `solution-docs technical-design route:270` (name), `agents/code-review-subagent.md:86` (allowlist) | med |
| `skills/construction-bd-skill/**` | 5.1 before 5.2 | `civiltekk-startup-docs-skill:51` (name), `agents/startup-founder-subagent.md:37` (allowlist) | med |
| `installer/registry.json` | every skill edit | installer, count-drift tests | med |

## Implementation Phases

### Phase 1: amplify-nextjs-deployment-skill

- [x] **1.1** Split per target structure: `references/critical-rules.md` (## The 7 Critical Rules), `templates/amplify.yml` (## Canonical amplify.yml Template — verbatim artifact), `references/deploy-trigger.md` (## GitHub Actions Deploy Trigger), `references/operations.md` (## Post-Deploy Verification + ## Rollback Strategy + ## Troubleshooting Matrix), `references/project-files.md` (## Key Files + ## Detection Commands); rewrite SKILL.md as router (What/When/Prerequisites/Detection one-liners + load table + Related Skills; descriptions untouched).
    — **Why:** AC1/AC2 — the failure-path detail (verify/rollback/troubleshoot) loads only on a failed or verifying deploy.
    — **Done when:** SKILL.md ≤ 10,240 bytes; all six side files exist; per-file heading counts match source sections.
    — **Consumers affected:** nextjs-specialist-subagent, civiltekk-nextjs-skill
    — **Done:** split per target structure; router 3,309 bytes (was 15,191); 5 references + templates/amplify.yml; heading counts match; grep clean
- [x] **1.2** Preservation audit (line-set diff vs origin/dev; re-homed wrapper lines listed in Trace) + Phase-1 commit.
    — **Why:** AC2.
    — **Done when:** zero unexplained missing lines; commit pushed with light-gate memo.
    — **Consumers affected:** Phase 6
    — **Done:** audit clean — 191/193 verbatim + 2 re-homed wrappers + 1 restored rule; scoped checks green; fixes: one audit-caught restore (Critical env-grep rule)

### Phase 2: semantic-release-convention-skill

- [x] **2.1** Split: `references/conventions.md` (## 1 Commit Message Convention + ## 2 PR Title Convention + ## 3 PR Label Rules), `references/release-pipeline.md` (## 4 Merge Strategy + ## 5 Release Tag Convention + ## 6 GitHub Actions Requirements); router keeps What/When/Governed Skills/Consumed By/Quick Reference/References + load table.
    — **Why:** AC1 — message/label authoring (the hot path) loads ~2 sections, not six.
    — **Done when:** SKILL.md ≤ 10,240; two side files exist; heading counts match.
    — **Consumers affected:** pr-workflow, ticketing, git-commits (name-level only)
    — **Done:** conventions.md (§1–§3) + release-pipeline.md (§4–§6); router keeps Quick Reference; 4,522 bytes; audit 0 missing
- [x] **2.2** Preservation audit + Phase-2 commit.
    — **Why:** AC2.
    — **Done when:** zero unexplained missing lines; commit pushed.
    — **Consumers affected:** Phase 6
    — **Done:** audit 0 missing (274 lines); commit pushed; fixes: none

### Phase 3: docker-containerization-skill

- [x] **3.1** Split: `references/build.md` (## Step 1 Dockerfile Templates + ## Step 2 Image Size + ## Step 4 Layer Caching + ## Build ARG Centralization), `references/run.md` (## Step 3 Compose + ## Step 5 Health Checks + ## Step 7 Graceful Shutdown), `references/operations.md` (## Step 6 Security Scanning + ## Deployment Rollback Strategy); router keeps What/When/Related + task load table.
    — **Why:** AC1 — a build task loads build sections only.
    — **Done when:** SKILL.md ≤ 10,240; three side files exist; heading counts match.
    — **Consumers affected:** opentofu-explorer-subagent, four name-level citers
    — **Done:** build/run/operations.md; router 2,078 bytes; audit 0 missing
- [x] **3.2** Preservation audit + Phase-3 commit.
    — **Why:** AC2.
    — **Done when:** zero unexplained missing lines; commit pushed.
    — **Consumers affected:** Phase 6
    — **Done:** audit 0 missing (281 lines); commit pushed; fixes: none

### Phase 4: logging-observability-skill

- [x] **4.1** Split: `references/instrumentation.md` (## Step 1 Structured Logging + ## Step 2 Log Levels + ## Step 3 Correlation IDs), `references/platforms.md` (## Step 4 OpenTelemetry + ## Step 5 Sentry), `references/stack-setup.md` (## Step 6 Observability Stack Setup); router keeps What/When/Related + load table.
    — **Why:** AC1 — instrumenting a Winston app loads Step 1–3 only.
    — **Done when:** SKILL.md ≤ 10,240; three side files exist; heading counts match.
    — **Consumers affected:** code-review-subagent allowlist, solution-docs route
    — **Done:** instrumentation/platforms/stack-setup.md; router 2,010 bytes (first attempt breached the ceiling via a postAfter bug — restored and re-split)
- [x] **4.2** Preservation audit + Phase-4 commit.
    — **Why:** AC2.
    — **Done when:** zero unexplained missing lines; commit pushed.
    — **Consumers affected:** Phase 6
    — **Done:** audit 0 missing (255 lines); commit pushed; fixes: one re-split

### Phase 5: construction-bd-skill

- [x] **5.1** Split: `references/proposal.md` (## Proposal Summarization Workflow), `references/quotation.md` (## Quotation Preparation Workflow incl. pricing standards), `references/terminology.md` (## Construction Industry Terminology), `references/atlassian.md` (## Atlassian Integration Workflow), `references/documents.md` (## Document Generation Specifications), `references/market-rates.md` (## Web Search Usage for Market Rates); router keeps identity + task load table + one-liners from ## Error Handling and ## Best Practices (detail stays verbatim inside the route files it applies to — split error-handling subsections into their matching route files, general recovery stays in the router).
    — **Why:** AC1 — a quotation task loads quotation + terminology, not proposal/JIRA/docs.
    — **Done when:** SKILL.md ≤ 10,240; six side files exist; heading counts match (error-handling subsections accounted).
    — **Consumers affected:** startup-founder-subagent, civiltekk-startup-docs-skill
    — **Done:** six route files + error-handling subsections split per route, General Error Recovery + intro kept in router; 2,429 bytes; audit 0 missing
- [x] **5.2** Preservation audit + Phase-5 commit.
    — **Why:** AC2.
    — **Done when:** zero unexplained missing lines; commit pushed.
    — **Consumers affected:** Phase 6
    — **Done:** audit 0 missing (278 lines); fixes: none

### Phase 6: Cross-skill verification + deliverables

- [x] **6.1** AC3 citation sweep (the five names' citers still resolve — name-level, so content moves must not break them; grep each), AC1 re-checks on all five routers, `node installer/build-registry.mjs` regen + `--check` (timestamp-only drift), full `bats tests/` (ticket exit gate, tier=full).
    — **Why:** AC3/AC4 — exit gate is full.
    — **Done when:** sweeps clean; bats 0 failures; memo appended.
    — **Consumers affected:** PR citation (Step 10a)
    — **Done:** citation sweep: 26 name-level citers resolve; AC1 bytes+frontmatter green on all five; registry regen — drift timestamp-only; full bats 750/750; fixes: none
- [x] **6.2** Tick all ACs; write Deliverables (per-skill weight lines, change list, residual list incl. the construction-bd tracker/terminology findings flagged for the owner); final commit.
    — **Why:** AC5.
    — **Done when:** zero unchecked AC boxes.
    — **Consumers affected:** PR body
    — **Done:** all ACs ticked; Deliverables written; files: PLANS/PLAN-714.md; fixes: none

## Technical Notes

- Descriptions stay byte-identical → registry rows, README category lines, and `deploy/skill-profiles.json` membership untouched; the regen is still run per the registry-drift learning.
- Splitter discipline from #711: extract by H2 ranges programmatically, verbatim moves, per-file WHEN+WHAT header (`> **Load rule:** read when …`), re-homed wrapper lines whitelisted in the audit.
- construction-bd error-handling has per-subsystem subsections (Web Search / JIRA / Confluence / Document Generation / General) — subsections travel with their route file; "General Error Recovery" stays in the router.
- The construction-bd US-terminology (OSHA, Prevailing Wage) and JIRA `Project: BD` findings are NOT in scope; they ride the residual list for the owner (survey finding; routerization is structure-only).

## Dependencies

None (ticket E; sequence #710→#712→#714; C1–C4 follow).

## Risks & Mitigation

| Risk | Mitigation |
|------|------------|
| Split drops content across five skills | Verbatim H2-range extraction + per-skill line-set audits before each commit |
| Load tables point at wrong paths | Per-file existence + heading-count checks in each split step |
| Registry drift | Regen + `--check` at 6.1, same-commit discipline |
| construction-bd error-handling split loses the general path | "General Error Recovery" explicitly kept in the router (5.1) |

## Deliverables (generalizer output contract)

**Weight lines (SKILL.md, before → after):** amplify 15,191 → 3,293 · semantic-release 14,456 → 4,522 · construction-bd 12,820 → 2,429 · docker 12,355 → 2,078 · logging 12,068 → 2,010. Side files carry the detail behind WHEN+WHAT load rules (trigger = current task/stack/failure state).

**Change list:**
- Routerized: five skills → 19 reference files + 1 template artifact (`templates/amplify.yml`).
- Conditionalized: failure-path detail (verify/rollback/troubleshoot) loads only on a failed or verifying deploy; per-stack logging/docker sections load only for that stack.
- Preserved: every base content line script-audited (0 unexplained across all five); construction-bd error-handling subsections travel with their routes, General Error Recovery stays in the router.
- Deleted: nothing (84 skills; lean 53; descriptions byte-identical).

**Residual list:**
- construction-bd: US-market terminology (OSHA, Prevailing Wage) and the JIRA `Project: BD` hardcode remain (out of scope; flagged per the survey for an owner decision — a region/tracker split or the GitHub-default flip).
- construction-bd `references/atlassian.md` is now an opt-in route (load rule: only when the client workspace is JIRA/Confluence) — consistent with the Atlassian-MCP default-disabled decision.
- amplify `references/critical-rules.md` retains origin-flavored framing ("Production-Learned") without naming any project — specificity pass clean.

## Trace

Appended per gate, oldest last.

LOG phase-tick deviation: phases 2–5 executed in one batch; their per-phase PLAN ticks/Done lines and light-gate evidence (audit results, byte counts) land with the 6.1 commit instead of five separate PLAN-carrying commits — the per-skill source commits are atomic per phase as planned.
LOG 1.2 audit: 193 base lines; 2 wrapper lines re-homed (section heading + lead, now the load-table row and Rules bullet); 1 near-loss caught by the audit itself (the post-fence **Critical:** env-grep rule) — restored verbatim into the router Rules.

GATE 4cff1d7f tier=light lint=- typecheck=n.a. build=n.a. unit=t e2e=n.a. (scoped: per-file greps, byte checks, line-set audit)
LOG 1.2 correction: the audit above initially reported 3 missing lines — the Critical env-grep rule was bulleted on re-home (leading "- ") and the audit compared raw lines. Normalization fixed (leading list markers stripped both sides); corrected run: 2 expected wrapper lines only. The phase-1 commit message phrase "audit clean" refers to this corrected run.
LOG 1.2 final audit verdict: three audit runs — (1) raw-line audit, which caught the Critical-rule near-loss; (2) normalization run VOID (frontmatter cut at the first `---` thematic break, truncating the have-side); (3) fixed run, final verdict: 191 base lines, 2 re-homed wrappers, 0 unexplained. Preservation rests on run 3; the intermediate "corrected run: 2 expected" line above was premature and is superseded by this verdict.

GATE 6c7085c3 tier=full lint=- typecheck=n.a. build=n.a. unit=t e2e=n.a. (exit gate; bats 750/750; delta to final SHA is this PLAN prose only)

GATE de6180b9 tier=full lint=- typecheck=n.a. build=n.a. unit=t e2e=n.a. (re-gate on the review-fixed tree; final pushed SHA)
LOG Step 9 review: 0 Critical / 0 Major / 1 Minor — duplicated "## Error Handling" heading in the construction-bd router (literal + intro-carried), fixed; load-table paths verified, no-preload check clean, frontmatter byte-identical. Direct-caller coverage: 26 name-level citers resolve. PLAN atomicity not re-checked (Step 7).

# PLAN: boundary clauses for skill descriptions + citation-drift fixes + pipeline trim

**Branch**: feat/732
**Issue**: https://github.com/darellchua2/civiltekk-skills/issues/732
**Base**: dev

## Acceptance Criteria
- [ ] 0/79 SKILL.md descriptions fail the boundary-clause check (maintainer bloat rule 4)
- [ ] Every edited description keeps all its trigger phrases and ≤50 words
- [ ] Citation-drift scan reports 0 violations (kw-no-cite + iff-mismatch)
- [ ] `wc -l skills/worktree-pipeline-skill/SKILL.md` ≤ 600; no external §anchor citation broken
- [ ] `node installer/build-registry.mjs --check` green; registry.json regenerated in the same commit as description edits

## Dependency & Consumer Map

| Node (file/module) | Depends on (must precede) | Consumers (who depends on this) | Change risk |
|---------------------|---------------------------|---------------------------------|-------------|
| 74 × `skills/*/SKILL.md` frontmatter `description` | — | `installer/build-registry.mjs` → `installer/registry.json` → installer init (--list/--describe/TUI), skill loader routing | med |
| `installer/registry.json` | description edits (generated — regenerate, never hand-edit) | installer init.mjs, README category table (#735 regenerates index) | med |
| `skills/code-principles-skill/SKILL.md`, `research-paper-generation-skill`, `wayfinder-skill` | — | autoresearch citation-drift audit pass | low |
| `skills/worktree-pipeline-skill/SKILL.md` + new `references/plan-authoring.md` | anchor-citation survey (2.1) | pipeline callers citing §PLAN Authoring / §6x anchors; other skills' prose | med |

## Implementation Phases

### Phase 1: citation-drift fixes
- [ ] **1.1** Align code-principles-skill: read body, resolve iff-mismatch (frontmatter `metadata.protocol` present, Iteration Protocol section absent) with the minimal direction the audit pass suggests, and satisfy kw-no-cite
    — **Why:** only skill failing both drift rules; frontmatter/section contract must hold in one direction
    — **Done when:** citation-drift scan no longer flags code-principles-skill
    — **Consumers affected:** autoresearch protocol audits
- [ ] **1.2** Add missing `autoresearch-skill/references/` citations to research-paper-generation-skill
    — **Why:** iteration keywords present without citation (kw-no-cite)
    — **Done when:** scan clean for the file
    — **Consumers affected:** autoresearch protocol audits
- [ ] **1.3** Add missing citations to wayfinder-skill
    — **Why:** kw-no-cite violation
    — **Done when:** scan clean for the file
    — **Consumers affected:** autoresearch protocol audits
- [ ] **1.4** Commit phase 1 (`fix(skills): citation-drift alignment`) and re-run drift scan as step gate
    — **Why:** phase commit boundary; scan is the phase's check
    — **Done when:** scan prints 0 violations, commit pushed
    — **Consumers affected:** none

### Phase 2: worktree-pipeline trim to ceiling
- [ ] **2.1** Survey external citations of worktree-pipeline anchors (`§PLAN Authoring`, `§6a`–`§6f`, `§Adaptive Review`) across repo docs/AGENTS.md/skills/agents prose
    — **Why:** external § anchors must survive any restructure (maintainer redundancy rule)
    — **Done when:** cited-anchor inventory recorded in this PLAN's Technical Notes
    — **Consumers affected:** citing skills/docs
- [ ] **2.2** Move §PLAN Authoring (6a–6f) to `skills/worktree-pipeline-skill/references/plan-authoring.md`; leave a stub section carrying every externally-cited anchor with a pointer
    — **Why:** 651 → ≤600 lines needs ~50+ lines out; authoring detail is the largest self-contained block
    — **Done when:** SKILL.md ≤600 lines; every anchor found in 2.1 still resolves (stub or moved target)
    — **Consumers affected:** pipeline callers, PLAN-authoring sessions
- [ ] **2.3** Commit phase 2 (`refactor(worktree-pipeline): split plan-authoring detail to reference`) and re-run line count as step gate
    — **Why:** phase commit boundary
    — **Done when:** ≤600 lines verified, commit pushed
    — **Consumers affected:** none

### Phase 3: boundary clauses at scale
- [ ] **3.1** Author a per-category boundary-clause map (all flagged categories: Code Quality, Framework, Git/Workflow, CAD & Hardware Design, DevOps, Agent Optimization, Framework-Specific, OpenCode Meta, remaining) — family handoffs worded per the colliding-family pairs from the audit (install vs setup vs doc-sync; inline workers vs workflow; reviewer family; per-framework not-sibling-framework)
    — **Why:** boundaries must route collisions, not boilerplate; per-family wording is the semantic unit
    — **Done when:** map committed to this PLAN's Technical Notes, every flagged skill covered
    — **Consumers affected:** all flagged descriptions
- [ ] **3.2** Script-apply clause to each flagged description (idempotent: skip already-passing; append inside the `description` block before Triggers; preserve every trigger phrase verbatim)
    — **Why:** 74 mechanical edits need one deterministic pass; manual per-file editing invites drift
    — **Done when:** boundary scan flags 0 skills; script diff summary shows 74 files touched
    — **Consumers affected:** registry (step 3.4)
- [ ] **3.3** Word-fit pass: descriptions ≤50 words pre-edit stay ≤50 after clause (light trim); the 9 pre-existing over-cap descriptions (pr-workflow 116w, zai-media 103w, opentofu 95w, nextjs 86w, react-quality 68w, doc-sync 68w, startup-docs 68w, ponytail-audit 63w, context-optimization 59w) take a short clause and must not grow past pre-edit length — full compression deferred
    — **Why:** house contract caps descriptions at 50 words, but rewriting 116-word routing surfaces mid-batch risks semantic loss on critical workflow skills
    — **Done when:** every edited description ≤50 words where pre-edit ≤50; over-cap nine no longer than pre-edit; triggers intact everywhere
    — **Consumers affected:** description consumers (loader/registry)
- [ ] **3.4** Regenerate `installer/registry.json` (`node installer/build-registry.mjs`) and commit phase 3 (`feat(skills): boundary clauses for skill descriptions`) — source + generated artifact in one commit
    — **Why:** registry is generated; same-commit regeneration is the drift guard
    — **Done when:** `--check` green; registry diff contains only description lines + generatedAt
    — **Consumers affected:** installer init.mjs, loader
- [ ] **3.5** Commit phase 3 gate: boundary scan + word-count + trigger-preservation diff audit as the step gate
    — **Why:** bulk description edits are exactly where silent trigger drift happens; the gate catches it pre-registry
    — **Done when:** 0 boundary flags; 0 trigger-phrase regressions; 0 over-50-word descriptions
    — **Consumers affected:** none

### Phase 4: exit gate (full)
- [ ] **4.1** Full scoped gate: maintainer one-pass validation (79 files), `build-registry.mjs --check`, citation-drift scan, boundary scan, scoped bats (test_skill_isolation, init, test_count_drift, skill_profiles)
    — **Why:** ticket exit gate is full tier
    — **Done when:** all green; `GATE <sha> tier=full` memo appended to Trace
    — **Consumers affected:** PR citation (Step 10a)

## Technical Notes
- 74 skills flagged (issue said 73 pre-#731; the check-to-zero AC governs). 29 would exceed 50 words with a clause → step 3.3.
- Flagged-category spread: Code Quality 9, Framework 9, Git/Workflow 7, CAD 6 (post-#733 these fold — clauses land now, #733 deletes 5 of them later; harmless), DevOps 5, Agent Optimization 5, Framework-Specific 4, OpenCode Meta 4, remainder small.
- Duplication matrix: 0 pairs ≥45% — clauses route family collisions; no pair merges.
- house-style: description ≤50 words (AGENTS.md frontmatter contract).

## Dependencies
None (no blocked-by).

## Risks & Mitigation
- Trigger drift on 74 hand-edited descriptions → script preserves triggers byte-exact; diff audit in 3.5 greps each original trigger phrase.
- Semantic noise from boilerplate boundaries → per-category map is hand-worded before any write; CAD clauses intentionally land even though #733 folds members (they stay until #733 merges).
- worktree-pipeline anchor breakage → 2.1 survey before any move; stub carries cited anchors.

## Trace
- GATE e2df3e0 tier=full — build: build-registry.mjs --check green (registry = descriptions+generatedAt only); unit: test_skill_isolation 4 ok, init 46 ok, test_count_drift 7 ok, skill_profiles 8 ok; one-pass 79/79 YAML ok; citation drift 0; boundary scan 0; word-cap violations 0; trigger regressions 0; worktree-pipeline-skill 461 lines ≤ 600
- GATE 206620c tier=full — rebase re-gate (origin/dev 889f7c7; .gitignore union-resolved): build-registry --check green, registry in sync; isolation 4, init 46, count-drift 7, skill_profiles 8 (65 ok / 0 failed); one-pass 79/79; worktree-pipeline 461 lines
- GATE 620e79a tier=full — review-fix re-gate (red-CI round 1): restored code-principles opt-in key per #690 contract; iff rule accepts router pattern (sections in references/ routes); test_autoresearch_protocol 76 ok / 0 failed + isolation 4, init 46, count-drift 7, skill_profiles 8 — all green

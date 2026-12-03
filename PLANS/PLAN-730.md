# PLAN: opencode-skills-maintainer-skill — route decision tree + self-doctrine fixes

**Branch**: feat/730
**Issue**: https://github.com/darellchua2/civiltekk-skills/issues/730
**Base**: dev

## Acceptance Criteria
- [x] SKILL.md body carries a distinct first-match-wins route decision tree with explicit "not me" handoffs (install-assistant-skill, civiltekk-documentation-sync-skill)
- [x] Description frontmatter carries a "Not for X" boundary clause; all five trigger phrases preserved; ≤50 words
- [x] "What I do" reflects the full create + audit + generalize lifecycle (post-#722), not audit-only
- [x] Bloat check references only taxonomy names defined in `references/authoring-skill.md`; zero "Category A/B/E"-style orphan refs remain
- [x] Iteration Protocol no longer restates the Citation-drift audit rule; pointer + stuck-detection escalation only
- [x] Registry regenerated and committed with the frontmatter change; installer update reports `updated 1 · unchanged 112 · missing 0`

## Dependency & Consumer Map

| Node (file/module) | Depends on (must precede) | Consumers (who depends on this) | Change risk |
|---------------------|---------------------------|---------------------------------|-------------|
| `skills/opencode-skills-maintainer-skill/SKILL.md` | — | skill loader (all harnesses), `installer/build-registry.mjs` (extracts description), user-scope deployed copy | low |
| `installer/registry.json` | SKILL.md frontmatter (generated — regenerate, never hand-edit) | `installer/init.mjs` (--list/--describe/resolver/TUI), README category table | low |
| `LEARNINGS/anti-patterns/removed-taxonomy-table-orphans-inline-references.md` + `.gitignore` negation | — | memory-hygiene auto-inject, future sessions | none |

Note: registry.json is a generated artifact — the risk of consumer breakage is bounded by regenerating it in the same commit as the frontmatter change (done, ae80ef7) and by the installer suite.

## Implementation Phases

### Phase 1: doctrine fixes + decision tree (commit ae80ef7)
- [x] **1.1** Replace flat routes table with the Route decision tree (first match wins) including two not-me handoffs
    — **Why:** end users must see which route fires before reading body passes
    — **Done when:** tree section present at SKILL.md:31 with both handoffs
    — **Consumers affected:** skill loader sessions
- [x] **1.2** Add boundary clause to description frontmatter, triggers preserved
    — **Why:** skill's own bloat check flags descriptions without a "not for X" clause
    — **Done when:** description contains "Not for installing catalog entries … or syncing deploy docs"
    — **Consumers affected:** registry.json (regenerated in 1.6)
- [x] **1.3** Refresh stale audit-only "What I do" to the three-route lifecycle
    — **Why:** #722 added create + generalize routes; summary drifted
    — **Done when:** section names create/audit/generalize explicitly
    — **Consumers affected:** none
- [x] **1.4** Replace orphan Category A/B/E/C letters with authoring-skill.md named taxonomy
    — **Why:** letters were never defined in any commit (git -S archaeology); cross-reference did not resolve
    — **Done when:** zero "Category A/B/E" refs; named categories cited with pointer to references/authoring-skill.md
    — **Consumers affected:** future audits run by this skill
- [x] **1.5** Dedupe Citation-drift restatement in Iteration Protocol to a pointer
    — **Why:** verbatim rule duplication is the redundancy the skill's own token-cost pass flags
    — **Done when:** iteration block keeps only stuck-detection escalation + pointer
    — **Consumers affected:** AUTORESEARCH_PROTOCOL=1 sessions

### Phase 2: learning capture (commit 285b0f8)
- [x] **2.1** Write `LEARNINGS/anti-patterns/removed-taxonomy-table-orphans-inline-references.md` + `.gitignore` negation
    — **Why:** removed-table-orphaned-references is a reusable audit lesson discovered during archaeology
    — **Done when:** file exists, negation appended, standalone chore(learnings) commit
    — **Consumers affected:** future session memory recall

### Phase 3: verification gate (session work, memo in Trace)
- [x] **3.1** Run the skill's one-pass validation (YAML parse, name/dir match) on the touched skill
    — **Why:** frontmatter changed; contract must hold
    — **Done when:** "YAML ok" + "name/dir ok"
    — **Consumers affected:** registry build
- [x] **3.2** Regenerate registry via `node installer/build-registry.mjs` and commit with the source change
    — **Why:** generated artifact must never drift from frontmatter
    — **Done when:** registry.json diff contains only generatedAt + the new description
    — **Consumers affected:** installer/init.mjs, README table
- [x] **3.3** Scoped unit gate: bats suites for touched scope (test_skill_isolation, init, test_count_drift)
    — **Why:** installer + skill-contract behavior bounds the diff's blast radius
    — **Done when:** 57/57 green (4 + 46 + 7)
    — **Consumers affected:** installer consumers
- [x] **3.4** Propagate to user scope via `node installer/init.mjs update`
    — **Why:** deployed copies are artifacts; verify the update path end-to-end
    — **Done when:** "updated 1 · unchanged 112 · missing 0"
    — **Consumers affected:** user-scope sessions

## Technical Notes
- Letter taxonomy archaeology: `git log --all -S "Category A"` → introduced already-orphaned in e0a98f9 (2026-09-14); "Category D" never existed anywhere. Mapping derived from the exemption clause (`reference.md` sibling + ≤200 = Office/media) and elimination.
- Duplication matrix pre-check: no skill pair ≥ 30% — the boundary clause names the two colliding skills without body overlap.
- bats 1.14.0 cloned to /tmp/opencode/bats-core (not installed globally).

## Dependencies
None (no blocked-by).

## Risks & Mitigation
- Trigger-routing drift after description change → mitigated: all five trigger phrases preserved verbatim; registry regenerated in the same commit.
- Generated-registry drift → mitigated: build-registry re-run is part of the gate; init.bats (46 tests) exercises the installer against registry.json.

## Trace
- GATE 285b0f8 tier=full — build: build-registry.mjs green (agents=34, skills=79); unit: test_skill_isolation 4ok, init 46ok, test_count_drift 7ok; one-pass validation green (YAML ok, name/dir ok); 152 lines / 10 fences under own ceilings

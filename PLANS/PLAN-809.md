# PLAN: Routerize the three oversized SKILL.md bodies

**Branch**: feat/809
**Issue**: https://github.com/darellchua2/civiltekk-skills/issues/809
**Base**: dev

## Acceptance Criteria
- [x] uiux-review-skill: router ≤ 8192 chars; `## §N.` heading text preserved verbatim in phase files; subagent §2/§4 anchors resolve; weight line in PR body
- [x] frontend-design-skill: router ≤ 8192 chars; all 6 existing phrase pins pass UNCHANGED (Iteration Protocol section whole + exactly-once preamble + frontmatter metadata untouched); topic files carry WHEN+WHAT; weight line in PR body
- [x] ticketing-skill: body ≤ 12000 chars; every `^##`/`^###` heading byte-identical to pre-edit (frozen §-anchor interface); LABELS array + templates contract intact; weight line in PR body
- [x] Per-skill load-rule guard copies (test_load_rules pattern) green for all three skills; no preload instruction in any router
- [x] Full bats suite green; `build-registry.mjs --check` no drift; descriptions ≤50 words, triggers preserved, frontmatter otherwise unchanged; no roster change

## Dependency & Consumer Map

| Node (file/module) | Depends on (must precede) | Consumers (who depends on this) | Change risk |
|---------------------|---------------------------|---------------------------------|-------------|
| `skills/uiux-review-skill/SKILL.md` + new `references/phases/` | — | `agents/uiux-reviewer-subagent.md` — POINTER consumers: §2 (line 95, Playwright capture), §4 (line 116, finding schema), name-level 50/53/76/122 — `## §N.` headings are a frozen interface; deploy name-level: `skill-profiles.json`, `opencode.json`, `registry.json`, `presets/pack-frontend.json`; skills name-level: civiltekk-react-quality, accessibility-a11y, architecture-review (+sources.md), frontend-design, design-token-system; **0 phrase pins** (tests sweep verified) | high |
| `skills/frontend-design-skill/SKILL.md` + new `references/topics/` | — | PIN consumers (6, all classified ROUTER-RESIDENT at authoring time — no re-points): `test_default_behavior.bats:725-752` (gating preamble present + exactly-once + token-in-section-only) and `test_autoresearch_protocol.bats:451-466` (`^## Iteration Protocol (opt-in)` heading, frontmatter `protocol: autoresearch-opt-in`, iteration-safety citation); `agents/uiux-reviewer-subagent.md:53` (name-level); deploy name-level (profiles/opencode/registry/pack-frontend); skills name-level (react-quality, accessibility, uiux-review, design-token); **frozen: the Iteration Protocol section + frontmatter** | high |
| `skills/ticketing-skill/SKILL.md` | — | PIN consumers (10 prose labels, FROZEN): `tests/test_issue_template_byte_identity.bats:21-36` greps the Field-spec label substrings (Problem description, Steps to reproduce, Expected vs Actual, Environment, Logs / screenshots, References, Problem / use case, Proposed solution, Alternatives considered, Acceptance criteria) against SKILL.md — all live in the `### Create` Field-spec block (:84-94); §-ANCHOR consumers (headings frozen, byte-identical): `worktree-pipeline-skill/references/phases/2-5-ticket-setup.md` (§MCP Availability Guard, §Start) + `phases/10-pr-merge.md` (§Close) + SKILL.md (§31,136,168,216,226); `agents/pr-workflow-subagent.md:118,120` (§MCP, §Update/§Close) + `:119` (§Attribution — pre-existing drift, resolves to references/github.md, unaffected here, out of scope); `agents/repo-ops-specialist-subagent.md:136`; `skills/wayfinder-skill/SKILL.md:133`; `civiltekk-pr-workflow-skill/SKILL.md` + `references/create.md` + `references/merge.md:140,186`; `plan-execution-skill/SKILL.md` + `references/modes/{inline,update}.md`; `requirements-inline-skill`, `grilling-skill`, `gh-cli-setup-skill`, `semantic-release-convention-skill` (cited-not-redefined), `opencode-repo-setup-skill/references/{atlassian-caveats,rule-blocks,step-2-ask}.md`; deploy name-level (profiles/registry) | med |
| `tests/test_load_rules.bats` (pattern) | per-skill copies in 4.1 | CI | low |
| `installer/registry.json` | frontmatter unchanged | installer | low |

Pointer-only consumer class (NO re-point; § headings and step numbers frozen — per §6d item 9): all uiux §2/§4 anchors, all ticketing §-anchors, all name-level refs above survive via preserved headings + unchanged names.

## Implementation Phases

### Phase 1: uiux-review-skill (21140 → ≤8192 router + phase files)
- [x] **1.1** Split the `## §N.` sections into `references/phases/` files preserving each `## §N.` heading text verbatim (§1 Evidence-First incl. Gate Rule + QA Gate detail, §2 Playwright Capture incl. 5 steps, §3 13-Axis Rubric incl. axis subsections, §4+ finding schema / remaining sections per the file's own numbering); router keeps identity, the Gate Rule as a resident one-liner (hard constraint — evidence-first: no finding without evidence), and a §-keyed load table (review mode → file)
    — **Why:** §2/§4 are pointer-consumed by the deployed subagent (`agents/uiux-reviewer-subagent.md:95,116`) — heading text is the anchor; the Gate Rule gates every review and stays resident; rubric/capture/schema load per review phase.
    — **Done when:** every `^## §` heading from the pre-edit file appears verbatim in exactly one phase file (`git show HEAD:skills/uiux-review-skill/SKILL.md | grep '^## §'` vs the new tree); no preload instruction; `wc -c` router ≤ 8192 (fails on the unmodified tree at 21140).
    — **Consumers affected:** uiux-reviewer-subagent anchors; deploy name-level (untouched).
    — **Done:** all 6 `## §N.` headings verbatim, each in exactly one phase file, 0 left in the router (heading-set diff empty vs pre-edit); router 21140 → 3745 chars with Gate Rule one-liner + §-keyed WHAT/WHEN load table + identity; `pre-?load` grep 0; subagent §2/§4 anchors resolve via the table (name+§-number pointers, no re-point needed); files: `skills/uiux-review-skill/SKILL.md` + `references/phases/{1-evidence-first,2-playwright-capture,3-rubric-13-axis,4-finding-schema,5-severity-rubric,6-references}.md`; fixes: none
- [x] **1.2** Commit the uiux routerize as its own commit (footer `Refs: #809`, no closing keyword)
    — **Why:** per-skill separation — three routerizations in one PR stay reviewable and revertable independently.
    — **Done when:** `git show --stat HEAD` touches only `skills/uiux-review-skill/**`; full-suite spot: the suites that read uiux (isolation, profiles) stay green.
    — **Consumers affected:** CI.
    — **Done:** commit touches only `skills/uiux-review-skill/**`; scoped suites green (isolation, profiles, load-rules pilot, count-drift, portability, default-behavior, autoresearch-protocol — 0 not-ok); files: `PLANS/PLAN-809.md` rides; fixes: none

### Phase 2: frontend-design-skill (12746 → ≤8192 router + topic files)
- [x] **2.1** Split the 12 non-Iteration-Protocol `##` sections (13 total incl. IP) into `references/topics/*.md` clusters (grounding, anti-patterns, direction+aesthetics, steps+copy, self-review+verification, workflow context), each with a `Load when:` + WHAT header; router keeps identity, the **Iteration Protocol section whole and singular** (heading `## Iteration Protocol (opt-in)`, the exactly-once `DO NOT execute any of the following unless` preamble, the section-only evaluator token, the `autoresearch-skill/references/iteration-safety.md` citation), untouched frontmatter (`protocol: autoresearch-opt-in`), and a lookup-on-miss topic table
    — **Why:** all 6 existing pins classify router-resident (classified at authoring time per §6d item 8 — test_default_behavior.bats:725-752, test_autoresearch_protocol.bats:451-466); moving or duplicating the Iteration Protocol section would red them and split the opt-in gate.
    — **Done when:** the 6 pins pass with ZERO test-file edits (`bats tests/test_default_behavior.bats tests/test_autoresearch_protocol.bats` green); preamble count reads exactly 1; topic files each carry `Load when:` + WHAT; router ≤ 8192 (fails on the unmodified tree at 12746).
    — **Consumers affected:** uiux-reviewer-subagent:53 (name-level, untouched); CI.
    — **Done:** 11 sections moved into 6 topic clusters (What-I-do identity stays router-resident); router 12746 → 3762 chars; all 6 pins green with zero test-file edits (ok 70-72, ok 142-144); preamble count 1; IP section byte-identical (sed-range diff empty vs pre-edit) and still the final `##` section; frontmatter byte-identical (`protocol: autoresearch-opt-in` untouched); 6 topic files each carry `Load when:` + WHAT in the first 12 lines; Technology Notes + Common Issues ride the workflow-context cluster (stack routing + troubleshooting); files: `skills/frontend-design-skill/SKILL.md` + `references/topics/{grounding,anti-patterns,direction-aesthetics,steps-copy,self-review-verification,workflow-context}.md`; fixes: none
- [x] **2.2** Commit the frontend routerize as its own commit (footer `Refs: #809`)
    — **Why:** per-skill separation.
    — **Done when:** `git show --stat HEAD` touches only `skills/frontend-design-skill/**`.
    — **Consumers affected:** CI.
    — **Done:** commit touches only `skills/frontend-design-skill/**` (+ this PLAN); scoped suites green (0 not-ok); files: `PLANS/PLAN-809.md` rides; fixes: none

### Phase 3: ticketing-skill (12238 → ≤12000, trim-only)
- [x] **3.1** Prose-only redundancy trim toward ≤ 12000 chars: cut restated explanations and duplicated why-lines (known redundant pairs: the duplicate default-tracker statement at :20-21 vs :52-53; "never block the calling workflow" ×3 at :148-149/:162-163/:208-209); **every `^##`/`^###` heading byte-identical**; the `### Create` Field-spec label list is FROZEN PROSE — all 10 labels pinned by `tests/test_issue_template_byte_identity.bats` must remain verbatim substrings; LABELS array, templates contract, vocab tables, §Lifecycle op mechanics, §MCP Availability Guard canonical text — all intact
    — **Why:** the ticket's proposed solution said "move remaining inline mechanics", but re-validation on the fresh base shows the overage is 238 chars and the §Lifecycle ops are §-anchored contract content consumed by the pipeline (phases/2-5, phases/10) and four other skills — moving them dangles the anchors; trim meets the ≤12000 AC without that risk. Supersedes the proposed-solution detail; the AC governs. The label freeze closes the Step-7 Major: the heading freeze does not protect prose pins.
    — **Done when:** `wc -c` ≤ 12000 (fails on the unmodified tree at 12238); the heading set diffs EMPTY against `git show HEAD:skills/ticketing-skill/SKILL.md`; all 10 Field-spec labels grep green in SKILL.md (fails if any is trimmed — the unmodified tree carries them); §-anchor greps still hit (`Canonical policy home`, `Start (execution begins)`, `Close (post-merge)`).
    — **Consumers affected:** every §-anchor + pin consumer in the map (labels preserved by construction).
    — **Done:** 12238 → 11845 chars (155 headroom for the phase-4 row prefixes): 4 trims — the What-I-do boundary paragraph (canonical home `## Boundaries`), the Platform Detection default-tracker restatement (canonical: What-I-do :20-21), the Start never-block paragraph and the Update never-block tail (canonical: §MCP Availability Guard, normalized count now exactly 1); headings diff EMPTY vs pre-edit; all 10 labels present; 3 anchor greps hit; `test_issue_template_byte_identity.bats` green untouched; consequential pointer fix in `references/phases/update.md` (its header cited §Update as never-block home — now points at the canonical §MCP Availability Guard); the Step-9-queued sweep `grep -rn "SKILL.md" tests/` ran — only the byte-identity test reads ticketing SKILL.md prose, no other test pins it; files: `skills/ticketing-skill/SKILL.md`, `skills/ticketing-skill/references/phases/update.md`; fixes: none
- [x] **3.2** Commit the ticketing trim (footer `Refs: #809`)
    — **Why:** per-skill separation.
    — **Done when:** `git show --stat HEAD` touches only `skills/ticketing-skill/**`.
    — **Consumers affected:** CI.
    — **Done:** commit touches only `skills/ticketing-skill/**` (+ this PLAN); scoped suites green (0 not-ok); files: `PLANS/PLAN-809.md` rides; fixes: none

### Phase 4: Guards + verification
- [x] **4.1** Add per-skill load-rule guard copies (`test_load_rules_<skill>.bats` pattern from the pilot's `tests/test_load_rules.bats`): every `references/` file named by the skill's router table row, WHEN+WHAT present, no preload instruction, committed orphan-file negative fixture — for uiux-review-skill, frontend-design-skill, and ticketing-skill (ticketing's 5 pre-existing refs must be table-named; they are, and the guard makes it mechanical)
    — **Why:** the pilot's guard is per-skill by design (review NOTE); each routerization inherits the mechanical enforcement of generalize.md's orphan/preload anti-patterns.
    — **Done when:** the 3 new guard files pass on the post-split tree; each guard's orphan fixture demonstrated red pre-fix (fails on a tree lacking the router rows — pre-Phase-1/2 state).
    — **Consumers affected:** CI; future routerizations of these skills.
    — **Done:** `tests/test_load_rules_{uiux_review_skill,frontend_design_skill,ticketing_skill}.bats` added — vendored pilot function (byte-identical body, per-skill copies per the house model), 3 tests each: rowed-with-WHEN+WHAT, load-table-not-preload-monolith (row-table grep + `pre-?load` negative), mktemp orphan/clause/header fixture proof; 9/9 green on the post-split tree; RED demonstrated pre-fix: old uiux/frontend routers report `orphan side file (no load-table row)` per new side file, old ticketing router reports `row missing WHAT/WHEN clause` per ref; ticketing conformance riding this commit — SKILL.md table rows gain WHEN:/WHAT: clauses (11905 chars, still ≤ 12000) and the 5 side-file headers convert `Load rule:` → `Load when:` + `WHAT:` (contract-conformant, prose preserved); files: `tests/test_load_rules_*.bats` ×3, `skills/ticketing-skill/SKILL.md`, `skills/ticketing-skill/references/{github,jira}.md`, `skills/ticketing-skill/references/phases/{create,update,close}.md`; fixes: none
- [x] **4.2** Verify: full bats suite green; `node installer/build-registry.mjs --check` no drift; derive the three weight lines (before → after chars/tokens + description word counts) for the PR body sections
    — **Why:** the exit gate (full) plus the ticket's per-skill AC evidence.
    — **Done when:** suite exits 0; registry check passes; weight lines recorded for uiux (21140→), frontend (12746→), ticketing (12238→) in the PR body draft.
    — **Consumers affected:** PR reviewers; the generalize.md promotion candidate (second-repo evidence rule).
    — **Done:** full `bats tests/` exit=0 (895 ok / 0 not-ok; baseline was 886 — the 9 new guard tests account for the delta); `build-registry.mjs --check` green (agents=34, skills=79, no drift); Technical-Notes sweep `grep -rn "SKILL.md" tests/` result for Step-9 triage: 253 refs repo-wide; ticketing SKILL.md read by 3 test files only (byte-identity — green untouched; the new guard; installer-versions — operates on released TAG copies, no prose pins); weight lines recorded below; files: none (verification + this PLAN); fixes: none

## PR body weight lines (Step 10a assembles into the PR body sections)

- uiux-review-skill: 21140 → 3745 router chars (~936 tokens) + 6 phase files (20201 chars, ~5050 tokens); description 17 words (unchanged, ≤50)
- frontend-design-skill: 12746 → 3762 router chars (~940 tokens) + 6 topic files (12181 chars, ~3045 tokens); description 19 words (unchanged, ≤50)
- ticketing-skill: 12238 → 11905 chars (~2976 tokens), trim-only, no side files added; description 37 words (unchanged, ≤50)

## Technical Notes
- Pipeline model holds: one ticket → one PR (#809). Per-skill separation lives in the three per-skill commits + PR body sections; the ticket's "Guards green per PR" AC maps to "per-skill commit + the PR's single CI run".
- Worktree `/home/silentx/VSCODE/worktrees/809`, branch `feat/809` from origin/dev @ `2d0916aa` (includes the merged pilot — the load-rule guard pattern and §6d items 8-9 are on base). CodeGraph soft-skipped (unignored, rg/grep fallback).
- The pilot's guard NOTE ("per-skill guard copies for #809") is honored in 4.1.
- Plan-review adoption (2026-12-22, round 2): ticketing map gains the byte-identity pin consumer + 4 §-anchor consumers (Major + Minor applied); frontend factual slips corrected (12 non-IP sections; pin range :725-752). Requirements Gap closed with the reviewer's recommended answer (Field-spec labels = frozen prose, in 3.1's Done-when); relay rounds used: 0/2. Capture candidate (sweep `grep -rn "SKILL.md" tests/` before any prose trim) queued for Step 9 triage.
- uiux §-numbering beyond §4: derive from the file's own heading list at execution time (§1-§N per its current structure); the Done-when greps the pre-edit heading set, so no recall is involved.
- No commitlint in this repo: footer rule + no-closing-keyword rule only. `Closes #809` lives ONLY in the PR body (10a).

## Dependencies
- blocked-by #808 — RESOLVED (PR #810 merged, squash `2d0916aa`): this ticket released at the merge notification and runs second in the epic.
- In-run: none earlier (first implementable this run).

## Risks & Mitigation
- uiux §-heading drift breaks subagent anchors → Done-when greps the pre-edit heading set verbatim per phase file; the router table also names each § file.
- frontend pins straddle a moved section → classification executed at authoring time (all 6 router-resident); the exactly-once preamble is itself a no-duplication guard.
- ticketing trim clips an anchored section → heading-set empty-diff Done-when makes any heading change fail the step.
- Router budgets (8192 × 2) → per-step `wc -c` Done-whens catch overruns before commit; Iteration Protocol and Gate Rule are the pre-budgeted resident blocks.

## Trace

Append-only run-level audit trail (grilling-skill §PLAN emission). GATE memos
per phase; the concrete exit-gate SHA is relayed to the pipeline in the Step-8
return (a commit cannot name itself; Step 9's commit finalizes the line).

GATE (phase-1 tree) tier=light lint=n.a typecheck=n.a build=n.a unit=t e2e=n.a — uiux routerize: heading-set diff empty + exactly-once + `pre-?load` grep 0 + `wc -c` 3745 ≤ 8192 + scoped suites 0 not-ok (isolation, profiles, load-rules pilot, count-drift, portability, default-behavior, autoresearch-protocol)
GATE (phase-2 tree) tier=light lint=n.a typecheck=n.a build=n.a unit=t e2e=n.a — frontend routerize: 6 pins green zero-edit + preamble exactly-once + IP section byte-identical + frontmatter byte-identical + `wc -c` 3762 ≤ 8192 + scoped suites 0 not-ok
GATE (phase-3 tree) tier=light lint=n.a typecheck=n.a build=n.a unit=t e2e=n.a — ticketing trim: `wc -c` 11845 ≤ 12000 + heading-set diff EMPTY + 10/10 labels + 3 anchor greps + never-block normalized count 1 + template byte-identity suite green untouched + scoped suites 0 not-ok
GATE (final tree, this commit) tier=full lint=n.a typecheck=n.a build=t unit=t e2e=n.a — ticket exit gate: `node installer/build-registry.mjs --check` green (agents=34, skills=79, no drift) + full `bats tests/` exit=0, 895 ok / 0 not-ok (baseline 886 + 9 new guard tests); red pre-fix demonstration for each guard recorded in 4.1's Done line. The concrete short-SHA of this final implementation commit is relayed in the Step-8 return (a commit cannot name itself); Step 9's commit finalizes the memo line.
GATE f5424345 tier=full lint=n.a typecheck=n.a build=t unit=t e2e=n.a — Step-9 re-gate after fixes (duplicated-note drop + PLAN memo fix; tree f5424345): build-registry --check green (34 agents, 79 skills, no drift) + full bats 895 ok / 0 not ok — the final implementation SHA this memo names is f5424345 (phase commits dc6e99da/bd0123d8/75b0a850/22bc71d4 + fix f5424345)
Capture (Step 9 triage): 2 new + 1 queued — trim-only supersession + prose-trim sweep to docs/decisions.md (2026-12-22 entries); heading-pin promotion condition MET, generalize.md promotion pending its next touch (recorded in the entry's consequences). Requirements Gaps: 2 closed with reviewer-recommended answers (weight lines → 10a PR body; zero-re-points inventory = the consumer map), relay rounds 0/2.

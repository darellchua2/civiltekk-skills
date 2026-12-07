# PLAN: worktree-pipeline four guards from the IFC federation run

**Branch**: feat/770
**Issue**: https://github.com/darellchua2/civiltekk-skills/issues/770
**Base**: dev

## Acceptance Criteria

- [x] **AC1** Each of the four rules appears at the step where it applies, with a one-line why.
- [x] **AC2** The 6e snippet works when `docs/brd/` and `docs/srs/` are absent. The repo does not execute skill snippets (bats pins phrases only — `tests/test_v2_pipeline_contract.bats:123-131`), so per the ticket this is a recorded manual run in a throwaway git repo under `/tmp/opencode/770/`, recorded in `## Trace`.
- [x] **AC3** No plain `gh issue view N` remains in the skill (grep).
- [x] **AC4** Release per the repo's convention: conventional commits feed semantic-release (`.releaserc.json`); report the bump and label in the Return.

## Step 5 re-validation deltas (2026-12-07, worktree at 49d22ed7)

- Ticket's 6e location "`SKILL.md` / `references/plan-authoring.md`": on this base the §PLAN Authoring content lives inline in `skills/worktree-pipeline-skill/SKILL.md` only (652 lines). The `references/plan-authoring.md` split belongs to open PR #738 — not pre-applied here.
- The plain-fetch site is broader than the ticket text: `gh issue view` appears at SKILL.md:63 (Step 1 tracker form) and SKILL.md:152-154 (Step 3, wrapped across lines). All need `--json` for AC3's grep to hold.
- Rebase-resume sites confirmed: SKILL.md:130-133 (Step 1 blocked-by), 149-151 (Step 2 resume), 292-294 (10a overlap), 589-591 (6f).
- 6d atomicity self-check: SKILL.md:546-560. 6e snippet: SKILL.md:562-568 (`git add` line at 565).
- Phrase pins that must survive: `tests/test_v2_pipeline_contract.bats:108-115` ("plan-execution-skill --inline" ≥1, "resolved per arm" ≥1) and `:123-131` ("fails on the unmodified tree" ≥2, "committed negative fixture" ≥2); `tests/test_tiered_gating.bats:139-158` ("ticket exit gate", "Re-gate after review fixes", "GATE <short-sha> tier=full", "never satisfies this citation", "Step 9 code review", "(unconditional) backstops").
- Frontmatter untouched → no registry regen needed (still run `build-registry.mjs --check`).

## Dependency & Consumer Map

| Node (file/module) | Depends on (must precede) | Consumers (who depends on this) | Change risk |
|---------------------|---------------------------|---------------------------------|-------------|
| `skills/worktree-pipeline-skill/SKILL.md` | ticket ACs; phrase pins enumerated above | `tests/test_v2_pipeline_contract.bats`, `tests/test_tiered_gating.bats` (phrase pins); `installer/registry.json` (frontmatter mirror — untouched); `deploy/opencode.json` command templates (prose-parallel, untouched); every pipeline run (agents) | med |
| `/tmp/opencode/770/` fixture repo | Phase 1 | none (throwaway; proves 6e/6f snippets) | low |
| `PLANS/PLAN-770.md` | this PLAN authoring | Step 8 executor; Step 9 reviewer | low |

Out of scope (touched by the same ticket text but excluded): `skills/ticketing-skill/references/github.md` (its own `gh issue view` guidance — separate file, not this ticket's target), `deploy/opencode.json:457` (preview template names `gh issue view` as a read-only tool listing, not a fetch command — AC3's grep is "in the skill").

## Implementation Phases

### Canonical step format
- [ ] **N.M** <single atomic action — verb + target + outcome>
    — **Why:** <what this unblocks / why it must precede others>
    — **Done when:** <objective, checkable completion signal>
    — **Consumers affected:** <who depends on this; none if N/A>

### Phase 1: Prove the 6e replacement and the rebase sweep in a throwaway repo

- [x] **1.1** Build the fixture: a throwaway git repo at `/tmp/opencode/770/fixture` with `PLANS/PLAN-x.md` committed-empty tree (PLAN file present but untracked is the 6e precondition), and no `docs/brd/`, no `docs/srs/`.
    — **Why:** AC2 requires the proof in the exact state that broke #888 — doc folders absent.
    — **Done when:** repo exists, PLAN file untracked, `docs/brd` and `docs/srs` absent.
    — **Consumers affected:** steps 1.2-1.5 and the Trace record.
    — **Done:** fixture at /tmp/opencode/770/fixture; PLAN-42.md untracked, docs/brd+docs/srs absent; files: /tmp/opencode/770/proof.sh; fixes: none
- [x] **1.2** Run the OLD 6e snippet (`git add "PLANS/PLAN-${KEY}.md" docs/brd/ docs/srs/ 2>/dev/null; git commit …`) in the fixture and record its failure modes (exit codes, staged set).
    — **Why:** the check that can fail — the bug must reproduce on the unmodified snippet before the replacement is trusted.
    — **Done when:** old snippet exits non-zero, stages nothing, PLAN still untracked (failure recorded in Trace).
    — **Consumers affected:** step 2.1 (the replacement's justification evidence).
    — **Done:** old snippet failed exactly as #888 — git add exit 128, staged [], commit exit 1, PLAN still untracked; files: /tmp/opencode/770/proof.log; fixes: none
- [x] **1.3** Run the NEW 6e snippet in the same fixture state and record success.
    — **Why:** AC2 — the replacement must stage only existing paths and still commit the PLAN.
    — **Done when:** exit 0; commit contains exactly the PLAN; nothing from docs/ staged.
    — **Consumers affected:** step 2.1.
    — **Done:** new snippet exit 0; commit carries exactly PLANS/PLAN-42.md; files: /tmp/opencode/770/proof.log; fixes: none
- [x] **1.4** Run the NEW snippet with the PLAN itself absent and record the loud failure.
    — **Why:** the ticket requires failing loudly when the PLAN was not staged.
    — **Done when:** exit 1 with the stderr line naming the PLAN path.
    — **Consumers affected:** step 2.1.
    — **Done:** exit 1 + stderr `ERROR: PLANS/PLAN-42.md was not staged - refusing to commit without the PLAN`; files: /tmp/opencode/770/proof.log; fixes: none
- [x] **1.5** Verify the rebase-sweep one-liner in the fixture: a commit containing conflict markers is reported; a clean branch prints nothing.
    — **Why:** step 2.3 adds a command to the skill text — it must work as written before it ships.
    — **Done when:** sweep greps the marker commit on a dirty fixture; empty output on a clean one (both recorded in Trace).
    — **Consumers affected:** step 2.3.
    — **Done:** sweep printed 3 marker hits on the dirty branch (exit 0), no output + exit 1 (zero matches) on the clean one; `git diff --check` verified separately on a true unmerged state (exit 2, 3 `leftover conflict marker` lines) and shown NOT to flag merely-staged markers — the grep form covers those; files: /tmp/opencode/770/proof.log; fixes: none

### Phase 2: Edit skills/worktree-pipeline-skill/SKILL.md — the four guards

- [x] **2.1** Replace the 6e bash block (SKILL.md:564-568) with the existence-checked staging + loud PLAN-not-staged failure, with the one-line why in prose above it.
    — **Why:** rule 1 — `git add` rejects the whole pathspec list when any path is missing, so the old snippet staged nothing and the PLAN was never pushed (#888).
    — **Done when:** new snippet in place; proofs 1.3/1.4 match its behavior; the old `2>/dev/null` form no longer appears in the skill.
    — **Consumers affected:** every pipeline run's Step 6e; phrase pins untouched by this hunk.
    — **Done:** 6e bash block replaced with existence-checked staging + loud PLAN-not-staged failure, why line cites #888; old `2>/dev/null` form gone from the skill; files: skills/worktree-pipeline-skill/SKILL.md; fixes: none
- [x] **2.2** Rewrite the Step 3 fetch (SKILL.md:152-158) and the Step 1 tracker form (SKILL.md:63) to `gh issue view N --json title,body` (keeping `-R` where the repo is already scoped), with the one-line why (plain form dies on the sunset `projectCards` GraphQL field).
    — **Why:** rule 2 — the plain form fails at runtime since the Projects classic sunset.
    — **Done when:** `grep -n "gh issue view" skills/worktree-pipeline-skill/SKILL.md` shows only `--json` forms (AC3); this grep fails on the unmodified tree (hits at :63 and :154 lack `--json`).
    — **Consumers affected:** every pipeline run's ticket fetch; phrase pins untouched.
    — **Done:** Step 3 (SKILL.md:155-163) and Step 1 tracker form (SKILL.md:63) fetch with `--json title,body`, why names the sunset projectCards field; AC3 grep shows only --json forms; files: skills/worktree-pipeline-skill/SKILL.md; fixes: none
- [x] **2.3** Add the `## Rebase conflict rule (resume / 6f / 10a holds)` section (resolver under `set -e`; marker-check before `git add` + `git rebase --continue` via `git diff --check` or a marker grep; post-rebase sweep over `origin/<base>..HEAD` must print nothing — sweep proven in 1.5) and reference it with a one-line pointer at all four resume sites (SKILL.md:130-133, 149-151, 292-294, 589-591), each carrying the why (engine #1855: a resolver that failed silently staged markers into one commit).
    — **Why:** rule 3 — the same rule applies at four sites; one definition + four pointers keeps the text consistent.
    — **Done when:** all four sites reference the section; the section's sweep command matches the 1.5-proven form; a grep for the section header finds exactly one definition.
    — **Consumers affected:** every pipeline run's resume/hold path; phrase pins untouched.
    — **Done:** `## Rebase conflict rule (resume / 6f / 10a holds)` section added (SKILL.md:394-414) with the #1855 why; one-line pointers at all four sites (SKILL.md:133-134, 151-152, 298, 639); sweep form = proven 1.5 form; files: skills/worktree-pipeline-skill/SKILL.md; fixes: none
- [x] **2.4** Add 6d item 5 (SKILL.md:546-560): every count and `file:line` citation in the PLAN must be re-derived from the worktree at authoring time (`rg -c` / `grep -n`), never copied or recalled, with the why (engine #1923: two recalled citations survived authoring, caught only by review).
    — **Why:** rule 4 — authoring-time verification catches citation drift before review.
    — **Done when:** 6d lists the citation check as item 5 with the tools named; this fails on the unmodified tree (no item 5 exists).
    — **Consumers affected:** every future PLAN authored through this skill.
    — **Done:** 6d item 5 added (SKILL.md:589-595): citations re-derived at authoring time via rg -c / grep -n, why cites engine #1923; files: skills/worktree-pipeline-skill/SKILL.md; fixes: none
- [x] **2.5** Self-verify the edited file: the four rules present with their whys (AC1), AC3 grep clean, phrase pins intact (run the pin greps from `tests/test_v2_pipeline_contract.bats:108-131` and `tests/test_tiered_gating.bats:139-158` by hand), frontmatter byte-identical.
    — **Why:** the phrase pins are this change's consumers — prove them green before the commit, not after CI.
    — **Done when:** every pin grep returns its required count; `git diff` shows no frontmatter hunk; evidence in Trace.
    — **Consumers affected:** Phase 3 gate (fewer surprises).
    — **Done:** AC3 grep clean (3/3 --json); phrase pins green — --inline=1, resolved-per-arm=1, fails-on-unmodified=2, negative-fixture=2, tiered-gating flattened greps all t (incl. ticket-exit-gate wrap case); frontmatter untouched (first diff hunk at :60); files: skills/worktree-pipeline-skill/SKILL.md; fixes: none
- [x] **2.6** Commit the file (PLAN ticks ride this commit): `feat(skills): worktree-pipeline four guards from the IFC run (#770)` — `feat` because the skill's behavior contract changes (minor bump per `.releaserc.json` releaseRules).
    — **Why:** atomic phase commit; conventional type drives the semantic-release bump.
    — **Done when:** commit exists on `feat/770` containing only `skills/worktree-pipeline-skill/SKILL.md` + this PLAN's tick updates.
    — **Consumers affected:** Step 9 review range; release bump.
    — **Done:** commit ce3c4074 on feat/770 carrying SKILL.md + PLAN ticks/Done lines; message `feat(skills): worktree-pipeline four guards from the IFC run (#770)`; files: skills/worktree-pipeline-skill/SKILL.md, PLANS/PLAN-770.md; fixes: none

### Phase 3: Verification gate (exit tier = full) + PLAN memo

- [x] **3.1** Run the CI-equivalent checks from `.github/workflows/release.yml` (test job), each in a script recording exit codes: `node installer/build-registry.mjs --check`; `node --check installer/init.mjs installer/source.mjs installer/build-site.mjs`; `jq . package.json`; `npm pack --dry-run` tarball guard; `git submodule update --init tests/lib/bats-core` then `bats tests/` (safe locally since #767/#769: `tests/setup_suite.bash` stubs `opencode` and exports `OPENCODE_SETUP_RESTART=never`, failing the suite on any `service` call); `git diff --check`.
    — **Why:** "never push red code" — every CI check proven locally on the gated tree.
    — **Done when:** all exit 0, recorded in Trace; the suite's teardown reports no guard violation.
    — **Consumers affected:** hosted CI (must find the same green).
    — **Done:** all six checks exit 0 on the ce3c4074 tree (script /tmp/opencode/770/gate-full.sh, log gate-full.log): registry drift 0; node --check ×3; jq package.json; tarball guard t (pipe-free greps — see Phase 1b note); git diff --check origin/dev...HEAD clean; full bats suite 807/807, no SUITE GUARD VIOLATION; files: /tmp/opencode/770/gate-full.log; fixes: none
- [x] **3.2** Append the gate memo `GATE <short-sha> tier=full …` (real sha of the Phase 2 commit) to `## Trace`, tick PLAN boxes, commit as `docs(plan): gate memo for #770`.
    — **Why:** the memo is the Step 10a citation anchor; docs-only commit needs no re-gate.
    — **Done when:** Trace carries the memo naming the Phase 2 sha; docs-only diff.
    — **Consumers affected:** Step 9 re-gate rule; PR body.
    — **Done:** memos below name ce3c4074; this commit is docs-only (PLAN + ticks); files: PLANS/PLAN-770.md; fixes: none

### Phase 4: Code review (Step 9) and push

- [x] **4.1** Run `code-review-inline-skill` over `git diff origin/dev...feat/770`; fix every Major or worse (Minor by judgment).
    — **Why:** Step 9 is the unconditional backstop.
    — **Done when:** review returns no open Critical/Major findings; fixes (if any) committed.
    — **Consumers affected:** release notes (fix commits ride the same PR).
    — **Done:** inline review over origin/dev...feat/770 (2 files); checklist resolved from ~/.config/opencode/agents/code-review-subagent.md; direct-caller coverage complete (pins green via hand-greps + bats runs; registry mirror + deploy templates untouched); findings 0 Critical / 0 Major / 2 Minor — Minor 1 (double space in the 6e if-chain, SKILL.md:604) FIXED in commit c989cd1f, Minor 2 (one ~95-char line at SKILL.md:65, matches file practice) noted without action; Requirements Gaps: []; Capture candidates: 0; files: skills/worktree-pipeline-skill/SKILL.md; fixes: 1
- [x] **4.2** Re-gate after any review fix (full tier, memo appended for the new sha), then push `feat/770` (rebase onto `origin/dev` first if it moved, `--force-with-lease`).
    — **Why:** the final pushed SHA must carry a green `tier=full` memo.
    — **Done when:** `origin/feat/770` = local HEAD; Trace's last memo names the pushed sha.
    — **Consumers affected:** PR creation (out of this subagent's scope — orchestrator opens the PR).

## Technical Notes

- New 6e snippet (draft, to be proven in Phase 1):

```bash
set -e   # one failed check stops the chain — no silent partial staging
plan="PLANS/PLAN-${KEY}.md"
if [ -e "$plan" ];  then git add -- "$plan"; fi
if [ -d docs/brd ]; then git add -- docs/brd/; fi
if [ -d docs/srs ]; then git add -- docs/srs/; fi
if git diff --cached --quiet -- "$plan"; then
    echo "ERROR: $plan was not staged - refusing to commit without the PLAN" >&2
    exit 1
fi
git commit -m "docs(plan): add PLAN-${KEY}.md for ${TICKET_ID}"
git push -u origin "feat/${KEY}"
```

- Rebase sweep (draft, proven in 1.5): `git grep -nE '^(<{7}|={7}|>{7})' $(git rev-list "origin/<base>..HEAD")` — empty output required.
- Wording stays consistent with open PR #738's intent (same file) but follows this repo's own style on this base; no frontmatter change, no unrelated edits; `deploy/opencode.json` command templates are prose-parallel and stay untouched.
- Machine safety: the bats suite is safe locally at this base (#767/#769 guard: recording stub + `OPENCODE_SETUP_RESTART=never` + teardown failure on `service`); all tests sandbox `HOME` per test (`tests/agents_target.bats:11-13` and siblings).

## Dependencies

- None blocked-by. Sibling ticket betekk/betekk-skills#121 (same four fixes, betekk-worktree-pipeline-skill) is filed separately — not this branch's scope.

## Risks & Mitigation

- Phrase pins break (med): pins enumerated at authoring time (Step 5 deltas); step 2.5 re-runs them by hand before committing.
- PR #738 merge conflict (low): it restructures the same file; conflict resolution is the orchestrator's merge-time concern; this branch follows this repo's style on the current base.
- `git grep` sweep portability (low): POSIX grep via git grep; proven in the fixture before shipping.

## Trace

- Step 5: re-validated the ticket against the worktree at 49d22ed7 — deltas recorded above (single-file skill on this base; three `gh issue view` sites, not two; all four rebase sites confirmed).
- Step 7: requirements gate SKIP — 4 ACs, each with a verifiable predicate, ≥1 reviewer selected. Reviewers: architecture review SELECTED (Consumer Map has cross-module consumers — the phrase-pin test files), run inline per reviewer-baseline-skill + architecture-review-skill (PLAN route): §6 atomicity 15/15 steps well-formed, §5 all named consumers inspected (pins enumerated, registry mirror + deploy templates untouched). Findings: 0 Critical, 0 Major, 1 Minor (sweep `$(git rev-list …)` empty-range edge — folded into the section's "must print nothing" wording). Requirements Gaps: none. Capture candidates: 0. UI/UX: not selected (no frontend signal).
- Phase 1 (1.1-1.5): all five proofs green — old snippet reproduces #888 (git add exit 128, staged [], commit exit 1); new snippet commits the PLAN (exit 0, PLAN-only) and fails loudly without it (exit 1 + ERROR line); sweep detects markers (3 hits) and passes clean (no output, exit 1 = zero matches); `git diff --check` verified on a true unmerged state (exit 2, 3 warnings) and shown not to flag merely-staged markers (grep covers those). Commands + full output: /tmp/opencode/770/proof.sh, /tmp/opencode/770/proof.log.
- Phase 1b (sibling betekk-skills#121 review note): the shipped 6e check is the prescribed pipe-free form (`git diff --cached --quiet` — no `name-only | grep -q` under pipefail); four cases proven green — A both folders absent (exit 0, PLAN-only commit), B docs/brd with 50 files + docs/srs absent (exit 0, PLAN + all 50 staged), C PLAN missing (exit 1 + ERROR line), D PLAN unchanged since last commit (re-run aborts exit 1, no duplicate commit). The gate script's own tarball guard demonstrated the exact SIGPIPE hazard the note warns about (`echo "$tarball" | grep -q` returned 141 with all patterns matching) and was fixed to file greps. Scripts: /tmp/opencode/770/proof1b.sh, proof1b.log.
- Phase 2 (2.1-2.5): light gate green — lint: `git diff --check` clean; typecheck n.a. (markdown only); affected tests: `bats tests/test_v2_pipeline_contract.bats` (13 ok), `bats tests/test_tiered_gating.bats` (23 ok), `bats tests/test_portability.bats` (5 ok), vendored bats-core at tests/lib/bats-core@d9faff0d; memo line appended at 3.2 with the phase sha.
- GATE ce3c4074 tier=full lint=t typecheck=n.a build=t unit=t e2e=n.a — full exit gate on the ce3c4074 tree: registry drift 0; node --check installer/{init,source,build-site}.mjs green; jq package.json green; npm pack tarball carries skills/ agents/ installer/ (pipe-free greps); git diff --check origin/dev...HEAD clean; full bats suite 807/807 green (vendored bats-core@d9faff0d), teardown reported no #767 SUITE GUARD VIOLATION. Log: /tmp/opencode/770/gate-full.log. Whitespace check re-runs on the final pushed head after the last docs commit (sibling note 2).
- Step 9: code review (inline, checklist resolved) over origin/dev...feat/770 — 0 Critical / 0 Major / 2 Minor; Minor 1 fixed (c989cd1f, stray double space in the 6e snippet), Minor 2 noted (long line, file-consistent). Direct-caller coverage complete; PLAN atomicity not checked here (arch review owned it at Step 7). Capture candidates: 0.
- GATE c989cd1f tier=full lint=t typecheck=n.a build=t unit=t e2e=n.a — full re-gate on the review-fix tree: registry drift 0; mjs lint green; package.json green; tarball guards t; git diff --check clean; full bats suite 807/807 green, no #767 guard violation. Log: /tmp/opencode/770/gate-full.log (second run).

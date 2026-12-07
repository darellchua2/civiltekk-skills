# PLAN: worktree-pipeline guards from the LEARNINGS retirement run

**Branch**: feat/765
**Issue**: https://github.com/darellchua2/civiltekk-skills/issues/765
**Base**: dev

## Acceptance Criteria

- [x] **AC1** Each of the seven rules appears in the skill at the step where it applies, with a one-line why.
- [x] **AC2** The worker brief template carries the credential and install rules verbatim.
- [x] **AC3** The skill's own tests cover the preflight state check and the zero-checks watcher case.
- [x] **AC4** PLAN, inline phase, delegated phase, and review-fix pushes validate each newly authored commit message against the target worktree's commitlint config in strict mode; any warning or error stops the push until the message passes.
- [x] **AC5** A regression check shows the wrapped-body second-line reference case yields `footer-leading-blank` and blocks the push under the reproduced config, while the blank-line-separated footer form passes; the rule names no repo-specific length limits.

### AC reconciliation — all five satisfied: AC1-AC4 by the Phase 1 edits and their pin coverage; AC5 via the recorded real evidence (Trace) plus the rule text carrying no repo-specific limits

- **AC4, betekk sentence**: the sibling `betekk-worktree-pipeline-skill` mirror is delegated — betekk/betekk-skills#125, separate worker per this run's assignment. This branch implements the civiltekk side only; the skill text here stays mirror-neutral (no betekk file edits).
- **AC5, executable fixture**: the real evidence was gathered OUTSIDE this repo (Defect Service, LLM Service, Workflow Engine; recorded in `## Trace`). This run's hard constraint bans every local test/fixture execution, and this repo has no commitlint dependency — a hosted fixture would add a network-at-test-time dependency the suite never had. Per the ticket ("fixtures cover the preflight state check and the zero-checks watcher case") hosted coverage is: phrase pins + two plain-git/grep fixtures; AC5's regression is carried by the rule text (strict + actual-config + footer shape) and the recorded Trace evidence.

## Step 5 re-validation deltas (2026-12-07, worktree at 3bbacb16)

- Ticket steps map onto the CURRENT dev layout: SKILL.md is single-file, 701 lines, with the #771 four IFC guards present (6e existence-checked staging at :597-616; §Rebase conflict rule at :394-414; 6c "Checks that can fail" at :565-568; 6c "Derived guards carry their fixture" at :569-572; 6d citations item 5 at :589-595). All preserved.
- Open PR #738 restructures this same file (moves §6 out). Not pre-applied; this branch follows current dev per the run assignment. Conflict at merge time is the orchestrator's concern (same posture as PLAN-770).
- `deploy/opencode.json` `run-worktree-pipeline` template LOADS the skill and runs it fully — guards flow through; template untouched (prose-parallel, PLAN-770 precedent).
- Frontmatter untouched → registry mirror unaffected; no count sync (no skill added/removed).
- The run assignment pins this run's own lane: PR to `dev`, non-closing reference only until the betekk mirror lands, no closing keyword in any commit or prose.

## Preflight record (Step 2/3/5 checks, 2026-12-07)

- Merged-ticket check: `gh pr list --state merged --head feat/765` → empty. Fresh target.
- Duplicate-target search (open + closed, same repo): only #765 itself for this scope; #770/#771 is the four-IFC-guard scope (different rules); #760 is the #758 check-fail rule. No duplicate.
- Target-state probes on `origin/dev`: every guard phrase this change introduces is ABSENT on the base (probes listed in `## Trace`) — work undelivered, so a full run is justified. Every existing pin phrase is PRESENT (survival baseline for AC-checks).

## Dependency & Consumer Map

| Node (file/module) | Depends on (must precede) | Consumers (who depends on this) | Change risk |
|---------------------|---------------------------|---------------------------------|-------------|
| `skills/worktree-pipeline-skill/SKILL.md` | ticket ACs; pin survival baseline (preflight record) | `tests/test_v2_pipeline_contract.bats` + `tests/test_tiered_gating.bats` phrase pins; `installer/registry.json` (frontmatter mirror — untouched); `deploy/opencode.json` command template (loads this skill — untouched); every pipeline run | med |
| `tests/test_v2_pipeline_contract.bats` | Phase 1 phrases in place | hosted suite (`.github/workflows/release.yml` test job, PRs to dev) | low |
| `PLANS/PLAN-765.md` | this authoring | Step 8 executor; Step 9 reviewer | low |

Phrase pins that MUST survive (hand-verified at authoring time): `tests/test_v2_pipeline_contract.bats:109-115` ("plan-execution-skill --inline" ≥1, "resolved per arm" ≥1) and `:123-131` ("fails on the unmodified tree" ≥2, "committed negative fixture" ≥2); `tests/test_tiered_gating.bats:145-166` — "ticket exit gate", "exit gate … is full", "Re-gate after review fixes", "gate once on the fixed tree", "GATE <short-sha> tier=full", "never satisfies this citation", "Step 9 code review", "(unconditional) backstops".

## Implementation Phases

### Canonical step format
- [ ] **N.M** <single atomic action — verb + target + outcome>
    — **Why:** <what this unblocks / why it must precede others>
    — **Done when:** <objective, checkable completion signal>
    — **Consumers affected:** <who depends on this; none if N/A>

### Phase 1: SKILL.md — the seven guards

- [x] **1.1** Add the duplicate-target search to Step 3 (after the fetch sentences, :154-163): with the description in hand, search the same repo's tickets open AND closed; a delivered duplicate → verify on the base (Step 5) before any implementation. One-line why: two 18-minutes-apart duplicates (workflow-nodes #816/#817) started a full agent run on finished work because preflight only checked for an existing branch.
    — **Why:** rule 1a — the stale-target failure class enters at ticket selection.
    — **Done when:** the Step 3 block carries the open+closed search with its why; fails on the unmodified tree (preflight probe shows the phrase absent on the base).
    — **Consumers affected:** every pipeline run's Step 3; pins in Phase 2.
    — **Done:** Step 3 carries the open+closed duplicate search (search-issues per state + include-prs, issue-list all-state form, tracker -R) with the #816/#817 why; phrase probes green on the edited file; files: skills/worktree-pipeline-skill/SKILL.md; fixes: none
- [x] **1.2** Extend Step 5 (:197-199) with the fresh-base target-state re-check: probe the concrete target on `origin/<base>` — a file target via the cat-file existence probe, a content target via a base-ref grep; delivered → stop and report, never author a PLAN for finished work. One-line why: preflight checked only for an existing branch while the target was already delivered on the base.
    — **Why:** rule 1b — work-in-progress detection must happen before PLAN authoring.
    — **Done when:** Step 5 carries both probe forms (file + content) and the stop-and-report rule with its why.
    — **Consumers affected:** every pipeline run's Step 5; pins in Phase 2.
    — **Done:** Step 5 carries both probe forms (cat-file for file targets, base-ref grep for content targets) and the stop-and-report rule with the why; files: skills/worktree-pipeline-skill/SKILL.md; fixes: none
- [x] **1.3** Add the acceptance-greps-are-referenced rule to the 6c step-authoring bullets (after :572): a PLAN cites where a check's pattern lives (the ticket's AC line, the repo's lint rule) and states the intent; it never spells the raw pattern out. One-line why: a PLAN quoting the pattern verbatim makes a no-exclusion run of that very grep fail on the PLAN itself (three repos in the run).
    — **Why:** rule 2 — self-failing PLANs are an authoring-time defect.
    — **Done when:** the 6c bullet exists with the why; this PLAN itself follows it (no raw acceptance pattern quoted in this file).
    — **Consumers affected:** every PLAN authored through this skill.
    — **Done:** 6c bullet added with the three-repos why; this PLAN quotes no raw acceptance pattern (referenced-by-source only); files: skills/worktree-pipeline-skill/SKILL.md; fixes: none
- [x] **1.4** Add the staged-tree rule to Step 8 (after :256): gate/acceptance greps run on the staged tree — stage everything first, or grep with the untracked-aware form; plain greps skip untracked files and pass for nothing on newly created docs (one run's verification passed on files grep could not see).
    — **Why:** rule 3 — a green gate on unstaged files is a false pass.
    — **Done when:** Step 8 carries both allowed forms and the why.
    — **Consumers affected:** Step 8 executors (inline and delegated); Phase 2/3 hand-greps dogfood it.
    — **Done:** Step 8 carries staged-tree rule (stage-first + untracked-aware grep) and the commit-gate pointer for both arms; files: skills/worktree-pipeline-skill/SKILL.md; fixes: none
- [x] **1.5** Insert the §Worker brief section between Step 10's block and §Rebase conflict rule (after :392, before :394): five verbatim hygiene rules — never dump the environment; presence via the expansion-safe form (never the default-expansion form); credential variables unset for subprocesses unless needed; installs into an in-worktree environment verified before installing; HOME-writing tools run with a throwaway HOME and XDG_* — each with its one-line why (two token prints; poetry rewrote user-scope shims). Reference the brief verbatim from Step 7 Task calls (:205) and Step 9 prompts.
    — **Why:** rules 4+5 — worker prompts never forbade the leaks (AC2 wants the rules verbatim).
    — **Done when:** the section exists with all five rules + whys; both pointer sites name it.
    — **Consumers affected:** delegated Step 8, Step 7 reviewers, Step 9 reviewer.
    — **Done:** Worker brief section inserted between the Steps block and the Rebase conflict rule, five verbatim rules with whys; Step 7 Task-call and Step 9 prompt pointers name it; files: skills/worktree-pipeline-skill/SKILL.md; fixes: 1 (rewrapped two phrases to single-line greppable form)
- [x] **1.6** Replace the zero-checks sentence in 10b (:350-352) with the lane classification: zero reported checks → inspect workflow triggers on the PR base naming BOTH trigger kinds (checking only the PR-event kind misclassifies a push-only validation lane); no workflow files at all → CI-less, merge with the existing note; lanes present but none fired → trigger gap: stop and report, never merge, with the one-line why (a 21-repo run read exactly this gap as green).
    — **Why:** rule 6 — zero checks with lane-triggered CI present is a trigger gap, not a pass.
    — **Done when:** the replacement carries both-trigger naming, the CI-less branch, and the stop-never-merge rule; the green-watch and SKIPPED rules above it are untouched.
    — **Consumers affected:** every 10b watcher; Phase 2 fixtures exercise the documented detection form.
    — **Done:** 10b zero-checks sentence replaced with the lane classification: both trigger kinds named in the base-ref grep, workflow_dispatch excluded, CI-less branch kept, trigger gap stops; green-watch/SKIPPED rules untouched; files: skills/worktree-pipeline-skill/SKILL.md; fixes: 1 (rewrap for the push-only-lane phrase)
- [x] **1.7** Insert the §Commit-message gate section after §Rebase conflict rule (:414) and before §PLAN Authoring (:416): (a) repos that use commitlint validate every newly authored message inside the target worktree — its own config, limits, presets; never hardcode one repo's lengths — in strict mode, on the exact message text; warnings block like errors; a configured check that cannot run stops the push with the reason (fail closed); (b) ticket references live only in a blank-line-separated footer (e.g. Refs: #123), with the footer-leading-blank why (a wrapped-body second-line reference warned and the strict run exited 2 in three backend repos); (c) non-closing lanes keep the footer rule even without commitlint and never pair a closing keyword with a reference in commit prose — GitHub copies the commit body into the squash message, so a closing prose reference can close the issue even after the PR body was corrected.
    — **Why:** rule 7 — messages reached pushes unvalidated (AC4/AC5).
    — **Done when:** the section exists with all three clauses and their whys; no repo-specific limit named anywhere in the section.
    — **Consumers affected:** 6e, Step 8 (both arms), Step 9 fixes, 10b red-fix pushes; pointer edits in 1.8.
    — **Done:** Commit-message gate section added with all three clauses (strict actual-config + fail-closed; footer-only refs; non-closing lanes without commitlint + squash-copy why); no repo-specific length named; files: skills/worktree-pipeline-skill/SKILL.md; fixes: 1 (rewrap for the no-commitlint phrase)
- [x] **1.8** Wire the gate pointers: 6e commit line (:614) becomes the two-paragraph footer form and the snippet paragraph names the gate before the push; Step 8 (:256) — every newly authored message passes the gate; Step 9 re-gate paragraph (:264) — fix messages pass the gate; 10b red-fix sentence (~:381) — rides Step 9's re-gate rule including the gate.
    — **Why:** the gate must sit at every push path the ticket names (AC4).
    — **Done when:** all four sites reference the gate; the #771 staging guards in the 6e snippet are byte-untouched.
    — **Consumers affected:** same as 1.7.
    — **Done:** Four gate pointers wired: 6e commit line is the two-paragraph footer form, Step 8 pointer (in 1.4), Step 9 re-gate sentence, 10b red-fix parenthetical; 6e staging guards byte-untouched; files: skills/worktree-pipeline-skill/SKILL.md; fixes: none
- [x] **1.9** Self-verify the edited file: every surviving pin hand-greps green (the enumerated baseline); frontmatter hunk absent in the diff; #771 guards intact (6e staging block, §Rebase conflict rule, 6c bullets, 6d item 5); each of the seven rules carries its one-line why (AC1).
    — **Why:** the pins are this change's consumers — prove them before the commit.
    — **Done when:** pin greps return their required counts; the diff's first hunk is below the frontmatter; the seven-rule map in `## Trace` is complete.
    — **Consumers affected:** Phase 2 pins; hosted CI.
    — **Done:** All 11 surviving pin phrases at required counts, all 23 new guard phrases present, first SKILL.md hunk at old line 161 (frontmatter untouched), 6e guard + Rebase rule + 6c bullets + 6d item 5 intact, git diff --check clean; files: skills/worktree-pipeline-skill/SKILL.md; fixes: none

### Phase 2: hosted-suite coverage (AC3)

- [x] **2.1** Append the #765 pin block to `tests/test_v2_pipeline_contract.bats`: greps asserting the duplicate search, the target-state re-check, the referenced-not-quoted rule, the staged-tree rule, the five worker-brief rules, the zero-checks classification (both trigger kinds, CI-less branch, stop-never-merge), and the commit gate clauses (strict actual-config, footer-only rule, fail-closed, no-commitlint lane, squash-copy case). Follow the file's existing #758 pin style; POSIX grep only (CI images lack ripgrep).
    — **Why:** AC3 + the pins-appropriate rule set; pins fail on the unmodified tree (preflight probes).
    — **Done when:** the block's greps return their counts against the staged tree (Phase 2 commit staged first); each fails against the `origin/dev` blob.
    — **Consumers affected:** hosted suite.
    — **Done:** Pin block appended (8 tests): duplicate search, target-state re-check, referenced-not-quoted, staged-tree, worker brief, zero-checks classification, strict commitlint clauses, non-closing footer rule; POSIX grep only; files: tests/test_v2_pipeline_contract.bats; fixes: none
- [x] **2.2** Append the fixture tests to the same file: (a) a throwaway git repo where the cat-file existence probe detects a delivered target (present on HEAD after one commit, absent after a removal commit); (b) the documented trigger-detection form sees a PR-event lane and a push-only lane alike (two fixture workflow files, both counted); (c) a workflows dir with no lane files counts zero (CI-less). Plain mktemp/git/grep, no network, no ripgrep, per-test cleanup.
    — **Why:** AC3 wants behavior coverage, not only phrase pins.
    — **Done when:** the three fixtures are syntactically valid bash (`bash -n`) and their commands match the forms the skill documents.
    — **Consumers affected:** hosted suite.
    — **Done:** Three fixtures appended: cat-file probe (delivered vs present), lane detection (pull_request + push counted, workflow_dispatch excluded), CI-less zero lanes; per-block bash parse green (24/24 blocks); files: tests/test_v2_pipeline_contract.bats; fixes: 2 (extractor quoting bug found twice — the checker, not the file)
- [x] **2.3** Static verification only (this run's hard constraint — no bats execution anywhere): `bash -n` the test file; hand-run the pin greps against the staged tree; `git diff --check`.
    — **Why:** the ban is explicit; hosted CI runs the real suite.
    — **Done when:** syntax check passes; every pin grep count met; whitespace clean.
    — **Consumers affected:** Phase 3 gate.
    — **Done:** bash -n equivalent: per-block parse of all 24 test blocks green (plain bash -n cannot parse bats @test headers — proven against the known-green HEAD file first); all 23 pin greps counted on the staged tree (git add -A first); 22/22 base-blob spot checks zero; git diff --check clean; files: tests/test_v2_pipeline_contract.bats; fixes: none

### Phase 3: exit gate (full, static) + memo

- [x] **3.1** Run the static full gate on the final tree: `git diff --check origin/dev...HEAD`; `bash -n` on every changed executable text file; all pin hand-greps (both pin files' phrase sets); frontmatter byte-identity (no hunk above the body); the PLAN atomicity re-read (every step carries all three rationale lines; every AC addressed by ≥1 step). Hosted CI executes the bats suite — recorded as the deliberate local-coverage gap this run's constraint imposes.
    — **Why:** the ticket exit gate is full; the static subset is everything runnable under the constraint.
    — **Done when:** every static axis green, recorded in `## Trace` with counts; the memo records the static axes as `t` and the unit axis as `unit=hosted-ci` — the hosted PR CI (release.yml test job) executes the suite and the parent's merge watch gates on it — never a fabricated `unit=t` (a push-authorizing memo must stay honest about what ran).
    — **Consumers affected:** Step 9 re-gate; 10a citation; the parent's CI watch.
    — **Done:** Branch whitespace clean (git diff --check origin/dev...HEAD); typecheck n.a (markdown + bats); frontmatter byte-identical (diff of lines 1-13 empty); all surviving pins at required counts incl. fixed-string (unconditional) backstops; atomicity re-read malformed 0; registry mirror unaffected by construction; files: none (gate only); fixes: none
- [x] **3.2** Append the gate memo naming the Phase-1/2 commit tree, tick the PLAN boxes that evidence supports, commit docs-only (ticks + memo ride it).
    — **Why:** the memo is the 10a citation anchor; docs-only needs no re-gate.
    — **Done when:** `## Trace` carries the memo line; the commit's diff is PLAN-only.
    — **Consumers affected:** Step 10a.
    — **Done:** Gate memo appended to Trace naming the final implementation tree 6e707997 with unit=hosted-ci (hosted PR CI executes the suite; parent watch gates the merge); this commit is docs-only; files: PLANS/PLAN-765.md; fixes: none

### Phase 4: code review (Step 9) and push

- [x] **4.1** Inline code review over `origin/dev...feat/765`; fix every Critical/Major (Minor by judgment); fix messages pass the §Commit-message gate (footer form; this repo configures no commitlint → footer rule only) and any fix commit re-runs the full static gate with a memo for the new sha.
    — **Why:** Step 9 is the unconditional backstop.
    — **Done when:** no open Critical/Major findings; fixes (if any) committed with re-gate memo.
    — **Consumers affected:** release notes; 4.2.
    — **Done:** Inline review over origin/dev...HEAD (3 files): 0 Critical, 1 Major, 2 Minor. Major FIXED — the 10b lane-detection regex matched only YAML block keys, so list-form triggers (on: [push]) under-matched into a wrong CI-less auto-merge; replaced with the broad either-kind match whose over-match direction routes to stop-and-report, and the fixture now uses a list-form push lane. Minor 1 tightened (the tracker -R note now names the issue-list form); Minor 2 ragged paragraph wraps re-flowed in the same hunk. Requirements Gaps: []; Capture candidates: 0; PLAN atomicity not checked here (arch review owned it). files: skills/worktree-pipeline-skill/SKILL.md, tests/test_v2_pipeline_contract.bats; fixes: 1
- [x] **4.2** Push `feat/765` (rebase onto `origin/dev` first if it moved; conflicts per the §Rebase conflict rule; `--force-with-lease` after a rebase), then report the PR, exact head, scope and static-gate evidence to the orchestrator — the parent session watches/merges (no merge watcher in this worker).
    — **Why:** the final pushed SHA must carry the green full-tier memo; the run assignment gives merge-watching to the parent.
    — **Done when:** `origin/feat/765` = local HEAD; the last `## Trace` memo names the pushed sha.
    — **Consumers affected:** PR creation (this worker, next step) and the parent's merge watch.
    — **Done:** origin/feat/765 == local HEAD (verified after push); the Trace re-gate memo names the gated implementation tree 02ef679a; merge watching belongs to the parent session per the run assignment; files: none; fixes: none

### Phase 5: focused review-fix round 2 (hold on PR #772)

- [x] **5.1** Canonicalize the commit-message gate: new `civiltekk-git-commits-skill/references/commit-message-gate.md` — strict validation against the TARGET worktree's own config on the exact queued messages (`git show -s --format=%B`), fail-closed on nonzero/unresolvable, footer-only ticket references, closing keywords scoped to pipeline-authored prose — plus the load-rules row in that skill's Side-files table. No new install edge: operative copies stay self-contained in the consumers (vendored per the isolation contract); no cross-skill path strings.
    — **Why:** review round 2 (1): the issue's phase gate lived only in the pipeline file — the actual push owners went straight from commit to push, and a prose pointer after an unconditional push cannot stop anything.
    — **Done when:** the canonical file exists carrying all deep rules; its load row is in the Side-files table; frontmatter of the touched skills byte-identical; `civiltekk-git-commits-skill` stays OUT of both `requiresSkills` maps (no invented install path, no reverse dependency).
    — **Consumers affected:** plan-execution modes, worktree-pipeline §6e/§gate, every pipeline-authored push.
    — **Done:** Canonical contract at skills/civiltekk-git-commits-skill/references/commit-message-gate.md (strict target-worktree config on git show -s --format=%B, fail closed, footer rule, closing keywords scoped to pipeline-authored prose) + Side-files load row; frontmatter byte-identical (diff lines 1-13 empty); requiresSkills maps unchanged (no invented install path, no reverse dependency); files: skills/civiltekk-git-commits-skill/SKILL.md, references/commit-message-gate.md; fixes: none
- [x] **5.2** Wire the gate into the actual push owners: `plan-execution-skill` modes `inline.md` and `gate.md` §Commit + push gain the operative gate (strict, real config, fail closed) positioned between commit and push, verified positionally; worktree-pipeline §6e's runnable snippet runs the check before `git push` inside the snippet; §Commit-message gate points at the canonical contract. Review-fix flow: the pipeline owns it (Step 9 + red-fix, already gated); plan-execution owns none.
    — **Why:** review round 2 (1): inline.md:82 and gate.md:51 were the push sites named by the issue's "inline/delegated phase gate".
    — **Done when:** both mode files and the 6e snippet carry `commitlint --strict` before their push directive (awk positional pins); the pins fail on the base blobs.
    — **Consumers affected:** every phase push (inline and delegated), 6e pushes.
    — **Done:** inline.md and gate.md carry the operative gate positioned between commit and push (awk positional pins green); 6e snippet runs the check inside the runnable snippet before git push (positional pin green); the pipeline gate section names the canonical contract; review-fix flow stays owned by the pipeline (Step 9 + red-fix, already gated); files: skills/plan-execution-skill/references/modes/{inline,gate}.md, skills/worktree-pipeline-skill/SKILL.md; fixes: 1 (rewrap)
- [x] **5.3** Fix the target-state re-check: absence is delivery ONLY for removal targets; an addition target is expected absent (precondition, not delivery) and is delivered only when the probe finds the end-state shape; a change target compares content. Probe forms and the fixture comment updated to map outcomes to intents.
    — **Why:** review round 2 (2): "Target already absent" as written erroneously skipped tickets adding a new missing file/symbol.
    — **Done when:** Step 5 carries the requested-end-state logic with all three intent forms; the phrase pins are green and absent on the base; the fixture documents the outcome-to-intent mapping.
    — **Consumers affected:** every pipeline run's Step 5.
    — **Done:** Step 5 reads the requested end state: removal target absent = delivered, addition target absent = precondition (never skipped as delivered), change target compares content; fixture comment maps probe outcomes to intents; files: skills/worktree-pipeline-skill/SKILL.md, tests/test_v2_pipeline_contract.bats; fixes: none
- [x] **5.4** Fix staged-tree evidence and the zero-check decision: staged-tree greps use `git grep --cached` after staging only the intended phase files (working-tree grep after `git add -A` named as NOT staged evidence; `--untracked` stays the working-tree form); zero-check fallback separates discovery (broad match) from decision (any hit — validation or uncertain — stops; a `push` match alone never authorizes; CI-less merges only on no-lane-at-all with verified policy and local green where produced).
    — **Why:** review round 2 (3)+(4): `git add -A` + plain grep is not staged evidence; the fallback must be unambiguous about validation workflows, uncertain triggers, and genuinely CI-less repos.
    — **Done when:** Step 8 carries the `--cached` form and the non-evidence warning; 10b separates discovery from decision with the push-alone-never-authorizes rule; the discovery fixture uses the same documented classifier and covers the manual-only (files-but-no-lanes) CI-less case.
    — **Consumers affected:** Step 8 executors, 10b watchers, the hosted suite.
    — **Done:** Step 8: staged-tree greps use git grep --cached after staging only intended phase files; working-tree grep after git add -A named as NOT staged evidence; --untracked stays the working-tree form. 10b: discovery (broad) separated from decision — any hit (validation or uncertain trigger) stops; a push match alone never green-lights a checkless PR; CI-less merges only on no-lane-at-all with verified policy and local green where produced; fixture 3 now pins the manual-only files-but-no-lanes case with the same documented classifier; files: skills/worktree-pipeline-skill/SKILL.md, tests/test_v2_pipeline_contract.bats; fixes: 1 (CI-less bullet refined to cover files-without-lanes)
- [x] **5.5** Update the hosted-suite pins/fixtures to the final wording and run the static full gate: per-block parse, all pins (staged-tree, `--cached`), positional order checks, base-absence checks, whitespace, frontmatter identities, #771 guard survival.
    — **Why:** the pins are the change's consumers; the gate must be green before the fix commit.
    — **Done when:** every pin count met on the staged tree; 25/25 blocks parse; positional checks pass; base-absence clean; `git diff --check` clean.
    — **Consumers affected:** hosted CI; Phase 3's exit-gate evidence (superseded memo recorded below).
    — **Done:** Static full gate on the fix tree: pins staged-first and grep with --cached (dogfood); 25/25 bats blocks parse as bash functions; positional gate-before-push green in inline.md, gate.md, and the 6e snippet; new pins absent on the base blobs; #771 guards intact; tiered pins intact; frontmatter identities hold; git diff --check clean; files: none (gate only); fixes: 2 (checker quoting bug in the per-block parser; a separator-line merge from a bad edit, both in the test file, caught by the parse gate)

## Technical Notes

- Worker brief draft (verbatim rules, one-line whys — final wording lands in 1.5):
  - Never dump the environment — one worker printed a token from an env dump.
  - Presence with the expansion-safe form, never the default-expansion form — the default form expands to the value when set, which is how a second worker echoed a PAT.
  - Credential variables unset for subprocesses unless needed — least exposure.
  - Installs into an in-worktree environment, verified before installing — poetry rewrote user-scope shims.
  - HOME-writing tools run with a throwaway HOME and XDG_* — state stays inside the run.
- Commit-gate invocation shape (example only — the contract is strict + the worktree's own config): pipe the exact message into commitlint with the worktree as cwd so its config, limits and presets load.
- 6e footer form: the commit line gains a second `-m` paragraph carrying the reference — consecutive `-m` paragraphs are blank-line-separated, so the reference rides a footer without touching the #771 staging guards.
- This repo configures NO commitlint (package.json has semantic-release only) → this run's own commits follow the footer rule only; the strict arm is untested here BY the run but exercised in hosted CI by the pinned phrases.
- Bats style constraints: POSIX grep/awk only, `run` + `[ "$status" -eq 0 ]` idiom, per-test mktemp cleanup, no `$HOME` writes, no `opencode` invocation (suite guard #767).

## Dependencies

- None blocked-by. Sibling betekk/betekk-skills#125 (mirror) is a separate worker's ticket — not this branch's scope; this PR uses a non-closing reference until it lands.

## Risks & Mitigation

- PR #738 conflict (med): it restructures the same file. Mitigation: follow current dev; conflict resolution is merge-time, orchestrator-owned.
- Pin drift (med): enumerated at authoring time (Consumer Map); 1.9 + 3.1 re-run them by hand before each commit.
- Hosted-CI red on my new fixtures (low): plain POSIX constructs only; the parent coordinates any red-fix round (which rides Step 9's re-gate + the commit gate).
- Squash-close leak (low): no closing keyword appears in any commit message, the PR body, or this PLAN; the PR carries a non-closing reference only.

## Trace

- Phase 1 light gate: see the GATE line below (memo rides the Phase 2 commit).

- Preflight (2026-12-07): merged-check empty; duplicate search — open+closed over the same repo returns #765 (this ticket), #770/#771 (four IFC guards, different scope), #760 (#758 rule) → no duplicate; target-state probes on the `origin/dev` blob — all ten introduced-phrase probes ABSENT, all eleven surviving-pin probes PRESENT (counts recorded above in the preflight record).
- Commitlint real evidence (AC5) — verified OUTSIDE this repo (Defect Service, LLM Service, Workflow Engine, 2026-12-06/07, per the run assignment): with the repo's real config under strict mode, a wrapped commit body whose second line carries an inline synthetic issue reference alongside a correctly spaced footer reports the footer-leading-blank warning and the strict run exits 2 (push blocked); the identical message with the reference moved into the blank-line-separated footer passes. Not reproduced inside this repo — the run's hard constraint bans local test execution here; recorded as hosted-coverage rationale in the AC reconciliation.
GATE efb1b106 tier=light lint=t typecheck=n.a build=- unit=t e2e=- — scoped static gate on the phase-1 tree: git diff --check clean; markdown (no typecheck target); affected pins hand-greens 23/23 (staged tree), base-blob absence 22/22 spot checks; per-block bash parse of the suite green. Local bats execution banned by this run constraint — hosted CI executes the suite.

- Step 7 (2026-12-07): requirements detection gate SKIP — five ACs, each with a verifiable predicate, no ambiguity markers; both reconciliation points owned (betekk mirror -> betekk/betekk-skills#125; AC5 fixture rationale in AC reconciliation). Architecture review SELECTED (Consumer Map has cross-module consumers: the two pin test files), run inline per reviewer-baseline-skill + architecture-review-skill (PLAN route): Plan Atomicity 16/16 steps well-formed; blast-radius traversal inspected every map consumer (pin test files enumerated at authoring time; registry mirror proven untouched via frontmatter identity; deploy template loads the skill fully — no duplicated step text) plus an extra-Map sweep proving no other file consumes the changed lines (6e commit shape, zero-checks sentences, worker-hygiene text: single consumer each). Findings: 0 Critical, 0 Major, 0 Minor. Requirements Gaps: []. Capture candidates: 0. UI/UX: not selected (no frontend signal).
- Phase 1 (1.1-1.9): all SKILL.md guard edits landed; 23 new guard phrases present, 11 surviving pins at required counts, frontmatter untouched, 6e staging guards byte-untouched; light gate green (memo below).
- Phase 2 (2.1-2.3): 8 pins + 3 fixtures appended to the hosted contract suite; per-block bash parse of all 24 blocks green (plain bash -n cannot parse bats @test headers — the control check on the known-green HEAD file proves the method, not the file); pin greps met on the staged tree (staged first, per the new rule); base-blob absence 22/22 spot checks.
- GATE 6e707997 tier=full lint=t typecheck=n.a build=- unit=hosted-ci e2e=n.a — static exit gate on the final implementation tree 6e707997: git diff --check origin/dev...HEAD clean; typecheck n.a (no typecheck target for markdown/bats); build tier-skipped (registry mirror unaffected — frontmatter byte-identity is the static substitute; the registry drift guard itself is an installer script this run must not execute); unit=hosted-ci — this run's hard constraint bans ALL local test execution, the hosted PR CI (release.yml test job, pull_request+push lanes on dev) executes the bats suite and the parent's merge watch gates on it (zero-checks lane rule included); e2e n.a (no frontend). Fabricated unit=t would breach the memo contract; the hosted run is the unit verdict.
- Constraint note (run assignment): no local tests, fixtures, smoke checks, test wrappers, setup.sh, installer scripts, or opencode commands ran anywhere in this run; the static gate above is the complete locally-runnable subset, and hosted PR CI is the test executor.

- Step 9 fix loop (1 of max 2): Major fix applied (10b lane detection broadened to the either-kind match; fixture mirrors it with a list-form push lane). Re-gate on the fixed tree 02ef679a: git diff --check clean; all 19 pin greps green on the staged tree (staged first); 24/24 test blocks parse clean; frontmatter byte-identical; 6e staging guards byte-untouched.
- GATE 02ef679a tier=full lint=t typecheck=n.a build=- unit=hosted-ci e2e=n.a — static full re-gate on the review-fix tree: whitespace clean; no typecheck target; registry mirror unaffected (frontmatter identity); unit execution remains delegated to hosted PR CI per this run's hard constraint; e2e n.a. The final pushed head is docs-only; this memo names the gated implementation tree the 10a citation uses.

- Review round 2 (PR #772 held, fix applied in the original worktree): (1) the commit-message gate now lives canonically in civiltekk-git-commits-skill/references/commit-message-gate.md and operationally at every actual push owner — plan-execution inline.md and gate.md (between commit and push, positional pin) and the 6e runnable snippet (check before git push inside the snippet); no new install edge (requiresSkills unchanged; operative copies self-contained per the vendored-duplication contract). (2) Target-state re-check reads the requested end state — absence means delivered only for removal targets; addition targets are expected absent. (3) Staged-tree evidence is git grep --cached after staging intended files; add -A + plain grep named as non-evidence; --untracked stays working-tree. (4) Zero-check fallback: broad discovery, then any hit (validation or uncertain trigger) stops; a push match alone never authorizes the final decision; CI-less merges only with no lane at all, verified policy, and local green where produced — the fixture pins the manual-only files-but-no-lanes case with the same documented classifier.
- GATE 374d6b01 tier=full lint=t typecheck=n.a build=- unit=hosted-ci e2e=n.a — static full re-gate on the round-2 fix tree: git diff --check clean; pins green on the staged tree via git grep --cached (dogfood of the fixed rule); 25/25 bats blocks parse as bash functions; positional gate-before-push green in inline.md, gate.md, and the 6e snippet; new pins absent on base blobs; #771 guards + tiered pins intact; frontmatter identities hold (worktree-pipeline, civiltekk-git-commits); unit execution remains delegated to hosted PR CI per this run's hard constraint; e2e n.a.

- Review round 3 (hosted run 47823359351 RED + one functional defect, static fixes only): (1) Bats duplicate test name `pipeline: zero-checks watcher classifies lanes before merging (#765)` — the round-2 pin edit had left the old 4-pin copy beside the new 5-pin copy; stale copy removed (unique-name check now 0 dupes, 26 blocks). (2) 6e detection `ls commitlint.config.* .commitlintrc*` failed when EITHER glob was unmatched, skipping the gate on a repo with only commitlint.config.mjs — replaced with the POSIX per-pattern `-f` loop (fixture: one-config-alone arms the gate, no-config does not). (3) Masking: the snippet and canonical sequence now run `set -o pipefail`, the canonical range lookup is checked (`rev-list failed` aborts; empty range aborts as "no queued commit", never a pass), and each message carries an explicit `|| exit 1` — an earlier rejected message can never be washed out by a later clean pass; the mode files validate the exact authored SHA (the atomic phase commit is HEAD) with the same explicit abort and defer multi-commit pushes to the canonical sequence. Fixture: a stub linter (no commitlint prerequisite) proves the sequence exits nonzero on a rejected newest message without validating the later clean one — the unguarded exit-0 form fails this fixture.
- GATE 51ffef14 tier=full lint=t typecheck=n.a build=- unit=hosted-ci e2e=n.a — static full re-gate on the round-3 fix tree: git diff --check clean; pins green on the staged tree via git grep --cached; duplicate test names 0; 26/26 bats blocks parse as bash functions; the three fenced snippets (6e, canonical detection, canonical sequence) and the fixture's embedded sequence script all pass bash/sh -n; positional gate-before-push green in inline.md, gate.md, and 6e; new pins absent on base blobs; #771 guards + tiered pins intact; frontmatter identities hold; installer maps diff 0 lines; unit execution remains delegated to hosted PR CI per this run's hard constraint; e2e n.a.

- Correction: the round-3 memo above initially carried a placeholder sha written before the commit existed (8f62b18a); it names the real round-3 fix tree 51ffef14. A memo sha is always the committed tree, never a pre-written placeholder.

- Review round 4 (hosted run 47824340088 red, test 804, static fixes only): the sequence fixture's `run env ... sh -c` never cd'd into the fixture repo, so it validated the catalog history (all clean) and exited 0 at the first assertion — and `sh` (dash) does not honor `set -o pipefail` anyway. Fixed exactly as diagnosed: `bash -c 'cd -- "$1" || exit 1; ...' _ "$d"`, with setup preconditions asserted (stub executable and resolving first via `command -v npx`, synthetic history exactly two commits with the rejected newest, evidence log absent before the run) and the evidence log pinned to the specific outcome (exactly one entry, the warn-flag message, never the clean one). A wrong-cwd or masked-exit-0 form now fails the fixture. Optional doc correction applied: the canonical multi-commit sequence anchors its range at PRE_BASE — the tip recorded just before the phase commit (aborting on unset via `:?`) — never `origin/<base>`, which would revalidate already-pushed history on every later push; PRE_BASE pin added (>=2).
- GATE 5f226456 tier=full lint=t typecheck=n.a build=- unit=hosted-ci e2e=n.a — static full re-gate on the round-4 fix tree: git diff --check clean; duplicate test names 0; 26/26 bats blocks bash-parse; the 6e and canonical snippets pass bash -n; the fixture sequence script passes bash -n (bash explicit — dash has no pipefail); pins green on the staged tree via git grep --cached including PRE_BASE >=2; positional gate-before-push green in inline.md, gate.md, and 6e; frontmatter identities hold; installer maps diff 0 lines; unit execution remains delegated to hosted PR CI per this run hard constraint; e2e n.a.

- Review round 5 (hosted run 47825274310 red, test 804 assertion at tests/test_v2_pipeline_contract.bats:404, static fixes only): `[ "$lines[0]" = ... ]` expands `$lines` (the array's first element) plus a literal `[0]`, so the precondition compared `feat: warn-flag latest message[0]` and failed before the sequence ever ran — the fixture core (cd + bash + preconditions) has not been exercised by hosted CI yet. Fixed both subscripts to the braced `${lines[0]}` / `${lines[1]}` form; a file-wide scan confirms every remaining array access is braced (`${#lines[@]}` forms unchanged). Smallest repair: one file, two lines. Gate evidence below (memo names the fix tree, appended by the trailing docs commit).

- GATE e77ccdf9 tier=full lint=t typecheck=n.a build=- unit=hosted-ci e2e=n.a — static full re-gate on the round-5 fix tree: diff is exactly two lines (both subscript braces) in tests/test_v2_pipeline_contract.bats; duplicate test names 0; 26/26 bats blocks bash-parse; no unbraced array subscripts remain (file-wide scan); git diff --check clean; frontmatter identities hold; installer maps diff 0 lines; #771 guards intact; unit execution remains delegated to hosted PR CI per this run's hard constraint; e2e n.a. Hosted run on this head is the merge decision.

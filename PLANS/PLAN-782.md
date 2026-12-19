# PLAN: git grep probe rules in worktree-pipeline-skill (alternation takes -E, absence probes match the base first)

**Branch**: feat/782
**Issue**: https://github.com/darellchua2/civiltekk-skills/issues/782
**Base**: dev

## Acceptance Criteria

- [ ] AC1: `worktree-pipeline-skill` states that an alternation pattern takes `-E`, and that an absence probe is run against the base tree first and must match there before its staged result counts.
- [ ] AC2: `architecture-review-skill` §6 links to that rule instead of duplicating it.
- [ ] AC3: The repo's skill validation and docs-sync checks pass (the `test` job of `.github/workflows/release.yml`: registry drift guard, lint steps, `bats tests/`).

AC1 is delivered by step 1.1, AC2 by step 1.2, and both are pinned by step 1.3. AC3 is a verification criterion: step 1.3 lands the guards CI runs, and the ticket exit gate (full tier) is its evidence.

## Dependency & Consumer Map

| Node | Depends on | Consumers | Change risk |
|---|---|---|---|
| `skills/worktree-pipeline-skill/SKILL.md` — Step 8 staged-tree probe passage (base lines 291–302) | — | Step 8 executors (inline and delegated) that run gate and acceptance greps; `architecture-review-skill` §6 (pointer target, step 1.2); `tests/test_v2_pipeline_contract.bats` (phrase pins and fixture, step 1.3) | low |
| `skills/architecture-review-skill/SKILL.md` — §6 second bullet (base lines 173–176) | The Step 8 rules (step 1.1) exist to point at | `architecture-review-subagent` (takes its atomicity check from this skill); pipeline Step 7 inline arm; `tests/test_v2_pipeline_contract.bats` (step 1.3) | low |
| `tests/test_v2_pipeline_contract.bats` (base: 433 lines, 26 `@test` blocks, last block at line 378) | Final wording of both skill edits (steps 1.1, 1.2) | Hosted PR CI (`bats tests/` in `.github/workflows/release.yml`) | low |

Guards that read the touched files and must stay green without being edited: `tests/test_skill_isolation.bats` (sibling-skill paths inside fenced blocks; no new handoff pair), `tests/test_portability.bats` (no fenced bash snippet is added), `tests/test_trigger_collision.bats` (descriptions untouched), and the `installer/registry.json` drift guard (frontmatter untouched).

The map has cross-module nodes (the test file consumes both skills; one skill points at the other), so the architecture review is selected at Step 7.

## Implementation Phases

### Phase 1: State the rules, point at them, pin them

- [ ] **1.1** Add the two probe rules to the Step 8 staged-tree passage of `skills/worktree-pipeline-skill/SKILL.md`, directly after the untracked-files sentence: an alternation takes `-E` (by default `git grep` reads a basic regex, so `|` is a literal and the probe exits 1 on any tree exactly as a real absence does); an absence probe is run against the base tree first and must match there before its staged result counts, with the two command forms, the commit before the edit as the counterexample tree for a form this branch itself introduced, and the reading of a counterexample that also exits 1.
    — **Why:** The ticket names this passage as the single owner of the rule; two `git grep` probes read as a pass while matching nothing (betekk/betekk-skills PR #167), and neither skill states why.
    — **Done when:** Staged-tree probes for the phrases and command forms pinned in the `#782` block of `tests/test_v2_pipeline_contract.bats` each match at least once in this file, and each reads 0 against the base blob (`origin/dev`); the same probes with `-E` are the ones used, so a 0 on the base is a precondition and not a broken pattern (control: the staged read matches). Fails on the unmodified tree: every phrase is absent there.
    — **Consumers affected:** Step 8 executors; `architecture-review-skill` §6 (1.2); the contract suite (1.3).
- [ ] **1.2** Add one sentence to the second bullet of §6 in `skills/architecture-review-skill/SKILL.md` that names `worktree-pipeline-skill` Step 8 as the owner of the probe rules behind the pre-edit counterexample, without restating them; keep the existing rejection of a Done-when with no pre-edit counterexample byte-identical.
    — **Why:** One owner (the ticket's proposal): a second copy of the rule would drift from the first; the reference is by skill name and step, the house form for cross-skill pointers, so no sibling path and no install edge is introduced.
    — **Done when:** A staged-tree probe for the pointer phrase pinned in the `#782` block of `tests/test_v2_pipeline_contract.bats` matches at least once, and an awk range check finds it inside the §6 section; it reads 0 against the base blob; the existing counterexample clause still matches its base count of 1; one rule phrase from each of the two rules in 1.1 reads 0 in this file while each same command reads at least 1 in `skills/worktree-pipeline-skill/SKILL.md` (the owner reads are the controls that prove the commands can match); the frontmatter of both skills is byte-identical to the base (lines 1–13 and 1–15). Fails on the unmodified tree: the pointer is absent there.
    — **Consumers affected:** `architecture-review-subagent`; pipeline Step 7 inline arm; the contract suite (1.3).
- [ ] **1.3** Guard both edits in `tests/test_v2_pipeline_contract.bats`: two phrase-pin blocks (the Step 8 rules; the §6 pointer with a no-copy control for each rule) and one fixture that exercises the two documented probe forms on a scratch index with git config isolated, appended after the last `#765` fixture under a `#782` section header in the file's existing style.
    — **Why:** This repo pins every rule it adds to this skill (#758, #765 precedent), so a later edit cannot silently drop it; the fixture proves the behaviour the rule rests on rather than recalling it.
    — **Done when:** `bats tests/test_v2_pipeline_contract.bats` exits 0 and the file holds 29 `@test` blocks (26 on the base) with no duplicate test name; each new pin's grep, run against the base blobs, fails; every block parses as bash when wrapped in a function; the fixture asserts observations 1–5 of the Technical Notes (6 and 7 are authoring observations that shaped the wording). No derived guard is added, so no negative fixture is owed; the no-copy absence read carries its owner control. Fails on the unmodified tree: the file holds 26 blocks and the three new block names are absent.
    — **Consumers affected:** Hosted PR CI (`bats tests/`).

## Technical Notes

- Source of the rule: betekk/betekk-skills PR #167 ("Promotion candidate for the public pipeline skill") and its runbook entry of 2026-12-19. The failing form was a staged-tree count probe written without `-E`; it read exit 1 and 0 lines on the staged tree and the same on the base, which is the result an absence probe wants.
- Facts verified in a scratch repository (git 2.43.0) before authoring, numbered as the fixture and the Done-when lines cite them: (1) without `-E` the probe exits 1 on the staged tree; (2) without `-E` it exits 1 on the base too (0 against 0); (3) with `-E` the base read is exit 0 with count 2; (4) with `-E` the staged read is exit 1; (5) a control with `-E` still finds the remaining line; (6) `grep.patternType=extended` makes `|` alternate without `-E`, so the prose scopes the literal-pipe claim to the default; (7) an explicit `-E` wins under `grep.patternType=fixed`.
- The fixture isolates git config (`GIT_CONFIG_GLOBAL=/dev/null`, `GIT_CONFIG_NOSYSTEM=1`) so that "basic regex by default" is what is tested and not the runner's setting. `HEAD` stands in for the base ref, as in the `#765` cat-file fixture.
- Why the rule names the pre-edit commit (Step 7 review, Major): a form that this branch itself introduced, as in a review-fix round or a later phase, has no base counterexample. Read against the base only, the rule would call a correct pattern wrong. The ticket's acceptance criterion (base tree first) still holds word for word; the clause covers the case the base cannot.
- The new pointer makes `architecture-review-skill` name `worktree-pipeline-skill` with no install edge. Per `docs/decisions.md` ("Lean profile closure has two layers", 2026-12-06) such a relation is pinned by name in its family contract test: both skills are already in the `named` list of that test (lines 56–62 of the suite), so lean visibility and the shipped allow rules are covered without a new assertion.
- Pin phrases are single-line fragments of the new prose (Step 6d rule on wrapped markdown). The prose is wrapped so that each pinned fragment stays on one line; any re-wrap must re-run the contract suite.
- No install edge: `installer/dependency-map.json` and the `HANDOFF` pairs in `tests/test_skill_isolation.bats` / `tests/test_requires_skills.bats` are unchanged. The pointer is prose; the isolation scan reads fenced blocks only.
- Gate commands come from the `test` job of `.github/workflows/release.yml` (`package.json` has no scripts): `node installer/build-registry.mjs --check`; `node --check` on the three installer `.mjs` files, `jq . package.json`, the `npm pack --dry-run` tarball guard; `bats tests/`. The host's bats 1.13.0 is the version CI vendors (`tests/lib/bats-core` at the pinned commit). Bats runs from an empty environment with a throwaway `HOME`, and its temp files under `/tmp/opencode`. Per `docs/runbooks.md` ("A gate script reports FAIL on a green tree under pipefail", 2026-12-06), the tarball guard captures the `npm pack` output first and checks it without a pipe.
- This repo configures no commitlint, so commits follow the footer rule only: the ticket reference rides a blank-line-separated footer, and no closing keyword appears in commit prose.
- Step 4 note for this run: the pipeline's `.codegraph/` ignore probe read "not ignored" because this repo tracks a `.codegraph/.gitignore` sentinel, so no index was built; the change is markdown and bats.

## Dependencies

- None. Open PR #738 (`feat/732`, boundary clauses for 73 skill descriptions) may touch the same two `SKILL.md` files in their description hunks; that is a merge-time concern for the orchestrator.

## Risks & Mitigation

- Pin drift (low): the pins are single-line prose fragments. Mitigation: the contract suite runs in the gate and in CI.
- Overlap with PR #738 (low): different hunks (frontmatter description against body prose). Mitigation: re-check at Step 10a.
- Pointer with no target to open (low): `architecture-review-skill` used standalone has no `worktree-pipeline-skill` installed, and on the subagent arm the agent's own skill allow-list (`agents/architecture-review-subagent.md:43–72`) does not name it. Whether that list blocks an unnamed skill depends on OpenCode's no-match default, which was not verified (the README says subagents are profile-immune). Mitigation: §6 keeps its own check (a Done-when with no pre-edit counterexample is malformed), so the pointer adds context and removes nothing; an install edge or an allow rule is outside the ticket.

## Trace

- Preflight (2026-12-19): base `7ca5cf2b`; merged-PR check for `feat/782` empty; duplicate search over open and closed tickets returns only #782; Step 5 probes on `origin/dev` — the rule is absent (addition target: precondition, not delivery), the same command form with `-E` matches 9 lines in `skills/worktree-pipeline-skill/SKILL.md` and 1 in `skills/architecture-review-skill/SKILL.md` (control), and the ticket's two line citations hold (`SKILL.md:293`, `SKILL.md:176`); 0 files on `origin/dev` mention #782.
- Step 7 (2026-12-19): requirements detection gate SKIP — three ACs, each with a verifiable predicate, no ambiguity markers, no conflicts; architecture review selected. Architecture review SELECTED (Consumer Map has cross-module nodes: the contract suite consumes both skills, and one skill points at the other), run inline per reviewer-baseline-skill + architecture-review-skill (PLAN route): Plan Atomicity 3/3 steps well-formed; consumer traversal inspected every map consumer (Step 8 executor modes, the Step 8 heading as pointer target, the two existing awk pins over the pipeline skill, `agents/architecture-review-subagent.md` which loads the skill and embeds no §6 copy, the isolation and portability scans, the handoff pairs, the registry drift guard, the lean profile and the shipped allow rules) plus a repo-wide sweep showing no restatement outside the owning skill. Findings: 0 Critical, 1 Major, 2 Minor, all applied to this PLAN before execution — (Major) the absence rule named only the base tree as counterexample, which mis-reads a form the branch itself introduced, so the pre-edit commit is now named for that case; (Minor) the no-copy control covered one rule phrase, now one per rule; (Minor, low confidence) the pointer's reachability on the subagent arm, recorded under Risks. Requirements Gaps: []. UI/UX: not selected (no frontend signal). Capture candidates: 1 gate-promotion (the pipeline's Step 4 `.codegraph/` ignore probe), triaged at Step 9.

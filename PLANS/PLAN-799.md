# PLAN: Hide by-name-only skills from the OpenCode skill list and shorten 4 descriptions

**Branch**: feat/799
**Issue**: https://github.com/darellchua2/civiltekk-skills/issues/799
**Base**: dev

## Acceptance Criteria
- [x] `installer/build-registry.mjs` and installer tests parse a `metadata` key containing `/` (a test covers it)
- [ ] Flagged skills are absent from `skill-guidance` in a fresh OpenCode session, and each still loads by ID from its documented loader
- [ ] pi still lists and loads the flagged skills
- [x] The four descriptions: lead ≤ 160 characters with trigger phrases and boundary clauses preserved (amended at review: `civiltekk-react-quality-skill` now carries a `Triggers:` list holding every route phrase, lead 87, instead of a ≤ 300 prose description that had dropped the hooks/render route phrases)
- [x] `deploy/opencode.json`: V2 `shell` rules with precise patterns, no `instructions: ["AGENTS.md"]`, allows for `civiltekk-test-generation-skill` and `coverage-readme-workflow-skill`
- [ ] Release tagged; consumers pick it up through the installer, never hand edits

## Dependency & Consumer Map

| Node (file/module) | Depends on (must precede) | Consumers (who depends on this) | Change risk |
|---------------------|---------------------------|---------------------------------|-------------|
| `tests/test_autoinvoke_hidden.bats` + `tests/fixtures/autoinvoke/` (new) | — | `release.yml` bats job | low |
| `skills/<17 by-name-only skills>/SKILL.md` frontmatter `metadata` | the new test (written first, red) | OpenCode skill list (hidden), pi (ignores the key, keeps listing), `installer/build-registry.mjs` parser, every loader that calls these skills by ID: `agents/*-subagent.md`, `plan-execution-skill`, `worktree-pipeline-skill`, `architecture-review-skill`, reviewer skills | med |
| `skills/{civiltekk-pr-workflow,civiltekk-zai-media,civiltekk-react-quality,civiltekk-documentation-sync}-skill/SKILL.md` description | — | OpenCode/pi routing; `installer/registry.json` (generated, carries descriptions) | low |
| `installer/registry.json` | the description edits | `registry OK` drift guard in `release.yml`; installer `list` output | low |
| `deploy/opencode.json` | — | `deploy/setup.sh` / `setup.ps1` (deploy to `~/.config/opencode/opencode.json`); `tests/test_laya_guard.bats` (greps `git push --force` in it) | med |

The 17 by-name-only skills: requirements-inline-skill, testing-inline-skill, linting-inline-skill, civiltekk-documentation-inline-skill, responsive-audit-inline-skill, code-review-inline-skill, architecture-review-skill, reviewer-baseline-skill, language-review-checklists-skill, blast-radius-skill (family A); civiltekk-nextjs-skill, civiltekk-test-generation-skill, semantic-release-convention-skill, tdd-workflow-skill, domain-modeling-skill, linting-workflow-skill, coverage-readme-workflow-skill (family B).

## Implementation Phases

### Phase 1: Guard first (red)
- [x] **1.1** Add `tests/test_autoinvoke_hidden.bats` with three tests: (a) every skill in the 17-skill list above carries `opencode/autoinvoke: false` inside its frontmatter `metadata:` block; (b) every skill under `skills/` that carries the flag is named by exact ID in at least one other file under `skills/` or `agents/` (a hidden skill with no by-ID loader is unreachable), run against a root passed in, so (b) also runs against the fixture; (c) `parseFrontmatter` from `installer/build-registry.mjs` reads the flag as `"false"` under `metadata`
    — **Why:** the flag is invisible in normal use; without a pin, a later edit can drop it (skill reappears in every prompt) or flag a skill nothing loads by ID (skill becomes unreachable)
    — **Done when:** `bats tests/test_autoinvoke_hidden.bats` fails test (a) on this tree (no skill carries the flag yet) and passes (b) and (c)
    — **Consumers affected:** `release.yml` bats job (new file)
    — **Done:** red run shown — test (a) fails naming all 17 unpinned skills, (b) and (c) pass; guard (b) takes a root argument (`autoinvoke_orphans ROOT`); files: tests/test_autoinvoke_hidden.bats; fixes: none
- [x] **1.2** Add the negative fixture `tests/fixtures/autoinvoke/skills/orphan-skill/SKILL.md` (flagged, referenced by nothing) and a fourth test asserting guard (b) reports `orphan-skill` when run against `tests/fixtures/autoinvoke`
    — **Why:** guard (b) derives its input by scanning files; a derived guard ships a committed fixture proving it reports a violation
    — **Done when:** the fourth test passes and its assertion names `orphan-skill`; removing the fixture's flag makes it fail (shown once, then restored)
    — **Consumers affected:** none
    — **Done:** fixture + fourth test in place (test 4 green, names orphan-skill); negative proof shown — flag removed → test 4 fails ("did not report orphan-skill"), restored → passes; fixture inert (build-registry --check `registry OK`, full bats suite green except red-by-design (a)); files: tests/fixtures/autoinvoke/, tests/test_autoinvoke_hidden.bats; fixes: none

### Phase 2: Hide the by-name-only skills
- [x] **2.1** Add `  opencode/autoinvoke: false` to the `metadata:` block of the 10 family A skills; where no `metadata:` block exists (blast-radius-skill), add `metadata:` on the line after `compatibility:`
    — **Why:** these are loaded by subagents, pipeline arms and other skills by exact ID; listing them every model step costs ~1.1k tokens per request in consumer repos
    — **Done when:** test (a) passes for family A; test (b) passes; `node installer/build-registry.mjs --check` passes
    — **Consumers affected:** listed loaders (unchanged: hidden skills still load by ID per OpenCode v2 Skills docs); pi (ignores the key)
    — **Done:** flag added to all 10 family A skills (blast-radius-skill got a new `metadata:` block after `compatibility:`); tests (a)(b) pass; registry check `registry OK`; files: skills/{9 family A}/SKILL.md + skills/blast-radius-skill/SKILL.md; fixes: none
- [x] **2.2** Same for the 7 family B skills (create `metadata:` for semantic-release-convention-skill and domain-modeling-skill)
    — **Why:** these are dependency skills that consumer configs allow only so gates and subagents can load them by ID; hiding keeps the allow from adding them to every prompt
    — **Done when:** `bats tests/test_autoinvoke_hidden.bats` passes all four tests
    — **Consumers affected:** betekk/canvastekk-frontend-nextjs gates (`betekk-frontend-structure-folding`, `betekk-frontend-test-scope-folding`), `ticketing-skill`, `testing-subagent`, `tdd-subagent`, `linting-subagent`, `coverage-subagent`, design/requirements subagents
    — **Done:** flag added to all 7 family B skills (semantic-release-convention-skill and domain-modeling-skill got new `metadata:` blocks); all four autoinvoke tests pass; portability + trigger-collision suites pass; files: skills/{7 family B}/SKILL.md; fixes: none

### Phase 3: Shorten four descriptions
- [x] **3.1** Rewrite the descriptions of civiltekk-pr-workflow-skill, civiltekk-zai-media-skill, civiltekk-documentation-sync-skill to a lead ≤ 160 characters + their `Triggers:` text unchanged (including pr-workflow's trailing boundary sentence); rewrite civiltekk-react-quality-skill to ≤ 300 characters keeping `perf`, `hooks-antipatterns`, `render-antipatterns`, `ts-dry` and the phrases `react performance`, `nextjs optimization`, `bundle size`, `waterfall`, `slow page`, `unnecessary re-renders`; any identifier the checker reports lost goes verbatim into the body as `> Scope (moved from the description): …` under the first heading; then regenerate `installer/registry.json` with `node installer/build-registry.mjs`
    — **Why:** the prose repeats each skill's body and is listed at every model step
    — **Done when:** the checker (Technical Notes) exits 0 for the four skills; `node installer/build-registry.mjs --check` prints `registry OK`
    — **Consumers affected:** OpenCode/pi routing (trigger phrases unchanged); `installer/registry.json`
    — **Done:** pr-workflow 796→501 (lead 137), zai-media 699→414 (lead 148), documentation-sync 519→363 (lead 156), react-quality 612→299; checker exit 0 (1049 chars removed, zero identifiers lost — no Scope lines needed); Triggers tails byte-verbatim (zai-media lead keeps PNGs/PDFs/layout_parsing, identifiers absent from its body); registry regenerated + `registry OK`; files: 4 SKILL.md + installer/registry.json; fixes: none

### Phase 4: Deploy template parity
- [x] **4.1** In `deploy/opencode.json`, replace the three `bash` rules with `shell` deny rules for `git push --force *`, `git push -f *`, `git push * --force`, `rm -rf / *`, `rm -rf /?`, `sh`, `bash`; delete `"instructions": ["AGENTS.md"]`; append skill allows for `civiltekk-test-generation-skill` and `coverage-readme-workflow-skill`
    — **Why:** the global config is deployed from this template; V2 ignores `bash` rules, the instructions entry double-points at the project AGENTS.md, and two dependency skills are denied; the machine-local fix from betekk/canvastekk-frontend-nextjs#5309 would otherwise be reverted on the next deploy
    — **Done when:** `jq` finds no `"action": "bash"` and no `instructions` key; both allows present; `tests/test_laya_guard.bats` passes (it greps `git push --force`); `jq . deploy/opencode.json` parses
    — **Consumers affected:** `deploy/setup.sh`, `deploy/setup.ps1`, `tests/test_laya_guard.bats`, every machine that redeploys
    — **Done:** three bash rules replaced by the seven shell deny rules in the required order (targeted text edits, existing formatting kept); `instructions` key deleted; both skill allows appended after the existing skill allows (before codegraph*); jq asserts no bash action, no instructions key, both allows present; laya-guard + reconcile bats green; files: deploy/opencode.json; fixes: none

## Technical Notes
- Checker for 3.1: `python3 -I /tmp/opencode/desc-check.py --glob 'skills/*/SKILL.md' --include-sourced --only civiltekk-pr-workflow-skill,civiltekk-zai-media-skill,civiltekk-documentation-sync-skill,civiltekk-react-quality-skill --require 'civiltekk-react-quality-skill=perf|hooks-antipatterns|render-antipatterns|ts-dry|react performance|nextjs optimization|bundle size|waterfall|slow page|unnecessary re-renders'` (proven failing on a bad edit before this PLAN).
- Full gate (release.yml parity): `node installer/build-registry.mjs --check`; `node --check installer/init.mjs installer/source.mjs installer/build-site.mjs`; `jq . package.json deploy/opencode.json`; `PATH=$PWD/tests/lib/bats-core/bin:$PATH bats tests/` (≈ 4 minutes, 851 tests green on the base).
- Coordinate with #732 (boundary clauses): keep any existing "Not for" / boundary sentence.
- Release: semantic-release cuts the version on merge to `dev` (`.releaserc.json`); a `feat:` commit yields a minor release.

## Dependencies
None.

## Risks & Mitigation
- A hidden skill loses its only route → guard (b) requires a by-ID consumer for every flagged skill.
- A deny pattern blocks the pipeline → patterns proven on the machine in #5309 (`--force-with-lease`, `bash -c`, absolute-path `rm -rf` still allowed).

## Trace
GATE 39961513 tier=light lint=n.a typecheck=n.a build=t unit=t e2e=n.a — Phase 1 red-by-design: (a) red naming all 17 unpinned skills, (b)(c)(4) green; build-registry --check `registry OK`; full bats suite 854/855 green (only (a) red); jq package.json + deploy/opencode.json green
GATE 3b4a538b tier=light lint=n.a typecheck=n.a build=t unit=t e2e=n.a — Phase 2: autoinvoke tests 4/4 green (17 flags pinned, no orphans), portability + trigger-collision green, build-registry --check `registry OK`, jq green
GATE 0e978678 tier=light lint=n.a typecheck=n.a build=t unit=t e2e=n.a — Phase 3: desc-check exit 0 (4 skills, 1049 chars removed), trigger-collision + autoresearch-protocol + default-behavior bats green, registry regenerated `registry OK`, jq green
GATE ffca3049 tier=light lint=n.a typecheck=n.a build=t unit=t e2e=n.a — Phase 4: jq asserts no bash action + no instructions key + both new skill allows, seven shell deny patterns in order, laya-guard + reconcile bats green, registry check + jq green
GATE ffca3049 tier=full lint=n.a typecheck=t build=t unit=t e2e=n.a — ticket exit gate: build-registry --check `registry OK`; node --check init/source/build-site green; jq package.json + deploy/opencode.json green; full bats suite 855/855 exit 0
- 2026-12-21 Step 9 review fix (orchestrator): the ≤ 300 cap had cut six route phrases from civiltekk-react-quality-skill (StrictMode double-execution, toast.promise leaks, revalidatePath/redirect swallowing, ssr:false hydration, stale useState from props, stale refs); rewritten as a lead + `Triggers:` list carrying all of them (612 → 453 chars). Checker (now judging the trigger list on the new description) exit 0, 895 chars removed across the four; registry regenerated, `--check` OK.
GATE (review fix) tier=full lint=n.a typecheck=n.a build=t unit=t e2e=n.a — registry --check OK; node --check clean; jq ok; bats tests/ 855/855.

# PLAN: Stop provisioning LEARNINGS, default auto-inject off, re-derive README counts

**Branch**: feat/751
**Issue**: https://github.com/darellchua2/civiltekk-skills/issues/751
**Base**: dev

## Acceptance Criteria

- [x] A dry run of `deploy/setup.sh` on a clean `$HOME` creates no `learnings/` directory and no `_index.md`
- [x] A fresh install doesn't inject a LEARNINGS manifest unless explicitly enabled
- [x] README reviewer-union and protocol counts match disk, guarded by a test
- [x] `bats tests/` green; no new tests beyond the guard

## AC reconciliation with the ticket's numbers

The ticket expects the reviewer-union count at both `README.md:112` and `:251`
(23 today), and 21 skills carrying the iteration protocol. Disk disagrees on
two of the three literals. The PLAN proceeds on disk, because the sync rule
(`civiltekk-documentation-sync-skill`, drift-audit) makes files on disk the
source of truth and sends the fix to the doc. The orchestrator confirms this
before the PR is opened; it is a two-character change plus one derivation line
if they rule otherwise.

| README literal | README says | Ticket expects | Disk, derived 2026-12-06 on `c42716c4` | What the literal measures |
|----------------|-------------|----------------|-----------------------------------------|---------------------------|
| `:112` review preset row | 26 | 23 | **21** | what `--preset review` installs: `resolveSelection` over the registry, presets and dependency map. The row's convention is the resolved install closure, fixed by #622 and already pinned by `tests/init.bats:80` ("4 agents + 21 skills"). It is not the reviewer union: the preset carries two skills no reviewer allows and omits the four that only `uiux-reviewer-subagent` allows. |
| `:251` #481 note | 26 | 23 | **23** | named `skill` allow rules across the 4 reviewer agents' frontmatter |
| `:356` iteration-protocol note | 29 | 21 | **22** | skills whose frontmatter carries `metadata.protocol: autoresearch-opt-in` (23 before #749; #749 removed two bearers and added one) |

No AC is downgraded. AC 3 asks that the counts match disk, and 21 / 23 / 22 is
what disk says. Open PR #738 edits skill descriptions only: it touches no
`protocol:` line and no `agents/` file, so none of the three depends on it.

## Dependency & Consumer Map

| Node (file/module) | Depends on (must precede) | Consumers (who depends on this) | Change risk |
|---------------------|---------------------------|---------------------------------|-------------|
| `deploy/setup.sh`: `show_help()` FILE LOCATIONS line (`:858`), the two `learnings` `PLAN_STEPS` entries in `build_plan()` (`:3930` skills-only, `:3959` full), `setup_learnings_dir()` (`:4744-4797`) | — | `run_plan()` in the same file; every deploy run (skills-only, quick, full); `tests/test_dry_run_leaks.bats:26-40` call the function directly (stale, removed in the same phase); `tests/test_skills_only_parity.bats` runs `build_plan; run_plan` and asserts plugins and the init shim only | low: a non-critical step is deleted; a real deploy stops creating `~/.config/opencode/learnings/` |
| `tests/test_dry_run_leaks.bats` | the `setup_learnings_dir` deletion | gate | low: two cases leave, four stay |
| `plugins/opencode-learnings-autoinject.ts` | — | OpenCode v2 local-plugin discovery: `deploy_plugins()` copies every `plugins/*` item, `.ts` files included, into `~/.config/opencode/plugins/`; the `/learnings*` commands; the `context` hook. The `npx` installer does not ship it. | medium: the default flips on to off for repos that keep a `LEARNINGS/` directory (MIGRATION note) |
| `plugins/opencode-learnings-autoinject.README.md`, `README.md:284`, `README.md:373`, `MIGRATION.md` | the two behavior changes | readers | low: prose that states the old default or the old provisioning |
| `README.md` count literals `:112`, `:251`, `:356` | — | `tests/test_count_drift.bats` (new derived guard); readers | low |
| `tests/test_count_drift.bats` | exported `parseFrontmatter` (`installer/build-registry.mjs`), the `installer/init.mjs` CLI in read mode (`--expand review`), `agents/*.md`, `skills/*/SKILL.md` | gate (CI `test` job runs this file) | low: derives through the repo's own tooling; no file in `installer/` changes |
| `~/.config/opencode/learnings/` (user-level directory: produced by `setup_learnings_dir()`, read by `plugins/opencode-learnings-autoinject.ts:75,178-179` when `LEARNINGS_AUTOINJECT_USER=on`) | the producer's deletion in 2.1 | the plugin's user-level scan | low: the reader already tolerates a missing directory (`buildSection` returns null, `:159`); a fresh install simply has nothing to scan |

Two cross-module edges exist and both are inspected. The plugin reads a
directory that `setup.sh` stops producing, and it already tolerates its
absence. The new guard reads installer exports without changing them. Every
caller of the deleted function is a test or the executor in the same file.

## Implementation Phases

_Every step MUST be atomic and carry rationale. Reject any step missing a "Why"._

### Phase 1: Guard the README's derived counts, then correct them

- [x] **1.1** Add to `tests/test_count_drift.bats` a `readme_derived_counts` derivation (review-preset closure, 4-reviewer union, protocol count), a `readme_derived_count_assert` helper pinning each number to its README phrase, the positive case `readme_reviewer_union_preset_closure_and_protocol_match_disk`, and the negative fixture `readme_derived_counts_guard_fails_on_each_drifted_literal`.
    — **Why:** three README literals, covering two quantities, drifted for months without a failing test. The guard must exist and be seen failing on today's README before the README is corrected, which is the only proof it catches this drift class. The fixture is part of the guard (#758: a derived guard carries its committed negative fixture).
    — **Done when:** on the unmodified README, `bats --tap tests/test_count_drift.bats` prints `not ok` for `readme_reviewer_union_preset_closure_and_protocol_match_disk`, `ok` for `readme_derived_counts_guard_fails_on_each_drifted_literal`, and `ok` for every case that exists today. Fails before the edit: the helper does not exist, and `README.md` carries 26 / 26 / 29 against a derivation of 23 / 21 / 22.
    — **Consumers affected:** gate only (CI `test` job runs this file).
    — **Done:** `readme_derived_counts` (prints 23 21 22 through `parseFrontmatter` and `resolveSelection`), `readme_derived_count_assert`, the positive case and a synthetic-README negative fixture added; on the unmodified README `bats --tap` printed `not ok 8 readme_reviewer_union_preset_closure_and_protocol_match_disk` and `ok 9 readme_derived_counts_guard_fails_on_each_drifted_literal`, the 7 earlier cases ok; files: `tests/test_count_drift.bats`; fixes: none
- [x] **1.2** Correct `README.md:112` from 26 to 21, `:251` from 26 to 23 and `:356` from 29 to 22, leaving each sentence otherwise untouched.
    — **Why:** the pinned phrases must stay stable so the guard keeps matching; only the number changes.
    — **Done when:** `bats --tap tests/test_count_drift.bats` reports 0 `not ok` (the case red in 1.1 turns `ok`), and `git diff --numstat -- README.md` prints `3 3 README.md` (three lines replaced, none added or removed). Fails before the edit: the positive case is `not ok` (evidence recorded in 1.1).
    — **Consumers affected:** README readers; `tests/test_count_drift.bats`.
    — **Done:** the three literals replaced, numbers only; `git diff --numstat -- README.md` printed `3 3 README.md`; `tests/test_count_drift.bats` 9 ok, 0 not ok; files: `README.md`; fixes: none

### Phase 2: Stop provisioning the LEARNINGS directory

- [x] **2.1** In `deploy/setup.sh`, delete the `learnings` plan step from the skills-only and the full branch of `build_plan`, delete `setup_learnings_dir()`, and drop the "Learnings directory" line from the FILE LOCATIONS block of `show_help()`. Keep the legacy-plugin cleanup loop in `deploy_plugins()` untouched.
    — **Why:** #748 retired LEARNINGS capture, yet every deploy still creates the directory and its `_index.md` template. The step and the function go together: neither has a caller left.
    — **Done when:** `bash -n deploy/setup.sh` passes; `grep -cE 'setup_learnings_dir|Set up learnings directory|Learnings directory:' deploy/setup.sh` prints 0; `grep -c 'learnings-autoinject.ts' deploy/setup.sh` still prints 2 (both cleanup loops); `grep -ci learnings deploy/setup.ps1` prints 0 (the thin launcher has no twin step, so there is nothing to edit). Fails before the edit: the first grep prints 4 (the summary line, the two plan entries and the function definition).
    — **Consumers affected:** `run_plan()` (one fewer non-critical step on the skills-only and full paths); every `deploy/setup.sh` run.
    — **Done:** the `learnings` plan step removed from both branches of `build_plan`, `setup_learnings_dir()` deleted with its blank line, the "Learnings directory" line dropped from `show_help()`; 58 deletions, 0 insertions; `bash -n` passes; the step-mention grep prints 0 (4 before), the legacy cleanup loop keeps both lines (2), `setup.ps1` has no twin (0); files: `deploy/setup.sh`; fixes: none
- [x] **2.2** Remove the two cases in `tests/test_dry_run_leaks.bats` that call the deleted function (`learnings_dry_run_writes_no_index`, `learnings_real_run_creates_index_positive_control`), mark the header's historical mention as retired with the function, and drop "learnings" from the membership comment at `tests/test_skills_only_parity.bats:5`.
    — **Why:** once the function is gone the first case passes without testing anything and the second fails; a deletion updates every referencing file in the same change.
    — **Done when:** `grep -c setup_learnings_dir tests/test_dry_run_leaks.bats` prints 0; `bats --tap tests/test_dry_run_leaks.bats tests/test_skills_only_parity.bats` reports 0 `not ok` and 8 `ok` (4 in each file; the first has 6 today). Fails before the edit: the grep prints 2.
    — **Consumers affected:** gate only. AC 1 is left with no automated pin (AC 4 forbids a new test); it is proven by the dry run in 4.1.
    — **Done:** both stale cases removed, the header names the retired pin, the parity comment no longer lists learnings; `grep -c setup_learnings_dir` prints 0 (2 before); the two suites 8 ok, 0 not ok; files: `tests/test_dry_run_leaks.bats`, `tests/test_skills_only_parity.bats`; fixes: one inverted edit re-inserted the two cases for a moment and was corrected before any gate ran, so the net diff removes each exactly once

### Phase 3: Default the auto-inject plugin off and document it

- [x] **3.1** In `plugins/opencode-learnings-autoinject.ts`, pass `false` as the `LEARNINGS_AUTOINJECT_DEFAULT` fallback, update the header comment, and make the `context`-hook gate read `if (!isOn(sessionID)) return;` so an event that carries no session id follows the global default too.
    — **Why:** a fresh install injects a manifest although nothing writes notes any more. The gate change is needed for the AC to hold on every path: with only the fallback flipped, the `sessionID &&` short-circuit still lets a session-less event inject (measured: 1 push).
    — **Done when:** `grep -cF "parseBoolEnv('LEARNINGS_AUTOINJECT_DEFAULT', false)" plugins/opencode-learnings-autoinject.ts` prints 1; `grep -cF 'if (sessionID && !isOn(sessionID)) return;' plugins/opencode-learnings-autoinject.ts` prints 0; `grep -cF 'if (!isOn(sessionID)) return;' plugins/opencode-learnings-autoinject.ts` prints 1; `grep -cF '(default: on)' plugins/opencode-learnings-autoinject.ts` prints 0; and the seven-scenario fake-context check of the real plugin (`/tmp/opencode/civ751-plugin-check.sh <repo>`, a run artifact that is not committed, per AC 4) reports 0 pushes with the env unset and for an event without a session id, 1 push with `LEARNINGS_AUTOINJECT_DEFAULT=on`, 1 after `/learnings-on`, 0 for a read-only agent, 0 after `/learnings-off`, 0 for a project without `LEARNINGS/`. Fails before the edit: the four greps print 0, 1, 0 and 1, and the check reports 1 push for the unset default and for the session-less event.
    — **Consumers affected:** OpenCode sessions in repos that keep a `LEARNINGS/` directory (manifest no longer injected unless enabled); the `/learnings*` commands (unchanged).
    — **Done:** fallback `false`, header comments aligned, gate reads `if (!isOn(sessionID)) return;` with `isOn(sessionID?: string)`; the four greps print 1 0 1 0 (0 1 0 1 before); the fake-context check passes 7 of 7 (env unset 0, `LEARNINGS_AUTOINJECT_DEFAULT=on` 1, `/learnings-on` 1, `/learnings-off` 0, no session id 0, read-only agent 0, no `LEARNINGS/` 0); the base plugin with only the fallback flipped was measured at 1 push for the session-less event, so the gate change is load-bearing; files: `plugins/opencode-learnings-autoinject.ts`; fixes: none
- [x] **3.2** Update the plugin README (`plugins/opencode-learnings-autoinject.README.md`: toggle heading, toggle table row, env-table default) and the two README paragraphs that state the old behavior (`README.md:284` says the default is on; `README.md:373` says `setup.sh` creates the user-level skeleton).
    — **Why:** prose that contradicts the shipped default is the same drift class this ticket fixes in the counts.
    — **Done when:** `grep -cE '\(default `on`\)|\| `LEARNINGS_AUTOINJECT_DEFAULT` \| `on` \|' plugins/opencode-learnings-autoinject.README.md` prints 0; `grep -cF 'LEARNINGS_AUTOINJECT_DEFAULT` (off)' README.md` prints 1; `grep -cF 'skeleton that `setup.sh` creates' README.md` prints 0; `grep -cF '## Toggle (enabled by default)' plugins/opencode-learnings-autoinject.README.md` prints 0. Fails before the edit: 2, 0, 1 and 1.
    — **Consumers affected:** readers.
    — **Done:** plugin README heading, toggle row and env-table default now say off; README `:284` says off by default and names the switch, README `:373` no longer says `setup.sh` creates the skeleton; the four greps print 0 1 0 0 (2 0 1 1 before); files: `plugins/opencode-learnings-autoinject.README.md`, `README.md`; fixes: the first `:284` wording put a clause inside the parentheses, so the pinned phrase did not match (grep printed 0); the wording was changed to the check, not the check to the wording
- [x] **3.3** Append a `#751` note to `MIGRATION.md`, after the `#748` note, in that file's appended-at-the-end order.
    — **Why:** users who still run `LEARNINGS/` lose auto-injection on upgrade and need the two opt-in switches spelled out.
    — **Done when:** `grep -n '^## .*(#751)$' MIGRATION.md` prints one line number greater than the `#748` heading's, and the note contains `LEARNINGS_AUTOINJECT_DEFAULT=on` and `/learnings-on`. Fails before the edit: the grep prints nothing.
    — **Consumers affected:** readers upgrading from an earlier release.
    — **Done:** note appended as the last section, heading at line 459 after the `#748` heading at 425; names `LEARNINGS_AUTOINJECT_DEFAULT=on` and `/learnings-on`; files: `MIGRATION.md`; fixes: none

### Phase 4: Verification

- [x] **4.1** Run the dry-run proof on a clean throwaway `HOME` for the three modes that carry the step today (`--skills-only --dry-run`, `--dry-run --yes`, `--quick --dry-run --yes`), then the full exit gate.
    — **Why:** AC 1 needs evidence on disk from the real script, and the push invariant needs a green `tier=full` memo on the final implementation commit.
    — **Done when:** the proof reports 0 transcript lines for the learnings step and an empty `find "$HOME" -name _index.md -o -name learnings` in all three modes; the full gate matches the baseline with 0 `not ok`. Fails before the edit: 17 transcript lines per mode (recorded on the base).
    — **Consumers affected:** none (verification).
    — **Done:** the proof ran on clean throwaway homes at `68bfb98f` in the three modes; each exits 0 with its plan completed, names no learnings step (0 transcript lines, 17 on the base) and an empty `find`; the plugin's 4 deploy lines remain; the exit gate on the same tree reports 64 files, 793 ok, 0 not ok, 1 skip; files: none; fixes: after a server restart the first attempt reported zero cases because nvm's bin dir had dropped from the session PATH; the harness now pins the toolchain and treats a missing runner as inconclusive

## Technical Notes

- Line numbers are those of `dev` at `c42716c4` and equal the ticket's.
- The deploy installs the plugin by default and keeps doing so: `deploy_plugins()` copies every `plugins/*` item into `~/.config/opencode/plugins/`, where OpenCode v2 glob-discovers `.ts` plugins. `deploy/opencode.json` lists only `opencode.browser`; the `npx` installer does not ship it. After this change a default deploy still copies the plugin, now inert until enabled, and `/learnings*` still register. For the PR material.
- The dry-run proof discriminates on the transcript, not on disk. Even on the base a dry run creates no `learnings/` directory: `mkdir` runs through `run_cmd` and the `_index.md` heredoc is `DRY_RUN`-gated. What changes is that the step disappears from the plan.
- Seen while proving, out of scope: `deploy/setup.sh --dry-run` is not write-free. `deploy_plugins()` runs plugin provision hooks as a bare `bash "$hook"` and never exports `DRY_RUN`, so `plugins/laya-guard/provision.sh` falls back to `false` and runs a real `npm install` into `~/.cache/laya-guard/`. Reported, not fixed (AC 4).
- Count-guard derivation: the reviewer union and the protocol count parse frontmatter with the exported `parseFrontmatter` from `installer/build-registry.mjs`; the preset closure is the installer's own `--expand review` output, a read mode that writes nothing, the same command `tests/init.bats:72` runs. The three are different quantities and are never collapsed into one number.
- The union is filtered to `effect: allow`, which is what the #481 note claims ("skill allows"). `build-registry.mjs` applies no effect filter; the two agree today because the reviewer agents carry no `skill` deny rule.
- The "primary-visible in lean" clause of the #481 note is not guarded: it is a membership claim, not a count. It holds today (all 23 union skills are in `deploy/skill-profiles.json`).

## Dependencies

None. Parallel work, no shared file: #750 edits `installer/init.mjs` and `tests/init.bats` (its `remove --dry-run` path; `resolveSelection` and the presets are untouched, verified on `origin/feat/750`); open PR #738 edits skill descriptions and `installer/registry.json`. No frontmatter changes here, so `node installer/build-registry.mjs --check` stays green without a registry regeneration.

## Risks & Mitigation

- Repos that still keep `LEARNINGS/` stop getting the manifest after upgrading. Mitigation: the MIGRATION note names both switches (`LEARNINGS_AUTOINJECT_DEFAULT=on`, `/learnings-on`); both are checked in 3.1.
- A `~/.config/opencode/learnings/` directory created by an earlier deploy stays behind. Nothing in this change deletes user data; the MIGRATION note says the directory is no longer managed and how to retire it.
- AC 1 has no regression test once the stale cases leave. Accepted under AC 4 and recorded as an open risk for the orchestrator: a plan-level absence case is about six lines if they want it.
- `installer/presets/pack-review.json` describes itself as "backed by the 8 Code Quality skills" while listing 15. Not a README count; left alone and reported.

## Trace

LOG Plan review (2026-12-06): triage selected the architecture reviewer (cross-module edge: the plugin reads the user-level directory `setup.sh` stops producing, tolerated at `buildSection`); no uiux reviewer, no frontend files. Review returned three Minors, applied to this PLAN before execution: the Consumer Map row for that edge, 1.2's `--numstat` check, 3.1's named check script. No structural finding, no re-review. Requirements gate: signal detected (AC 1 already passes on the base as written; AC 3's expected numbers are wrong on two of three literals); a spawned session has no question channel, so three gaps proceeded on documented defaults and are surfaced to the orchestrator. Overlap check: no shared file with #750 (`installer/init.mjs`, `tests/init.bats`) or open PR #738 (skill descriptions, `installer/registry.json`).
- GATE 08490c00 tier=light phase=1: lint=t (git diff --check) typecheck=n.a build=- unit=t (5 README-reading suites: 52 ok, 0 not ok) e2e=-
LOG Full gate for Phase 2: a deploy file changes (`deploy/setup.sh`), a critical-area anchor.
- GATE 1783cc65 tier=full phase=2: lint=t (git diff --check; bash -n; jq) typecheck=t (node --check x3) build=t (registry --check; npm pack --dry-run tarball guard) unit=t (all tests/*.bats: 791 ok, 0 not ok, 1 skip) e2e=n.a
- GATE 3ab40328 tier=light phase=3: lint=t (git diff --check) typecheck=n.a build=- unit=t (7 suites reading README.md or the plugins dir: 71 ok, 0 not ok) e2e=-
LOG Full gate at the ticket exit, unconditionally. The base moved first (#750 and #761 merged as da4e54f6) and the branch was rebased onto it: df0f8441→dbe44f6e, 08490c00→22cdeb89, 1783cc65→7c4187f9, 3ab40328→68bfb98f. The base gained only `installer/init.mjs`, `tests/init.bats` and `PLANS/PLAN-750.md`, so no count input moved and the two phase memos above name pre-rebase commits. Test arithmetic: the base went from 791 to 793 ok with its two new cases; this change is −2 + 2.
- GATE 68bfb98f tier=full phase=4: lint=t (git diff --check; bash -n; jq) typecheck=t (node --check x3) build=t (registry --check; npm pack --dry-run tarball guard) unit=t (all tests/*.bats: 793 ok, 0 not ok, 1 skip) e2e=n.a
LOG Step 9 review, fix round 1 of 2: no Critical or Major finding, direct callers all inspected. Two Minors fixed. The preset derivation first mirrored `loadPresets()` because `init.mjs` does not export it, and a mirror can drift silently from the installer; it now reads the installer's own `--expand review` output, which exits 2 on an unknown preset so the derivation fails closed. The MIGRATION note now says where to set the env var (the plugin reads it once, at load). The guard file went from 1 s to 2 s.
- GATE 889bae1e tier=full phase=4 (review-fix re-gate): lint=t (git diff --check; bash -n; jq) typecheck=t (node --check x3) build=t (registry --check; npm pack --dry-run tarball guard) unit=t (all tests/*.bats: 793 ok, 0 not ok, 1 skip) e2e=n.a

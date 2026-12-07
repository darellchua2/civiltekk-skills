# PLAN: test suite and headless setup.sh restart the live OpenCode service

**Branch**: feat/767
**Issue**: https://github.com/darellchua2/civiltekk-skills/issues/767
**Base**: dev

## Safety rule (overrides any skill instruction)

Running this repo's tests on this machine restarts the user's live OpenCode
service and kills every session, including the one implementing this ticket.
On this machine NEVER run: `bats` (any form), `deploy/setup.sh` /
`deploy/setup.ps1` / any installer, any `opencode` command, `npm test`,
`npx`, `node` test runners, or anything that executes test files. Allowed
static checks only: `bash -n`, `git diff --check`, rg/grep, file reads,
`python3 -I` text-only checks, reasoning over `git show`. The unit gate axis
is honestly `unit=ci` (hosted "Run bats tests"); never claim `unit=t`.

## Acceptance Criteria

- [x] **AC1** `deploy/setup.sh` runs `opencode service restart` ONLY on an
      interactive TTY (or explicit `OPENCODE_SETUP_RESTART=always`); headless
      runs print the manual `opencode service restart` instruction instead —
      at BOTH sites (`deploy_plugins()` and the #573 block in
      `setup_provider_credentials()`).
- [x] **AC2** One tri-state env var `OPENCODE_SETUP_RESTART` (`auto` default:
      TTY decides; `never`: never restart, always print the instruction;
      `always`: restart even headless) is honored by BOTH restart sites,
      documented in `show_help()` and README, and keeps every existing pinned
      log string intact (`[DRY-RUN] Would restart the opencode background
      service (plugin set changed)`, `Plugin set changed - activate with:
      opencode service restart`, `live opencode sessions will be interrupted`).
- [x] **AC3** The whole bats suite runs against a recording `opencode` stub
      first on PATH, installed by `tests/setup_suite.bash`, which also exports
      `OPENCODE_SETUP_RESTART=never`; `teardown_suite` FAILS the run if the
      stub was ever called with `service`. CI's test step runs `bats tests/`
      (one run, one guard report). bats loads the suite file for file
      arguments too — it resolves `setup_suite.bash` from the argument's
      directory — so single-file runs like `bats tests/foo.bats` are guarded
      as well.
- [x] **AC4** A static pin test proves every `restart_cmd=(opencode service
      restart)` execution site in `deploy/setup.sh` sits in a function gated
      by `service_restart_allowed` (which itself carries `[ ! -t 0 ]`, the
      `OPENCODE_SETUP_RESTART` handling and the DRY-RUN preview). The pin
      FAILS against `origin/dev:deploy/setup.sh`.
- [x] **AC5** Restart-path tests are TTY-independent: the two provider restart
      tests pin the branch explicitly with `always`; a new provider test pins
      the headless instruction with `never`; `test_plugin_activation.bats`
      pins `never` in `setup()` and gains an `always` branch test. A
      positive-control test proves the suite guard itself fails a nested
      `service`-calling fixture.
- [ ] **AC6** Static gates pass locally: `bash -n` on every touched shell
      file, `git diff --check`, the pin logic verified (via `python3 -I` text
      check) against both the new tree and `git show origin/dev:deploy/setup.sh`.
      Hosted CI ("Run bats tests") is the unit gate and runs green.
      _(AC6 stays open until the orchestrator's hosted CI run: the
      no-local-tests rule makes `unit=ci` a deferred axis — every local leg
      of this AC is green, the hosted bats run is the remaining evidence.)_

## Dependency & Consumer Map

| Node (file/module) | Depends on (must precede) | Consumers (who depends on this) | Change risk |
|---------------------|---------------------------|---------------------------------|-------------|
| `deploy/setup.sh` → new `service_restart_allowed()` | — | `deploy_plugins()`, `setup_provider_credentials()` (#573 block) | med |
| `deploy/setup.sh` → `deploy_plugins()` restart block | `service_restart_allowed()` | `tests/test_plugin_activation.bats` (4 existing tests pin exact strings), interactive users | med |
| `deploy/setup.sh` → #573 restart block (`setup.sh:4517-4542`) | `service_restart_allowed()` | `tests/test_provider_credentials.bats` (`changed_key_reseeds_and_restarts_with_announcement`, `fresh_seed_restarts_service_with_announcement`, `verification_runs_via_opencode_when_installed`), live opencode sessions | **high** (this is the ticket's hazard) |
| `tests/setup_suite.bash` (new) | CI step switching to `bats tests/` | every `tests/*.bats` file; `tests/test_provider_credentials_isolation.bats` (nested run unaffected — it carries its own stub) | med |
| `.github/workflows/release.yml` → "Run tests" step | — | every PR's CI verdict | med |
| `tests/test_provider_credentials.bats` | Phase 1 gate semantics | `tests/test_provider_credentials_isolation.bats` wrapper | low |
| `tests/test_plugin_activation.bats` | Phase 1 gate messages (strings preserved) | — | low |
| `tests/test_restart_gating_pin.bats` (new) | Phase 1 structure | CI regression guard for future restart call sites | low |
| `tests/test_restart_guard.bats` (new) | `tests/setup_suite.bash` + `bats` on PATH | proves the guard works | low |
| `deploy/setup.sh` → `show_help()`, `README.md` | Phase 1 (var exists) | users; `tests/test_help_parity.bats` (pins flag arms only — env-var doc lines are safe) | low |

**Consumer-Map note for review triage:** all consumers are in-repo
(setup.sh ↔ its own bats files ↔ CI workflow); no cross-module consumers
beyond the repo, so no architecture review is selected (Step 7 records this).

## Implementation Phases

_Every step is atomic and carries rationale. Commit-per-phase; subjects
Conventional, ≤72 chars._

### Phase 1: gate both restart sites in `deploy/setup.sh`

- [x] **1.1** Add `service_restart_allowed()` helper immediately before
      `deploy_plugins()`: takes a reason string; order = `never` → `DRY_RUN`
      → `always` → `[ ! -t 0 ]` → announce + allow. DRY-RUN check sits BEFORE
      the `never`/`always` overrides so a dry run always previews and never
      executes. Messages (reusing `${reason^}` for the headless line):
      never → the same line as headless (CI round 1 merged the two, so
      the pre-#767 `Plugin set changed - activate with:` pin holds); dry →
      `[DRY-RUN] Would restart the opencode background service (<reason>)`;
      headless → `<Reason> - activate with: opencode service restart
      (restarts interrupt live opencode sessions)`; allow → announce
      `Restarting opencode background service (<reason>) - live opencode
      sessions will be interrupted`.
    — **Why:** one policy function = both sites stay in sync (the ticket's
      fix-shape asks for the deploy_plugins pattern applied to the #573 site;
      a copy-paste gate would drift again).
    — **Done when:** `rg -n "service_restart_allowed" deploy/setup.sh` finds
      the definition plus two call sites, and `bash -n deploy/setup.sh`
      passes.
    — **Consumers affected:** `deploy_plugins()`, #573 block (both rewire in
      1.2/1.3).
    — **Done:** helper added at setup.sh:3564 with never→DRY_RUN→always→TTY
      order (DRY first so a dry run always previews); files: deploy/setup.sh;
      fixes: none
- [x] **1.2** Rewire `deploy_plugins()`'s restart block through the helper,
      keeping the existing `changed` check and `command_exists opencode`
      warn-first structure; reason string `plugin set changed` so the
      DRY-RUN and headless messages stay byte-identical to today.
    — **Why:** the plugin site must honor the same env var (AC2 says BOTH
      sites) and its exact output strings are pinned by
      `test_plugin_activation.bats`.
    — **Done when:** the body between `if [ "$changed" != true ]` and the
      final `return 0` contains `service_restart_allowed "plugin set changed"`
      and the `restart_cmd` execution is inside its `if`; `bash -n` passes.
    — **Consumers affected:** `test_plugin_activation.bats` (strings
      preserved — no test edits needed for the existing four).
    — **Done:** restart block gated via `service_restart_allowed "plugin set
      changed"` (setup.sh:3666); reason templates keep the pinned DRY-RUN and
      headless strings byte-identical at runtime; files: deploy/setup.sh;
      fixes: none
- [x] **1.3** Rewire the #573 block in `setup_provider_credentials()`
      (`deploy/setup.sh:4517-4542`): keep `command_exists opencode` + the
      `export ZAI_API_KEY` comment; replace the inline DRY-RUN/else-restart
      fork with `if service_restart_allowed "env pickup for {env:} MCP vars";
      then <exec + success/warn logs>; fi`; reason keeps today's DRY-RUN text
      byte-identical.
    — **Why:** this ungated fork is the actual bug — a headless key-seed run
      restarted the live service (#767 hazard).
    — **Done when:** the block contains no bare `"${restart_cmd[@]}"` exec
      outside the helper gate; `rg -n "restart_cmd" deploy/setup.sh` shows
      exactly 2 assignments; `bash -n` passes.
    — **Consumers affected:** provider restart tests (Phase 2 updates their
      branch selection).
    — **Done:** #573 fork gated via `service_restart_allowed "env pickup for
      {env:} MCP vars"` (setup.sh:4560); grep counts exactly 2
      `restart_cmd=(opencode service restart)` assignments; files:
      deploy/setup.sh; fixes: none
- [x] **1.4** Run the static gate (`bash -n deploy/setup.sh`,
      `git diff --check`, `rg` pin greps), append the GATE memo to
      `## Trace`, commit
      `fix(deploy): tty-gate both opencode service restart sites` (body:
      Refs #767) and push.
    — **Why:** the phase boundary is the commit unit the pipeline gates on.
    — **Done when:** commit exists on `feat/767` with only `deploy/setup.sh`
      changed; GATE memo names that SHA.
    — **Consumers affected:** none (tests catch up in Phase 2 — intermediate
      commit is knowingly CI-red; see Risks).
    — **Done:** static gate green (bash -n OK, git diff --check OK, helper +
      2 call sites + exactly 2 restart_cmd assignments); files:
      deploy/setup.sh, PLANS/PLAN-767.md; fixes: none

### Phase 2: make the restart-path tests TTY-independent

- [x] **2.1** In `tests/test_provider_credentials.bats`, add
      `OPENCODE_SETUP_RESTART=always` to the child-bash preamble of
      `changed_key_reseeds_and_restarts_with_announcement` and
      `fresh_seed_restarts_service_with_announcement` (assertions unchanged:
      exactly the `service restart` call recorded, announcement printed).
    — **Why:** with the Phase 1 gate, a bare headless run no longer
      restarts — CI would fail these tests; `always` pins the interactive
      branch deterministically (AC5).
    — **Done when:** both tests contain the override; no other test in the
      file relies on TTY state.
    — **Consumers affected:** `test_provider_credentials_isolation.bats`
      wrapper still passes (nested env inherits, child override wins).
    — **Done:** `OPENCODE_SETUP_RESTART=always` added to both restart tests
      (bats file lines 183/203); files: tests/test_provider_credentials.bats;
      fixes: none
- [x] **2.2** Add provider test
      `headless_seed_prints_instruction_and_never_restarts`: fresh temp HOME +
      `ZAI_API_KEY`, stubbed `command_exists(){ return 0; }` + recording
      `opencode()` function, `OPENCODE_SETUP_RESTART=never` → asserts output
      contains `activate with: opencode service restart`, output does NOT
      contain `Restarting opencode background service`, no calls file.
    — **Why:** pins the new headless contract (AC1) without depending on CI's
      TTY state.
    — **Done when:** `rg -n "headless_seed_prints_instruction_and_never_restarts" tests/test_provider_credentials.bats` matches.
    — **Consumers affected:** none.
    — **Done:** test added after `fresh_seed_restarts_service_with_announcement`
      (bats file line ~211): asserts the instruction, no restart announce, no
      calls file, seed still written; files:
      tests/test_provider_credentials.bats; fixes: none
- [x] **2.3** In `tests/test_plugin_activation.bats` `setup()`, add
      `export OPENCODE_SETUP_RESTART=never` (existing four tests become
      TTY-independent — safe on dev terminals too), and add a test
      `always_overrides_headless_restart_attempted_via_stub`: fresh deploy →
      `OPENCODE_SETUP_RESTART=always run_deploy_plugins` → CALLS file contains
      `service restart`, output contains `live opencode sessions will be
      interrupted`.
    — **Why:** AC2 requires the plugin site's `always` branch to be pinned
      too; `never` in `setup()` removes the latent dev-terminal flake where
      a real restart fired.
    — **Done when:** `rg -n "OPENCODE_SETUP_RESTART" tests/test_plugin_activation.bats`
      shows the setup export and the new test.
    — **Consumers affected:** none.
    — **Done:** setup() exports never (line 25); new `always` branch test
      appends the restart to CALLS and asserts the announce; files:
      tests/test_plugin_activation.bats; fixes: none
- [x] **2.4** Static gate + commit
      `test(deploy): make restart-path tests tty-independent` (Refs #767),
      push.
    — **Why:** keeps the test-harness concern a separate atomic commit per
      the ticket's commit plan.
    — **Done when:** commit contains only the two bats files; GATE memo
      appended.
    — **Consumers affected:** none.
    — **Done:** gate green (grep pins for always/never overrides, brace
      balance 47/47 and 10/10, git diff --check); files: both bats files,
      PLANS/PLAN-767.md; fixes: none

### Phase 3: whole-suite `opencode` stub guard + CI directory run

- [x] **3.1** Add `tests/setup_suite.bash`: `mktemp -d` stub dir; recording
      `opencode` stub (appends `"$*"` to `$OPENCODE_GUARD_CALLS`; a
      `service` first arg also appends to `$OPENCODE_GUARD_VIOLATIONS` and
      echoes a loud `SUITE GUARD VIOLATION (#767)` to stderr; exits 0);
      `export PATH="$stub:$PATH"`; `export OPENCODE_SETUP_RESTART=never`;
      `teardown_suite` fails the run when the violations file is non-empty
      and always cleans the stub dir.
    — **Why:** the suite must never reach a real `opencode` (AC3); the stub
      is the real guard because `[ -t 0 ]` is unpredictable under bats.
    — **Done when:** `bash -n tests/setup_suite.bats`… `bash -n
      tests/setup_suite.bash` passes and `rg -n "OPENCODE_GUARD_VIOLATIONS"
      tests/setup_suite.bash` matches.
    — **Consumers affected:** every bats file (stub shadows a real binary;
      per-test PATH preps still win because they prepend later).
    — **Done:** guard written with both layers (recording stub + suite-wide
      never export) and a failing teardown_suite; `bash -n` passes, 6
      violations-file references; files: tests/setup_suite.bash; fixes: none
- [x] **3.2** Add `tests/test_restart_guard.bats`: positive control — build a
      temp suite dir with a copy of `setup_suite.bash` + a fixture `.bats`
      that calls `opencode service restart` → run `bats "$dir"` → assert
      non-zero exit and `SUITE GUARD VIOLATION` in output; negative control —
      fixture calling `opencode --version` only → assert exit 0.
    — **Why:** a guard nobody tests is a guard that silently rots (AC5).
    — **Done when:** both @test blocks exist and only shell/awk text checks
      are used to build fixtures (no bats run outside the test).
    — **Consumers affected:** none.
    — **Done:** both controls written (violating fixture → non-zero exit +
      SUITE GUARD VIOLATION in output; harmless fixture → exit 0), bats-on-
      PATH skip guard included; files: tests/test_restart_guard.bats;
      fixes: none
- [x] **3.3** Switch `.github/workflows/release.yml` "Run tests" step from the
      per-file `for f in tests/*.bats; do bats "$f"; done` loop to a single
      `bats tests/` invocation, with a comment stating the true reason (see
      the round-2 correction below).
    — **Why:** one run = one suite-scoped guard report (a single
      `teardown_suite` verdict) instead of one per file; bats loads
      `setup_suite.bash` for file arguments too (verified in
      `libexec/bats-core/bats` at the vendored commit), so the guard works
      for single-file local runs either way. Same file set (top-level
      `*.bats`, no recursion), exit code still fails the job.
    — **Done when:** `rg -n "bats tests/" .github/workflows/release.yml`
      matches and the for-loop is gone.
    — **Consumers affected:** every PR CI run.
    — **Done:** single `bats tests/` invocation with the rationale comment;
      the per-file loop removed (grep count 0); files:
      .github/workflows/release.yml; fixes: round-2 comment correction
      (the original comment claimed directory runs were required for the
      guard to load — false, see Trace)
- [x] **3.4** Static gate + commit
      `test(deploy): run the suite against a recording opencode stub`
      (Refs #767), push.
    — **Why:** separate commit for the harness switch per the ticket.
    — **Done when:** commit contains `tests/setup_suite.bash`,
      `tests/test_restart_guard.bats`, `release.yml`; GATE memo appended.
    — **Consumers affected:** none.
    — **Done:** gate green (bash -n setup_suite.bash OK, diff-check OK,
      `bats tests/` present, for-loop gone); files: tests/setup_suite.bash,
      tests/test_restart_guard.bats, .github/workflows/release.yml,
      PLANS/PLAN-767.md; fixes: none

### Phase 4: static pin on the gate structure

- [x] **4.1** Add `tests/test_restart_gating_pin.bats`: awk extracts every
      function in `deploy/setup.sh` whose body contains
      `restart_cmd=(opencode service restart)`; asserts (a) exactly 2 such
      functions, (b) each also calls `service_restart_allowed`, (c) the
      `service_restart_allowed` body contains `[ ! -t 0 ]`,
      `OPENCODE_SETUP_RESTART` and the DRY-RUN preview branch.
    — **Why:** the pin is the regression tripwire for future call sites
      (AC4); grep/awk only, matching the repo's established pin style.
    — **Done when:** the file's assertions are all awk/grep text checks; the
      2-site count matches the Phase 1 tree.
    — **Consumers affected:** future edits to `deploy/setup.sh` restart
      plumbing.
    — **Done:** three pin tests written (exact-2-sites, known-pair + gate
      calls, gate-carries-TTY/env/DRY); all awk/grep; files:
      tests/test_restart_gating_pin.bats; fixes: none
- [x] **4.2** Prove the pin would fail on the pre-fix tree: run the same awk
      logic (via a `python3 -I` text script, no bats) against
      `git show origin/dev:deploy/setup.sh` and record the failure output in
      the Trace.
    — **Done when:** the recorded output shows the pin's failure reasons on
      origin/dev (missing `service_restart_allowed`, missing TTY gate).
    — **Why:** a pin that never demonstrably fails pins nothing.
    — **Consumers affected:** none.
    — **Done:** python3 -I mirror-check: working tree PASS; origin/dev FAIL
      with 3 reasons (helper missing, both sites ungated) — recorded in
      Trace; files: none; fixes: none
- [x] **4.3** Static gate + commit
      `test(deploy): pin every opencode service restart site behind the gate`
      with `Closes #767` in the body (last implementation commit), push.
    — **Why:** the ticket's close keyword rides the final implementation
      commit so the squash-merge closes the issue.
    — **Done when:** commit contains only the pin test; GATE memo appended.
    — **Consumers affected:** none.
    — **Done:** gate green (pin-proof PASS/FAIL above, git diff --check);
      files: tests/test_restart_gating_pin.bats, PLANS/PLAN-767.md;
      fixes: none

### Phase 5: document the restart policy

- [x] **5.1** `show_help()` (`deploy/setup.sh:589+`): add an ENVIRONMENT
      note documenting `OPENCODE_SETUP_RESTART=auto|always|never` (auto =
      interactive TTY only; never = print the manual command; always =
      restart even headless — deliberate automation only). No flag-arm
      changes, so `test_help_parity.bats` is untouched by construction.
    — **Why:** AC2 — the knob must be discoverable where the repo documents
      behavior.
    — **Done when:** `rg -n "OPENCODE_SETUP_RESTART" deploy/setup.sh` shows
      the helper AND the help text.
    — **Consumers affected:** users reading `--help`.
    — **Done:** ENVIRONMENT section added to show_help before EXAMPLES
      (setup.sh:713) documenting auto/never/always; files: deploy/setup.sh;
      fixes: none
- [x] **5.2** README: one short paragraph in the setup section noting the
      restart policy and the env var (headless runs print the manual
      `opencode service restart` instruction; `always`/`never` override).
    — **Done when:** `rg -n "OPENCODE_SETUP_RESTART" README.md` matches.
    — **Why:** README is the repo's primary doc surface.
    — **Consumers affected:** users.
    — **Done:** #573 multi-agent-detection paragraph amended with the
      TTY-gate + override policy; files: README.md; fixes: none
- [x] **5.3** Static gate (now also `bash -n deploy/setup.sh` after the help
      edit) + commit `docs(deploy): document the opencode restart policy`
      (Refs #767), push.
    — **Why:** docs ride their own commit per the ticket's commit plan and
      the phase carries the ticket exit gate (full static set).
    — **Done when:** commit contains `deploy/setup.sh` help block + README
      hunk; final GATE memo appended (ticket exit gate = full static set).
    — **Consumers affected:** none.
    — **Done:** gate green (bash -n deploy/setup.sh OK, diff-check OK, help
      + README pins match); files: deploy/setup.sh, README.md,
      PLANS/PLAN-767.md; fixes: none

## Technical Notes

- Gate semantics (Phase 1 helper `service_restart_allowed`), evaluation order
  matters: `never` → `DRY_RUN` → `always` → `[ ! -t 0 ]` → announce/allow.
  Dry-run beats every override so previews stay previews; `always` beats the
  TTY check so tests and deliberate automation can pin the restart branch.
- Message strings preserved byte-identical from today: DRY-RUN previews
  (both reasons), `Plugin set changed - activate with: opencode service
  restart …`, the announce line `Restarting opencode background service
  (<reason>) - live opencode sessions will be interrupted`, and both
  success/failure logs. `${reason^}` capitalizes the reason for the headless
  line so `plugin set changed` renders exactly as today's pinned string.
- The stub shadows a real `opencode` for `command_exists` (true instead of
  CI's current false). Survey done on origin/dev: NO test pins an
  opencode-absence string; full-`main` tests stub `command_exists` themselves
  or run `--dry-run`; flavor/doctor tests prepend their own PATH; provider
  tests stub `command_exists` or define `opencode()` functions. Empty stub
  output ≈ CI's current "binary absent" output (127 → empty), so
  output-parsing tests see the same text.
- `deploy/setup.ps1` has NO restart logic (grep: only installer comments) —
  PS1 side is out of scope, nothing to gate.
- `tests/test_helper/common.bash` is loaded by zero test files — it stays
  untouched; the suite seam is `setup_suite.bash`.
- Nested-bats interplay (corrected in review round 2): bats resolves
  `setup_suite.bash` from the argument's dirname for FILE arguments too
  (`libexec/bats-core/bats` at the vendored commit), so
  `test_provider_credentials_isolation.bats`'s single-file nested run DOES
  load the real `tests/setup_suite.bash` — whose stub then shadows the
  wrapper's `fake_bin` and made the wrapper's any-call detection vacuous.
  Fix: the suite stub touches `$UNEXPECTED_OPENCODE_CALL` on every
  invocation when that variable is set, restoring the wrapper's detection
  while keeping the `service`-violation path intact.
  `test_restart_guard.bats` nests runs on a TEMP DIR holding a copy of
  `setup_suite.bash` — self-contained: the inner (copied) stub shadows the
  outer one, fixture calls hit the inner stub, and violations land in the
  inner run's own file, so the outer guard is untouched.
- Vendored bats-core (submodule, 2026-02 master) and dev bats 1.13 both
  support `setup_suite`/`teardown_suite`; CI uses the vendored copy
  (`submodules: true`).

## Dependencies

- None external. No `blocked-by:` in the ticket body.

## Risks & Mitigation

- **Suite-wide stub flips `command_exists opencode`** (false → true in CI):
  surveyed origin/dev tests — no absence-string pins; main-flow tests
  self-stub; flavor tests own their PATH. Residual unknown paths surface in
  hosted CI; the return block lists this as the main thing CI must prove.
  **Mitigation:** stub exits 0 with empty output (matches today's
  binary-absent output shape).
- **Intermediate commits are CI-red** (Phase 1 changes gate semantics before
  Phase 2 fixes the tests): ticket's commit plan explicitly splits them.
  **Mitigation:** PR-level CI watches the final state; return block states
  which files to read if red.
- **`teardown_suite` support**: needs bats ≥ 1.7 — vendored submodule is
  2026 master; dev has 1.13. **Mitigation:** none needed.
- **Guard self-test runs nested bats**: requires `bats` on PATH — CI exports
  the vendored bin before the step; dev installs name bats 1.13.
  **Mitigation:** the test skips with a clear message if `command -v bats`
  fails.

## Trace

(appended per phase by the executor; newest last)

- GATE (phase 1, tree of `fix(deploy): tty-gate both opencode service restart
  sites`) tier=light lint=t(bash -n deploy/setup.sh; git diff --check; rg:
  helper + 2 call sites; grep: exactly 2 restart_cmd assignments)
  typecheck=n.a build=n.a unit=ci(hosted bats deferred — no-local-tests rule)
  e2e=n.a
- GATE (phase 2, tree of `test(deploy): make restart-path tests
  tty-independent`) tier=light lint=t(grep pins for OPENCODE_SETUP_RESTART
  overrides; python3 -I brace-balance on both bats files; git diff --check)
  typecheck=n.a build=n.a unit=ci(hosted bats deferred — no-local-tests rule)
  e2e=n.a
- GATE (phase 3, tree of `test(deploy): run the suite against a recording
  opencode stub`) tier=light lint=t(bash -n tests/setup_suite.bash; git diff
  --check; grep pins: `bats tests/` present, per-file loop gone,
  OPENCODE_GUARD_VIOLATIONS wired, 2 guard controls) typecheck=n.a build=n.a
  unit=ci(hosted bats deferred — no-local-tests rule) e2e=n.a
- LOG phase 4 pin proof (python3 -I mirror of the pin logic, no bats): working
  tree PASS; `git show origin/dev:deploy/setup.sh` FAIL — "service_restart_allowed()
  missing", "deploy_plugins: restart site not gated", "setup_provider_credentials:
  restart site not gated". A pin that never demonstrably fails pins nothing.
- LOG exit gate (tree of `docs(deploy): document the opencode restart policy`):
  full static set green — bash -n deploy/setup.sh + tests/setup_suite.bash;
  branch-wide git diff --check; pin mirror PASS; secrets scan clean (public
  repo); unit=ci deferred to hosted CI per the no-local-tests rule.
- LOG code review (inline, code-review-inline-skill, range
  origin/dev...feat/767, 9 files): 0 Critical, 1 Major, 3 NOTE. Major: the
  helper's `${reason^}` is the FIRST bash-4-only expansion in setup.sh —
  macOS ships bash 3.2 (a supported platform: Desktop .dmg route), where the
  headless gate would die on a bad substitution. Fixed by a portable
  `tr '[:lower:]' '[:upper:]'` capitalize; renders verified byte-identical
  for both reasons. NOTEs (no action): gate function prints by design
  (messages stay in sync via one owner); nested-bats guard controls
  skip-guarded when bats is absent; suite-wide stub flips
  `command_exists opencode` — surveyed, no absence pins, CI proves.
- GATE (review fix, tree of `fix(deploy): avoid bash-4 expansion in the
  restart gate`) tier=full lint=t(bash -n deploy/setup.sh + tests/setup_suite.bash;
  git diff --check; pin mirror PASS; `${reason^}` grep: comment-only match at
  setup.sh:3592; headless-line render check for both reasons; secrets scan
  clean) typecheck=n.a build=n.a unit=ci(hosted bats deferred —
  no-local-tests rule) e2e=n.a
- GATE 26d50425 tier=full lint=t(bash -n deploy/setup.sh + tests/setup_suite.bash;
  git diff --check origin/dev...feat/767; python3 -I pin mirror PASS;
  secrets scan clean) typecheck=n.a build=n.a unit=ci(hosted "Run bats tests"
  deferred to the PR — the no-local-tests rule bars running the suite on the
  dev machine; every local static axis green on this tree) e2e=n.a
- LOG review round 2 (orchestrator findings on ffcc9578), all three fixed:
  Major 1 — the claim "bats loads setup_suite.bash only on directory runs"
  was FALSE: libexec/bats-core/bats (read at the vendored commit d9faff0d and
  the local install, lines ~476-485) resolves the suite file from each
  argument's dirname for FILE arguments too. Corrected in the release.yml
  comment, the tests/setup_suite.bash header, the test_restart_guard.bats
  header, and this PLAN (AC3, step 3.3 Why/Done, Technical Notes bullet);
  `git grep` shows no remaining false claim (the one "never loads" hit is a
  pre-existing plugin comment at setup.sh:3617, unrelated).
  Major 2 — the corrected loading rule made the #766 isolation wrapper
  vacuous: its nested single-file run loads the real tests/setup_suite.bash,
  whose stub shadows the wrapper's fake_bin. Fixed: the suite stub touches
  UNEXPECTED_OPENCODE_CALL on every invocation when set, so the wrapper
  again fails on ANY opencode call (python3 -I wiring proof: 9/9 PASS,
  recorded above the gate) while `service` still fails via teardown_suite.
  Sweep: only two nested-bats sites exist; test_restart_guard.bats nests on
  a temp-dir COPY (self-contained, inner stub shadows outer, own violations
  file) — unaffected. Minor 3 — the deploy_plugins docblock had dangled
  above the helper; moved back to origin/dev's placement (directly above
  deploy_plugins() {), the helper introduced by its own #767 comment.
  Commits: 4f89f0e9 fix(tests), 8880f961 docs, c7c68633 style(deploy).
- GATE 4f89f0e9 tier=full lint=t(bash -n deploy/setup.sh +
  tests/setup_suite.bash; git diff --check origin/dev...HEAD; python3 -I pin
  mirror PASS; docblock-layout checks PASS; isolation-wiring proof 9/9 PASS;
  false-claim sweep clean (one pre-existing unrelated hit); secrets scan
  clean) typecheck=n.a build=n.a unit=ci(hosted "Run bats tests" deferred to
  the PR — no-local-tests rule; tip tree c7c68633 adds comment-only docs on
  top of this tree) e2e=n.a
- GATE b418a546 tier=full lint=t(bash -n deploy/setup.sh + tests/setup_suite.bash; git diff --check; python3 -I pin mirror PASS: [ ! -t 0 ], OPENCODE_SETUP_RESTART and the DRY-RUN branch in the gate, 2 restart_cmd sites) typecheck=n.a build=n.a unit=ci e2e=n.a (CI round 1 fixes by the orchestrator: hosted run 0b8da6a0 failed 571/607/608/666; never now shares the headless line, 607 asserts only the restart call, teardown_suite carries the guard marker. Hosted "Run bats tests" is the unit evidence for this SHA)

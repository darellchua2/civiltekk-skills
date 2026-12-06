# PLAN: setup.sh stops logging the Z.AI key; --dry-run keeps provision hooks dry

**Branch**: feat/763
**Issue**: https://github.com/darellchua2/civiltekk-skills/issues/763
**Base**: dev (3e65dbc5)

## Acceptance Criteria

- [ ] No key value reaches the setup log, stdout or stderr on the run that first writes the shell-profile line — real run or `--dry-run`
- [ ] A real (non-dry) run still appends the export line to the shell profile
- [ ] Under `--dry-run`, provision hooks receive DRY_RUN, AUTO_ACCEPT and REPO_DIR; the laya-guard hook prints its plan and writes nothing (`~/.cache/laya-guard` absent)
- [ ] Both defects pinned in `tests/test_dry_run_leaks.bats`; every other suite matches the recorded baseline
- [ ] Sweep documented: no other secret-shaped value reaches a logging surface in `deploy/setup.sh`, `deploy/setup.ps1`, `deploy/setup.cmd`

## Defect re-validation (Step 5, on base 3e65dbc5)

Both defects exist at the ticket's cited lines, re-located on this base:

1. The command runner logs `Executing: $*` at `deploy/setup.sh:1329` through
   `log()` (`:406`), which writes **every** level to `$LOG_FILE`
   (`~/.opencode-setup.log`, `:92`) — DEBUG is suppressed only on the
   terminal. The profile step (`:4830`) hands the key value to that runner
   inside its command string, so the first run that adds the key copies the
   value into the log. Under `--dry-run` the same string is echoed to stdout
   (`:1332`).
2. `deploy_plugins()` runs each hook bare (`bash "$hook"`, `:3603`) without
   exporting anything; `DRY_RUN=false` (`:338`) is a plain assignment, so the
   comment at `:3594` ("Env (DRY_RUN/AUTO_ACCEPT/REPO_DIR) passes through")
   is false today. `plugins/laya-guard/provision.sh` defaults `DRY_RUN` to
   false and performs a real `mkdir` + copy + `npm install` into
   `~/.cache/laya-guard/` during a preview.

## Dependency & Consumer Map

| Node (file/module) | Depends on (must precede) | Consumers (who depends on this) | Change risk |
|---------------------|---------------------------|---------------------------------|-------------|
| `deploy/setup.sh` `run_cmd()` (`:1328`) | — | every `run_cmd` call site in the file (copies, removals, service restart, single-string evals); behavior unchanged for all of them — the fix removes one call site's secret-bearing argument, not the runner | low |
| new profile-append helper beside `setup_shell_vars()` (`:4799`) | `DRY_RUN`, `ZAI_API_KEY`, `SHELL_CONFIG_FILE` globals; `create_backup` runs before it in the same branch | `setup_shell_vars()` only (Linux branch, `:4830`) | low |
| `deploy/setup.sh` `deploy_plugins()` hook loop (`:3597-3610`) | the hook contract comment (`:3594`); DRY_RUN/AUTO_ACCEPT/REPO_DIR globals | every `plugins/*/provision.sh` (laya-guard today, the convention's first consumer); full/quick/skills-only deploy runs; future plugin authors reading the contract comment | medium: the pass-through must deliver identical values in real runs — hooks previously saw an empty environment for these three |
| `plugins/laya-guard/provision.sh` | the env arriving (`DRY_RUN`, `AUTO_ACCEPT`, `REPO_DIR`, all optional) | the hook loop; standalone runs (`bash plugins/laya-guard/provision.sh`); Node ≥ 24 + npm + Linux gates upstream of every write | low: no file change — it already honors all three |
| `tests/test_dry_run_leaks.bats` | the two fixes | gate (CI `test` job runs every `tests/*.bats`) | low: six cases added, four existing cases untouched |
| `tests/fixtures/provision-hook-env/` | the hook contract | the fixture pin only | low: new fixture dir, no existing consumer |
| `deploy/setup.ps1`, `deploy/setup.cmd` | — | Windows launches; thin launchers that forward everything to `setup.sh` (`#474`) — env handling "lives in setup.sh only" | none planned: sweep-only, no edit expected |

One cross-module edge: `deploy/setup.sh` → `plugins/laya-guard/provision.sh`
(the env contract). It is exercised end-to-end by the fixture pin and the
real-hook pin.

## Implementation Phases

_Every step MUST be atomic and carry rationale. Reject any step missing a "Why"._

### Phase 1: The key value never enters the log, stdout or stderr

- [ ] **1.1** Pin the leak in `tests/test_dry_run_leaks.bats`: add the three cases named `zai_key_export_never_reaches_log_or_output_on_real_run` (throwaway home, dummy key `dummy-zai-key-763`, real run through `setup_shell_vars` with auto-accept: captured stdout+stderr and `$LOG_FILE` must not contain the dummy value, and the profile must receive the export line — the positive control), `zai_key_export_dry_run_writes_nothing` (same shape under the preview flag: no dummy anywhere, no profile write), and the structural sweep case `no_run_cmd_line_carries_the_zai_key` (no line of `deploy/setup.sh` that invokes the command runner may also carry the key variable — the exact grep lives in the test case, not here).
    — **Why:** the defect is a data-flow leak; only an end-to-end case through the real function catches it, and the structural sweep pins the class so a second call site cannot reintroduce it. The pins must be seen red before the fix (repo learning: #758).
    — **Done when:** `bats tests/test_dry_run_leaks.bats` prints `not ok` for exactly the three new cases and `ok` for the four existing ones; the real-run case's failure output shows the dummy value present in the log and the preview echo (evidence recorded in the Trace). Fails before the edit because the leak exists on the base (Step 5 evidence).
    — **Consumers affected:** gate only (CI runs this file).
- [ ] **1.2** Fix `deploy/setup.sh`: add a small helper beside `setup_shell_vars()` that honours `DRY_RUN`, reads the key from the environment and appends the export line to `$SHELL_CONFIG_FILE` (reporting its action without the value), and point the profile-append call site at it. Sweep `deploy/setup.sh`, `deploy/setup.ps1` and `deploy/setup.cmd` for any other secret-shaped value (`*_API_KEY`, `*TOKEN*`, `*SECRET*`) reaching `run_cmd`, a `log_*` call or an `echo`; record the sweep table in the commit body. Expected sweep result (verified in Step 5): the Windows `setx` path logs only the key name and hands the value straight to `setx`; provider seeding moves keys via the `AUTH_KEY` env or inside node (argv carries only config paths); the two console echoes print masked prefixes by design; the thin launchers and the laya-guard hook handle no secrets.
    — **Why:** the value must leave the runner's argument string entirely — a redacting logger would still leak through the preview echo and any future logging path; the sweep proves this was the only such call site.
    — **Done when:** `bats tests/test_dry_run_leaks.bats` is fully green (seven cases: the three new ones flip to `ok`); `git diff` shows the call site line replaced by the helper call and the helper body contains no command-runner call. Fails before the edit: evidence recorded in 1.1.
    — **Consumers affected:** `setup_shell_vars()` Linux branch; every other `run_cmd` consumer keeps identical behavior (runner untouched).

### Phase 2: A dry run keeps provision hooks dry

- [ ] **2.1** Pin the hook contract in `tests/test_dry_run_leaks.bats`: add `deploy_plugins_passes_dry_run_state_to_provision_hooks` (a fixture plugin at `tests/fixtures/provision-hook-env/` whose `provision.sh` records the three state variables it receives into files, invoked through a sourced `deploy/setup.sh` with plain, unexported state — the exact production shape; assert the fixture recorded the preview flag as `true`, accept as `true` and the repo dir as this repo), `laya_guard_hook_dry_run_via_setup_writes_nothing` (the real laya-guard hook through `deploy_plugins` under the preview flag: its plan line appears in the output and `$HOME/.cache/laya-guard` does not exist), and `laya_guard_hook_real_run_control_copies_sidecar` (the hook run directly with no state set — production defaults — must create the sidecar file; positive control, green before and after the fix).
    — **Why:** the comment at `:3594` claims a pass-through that does not exist; the fixture proves the delivery mechanism, the laya case proves the user-visible outcome (a preview must not `npm install` into the real home), and the control proves the dry behavior is not an over-gate (repo learning, `#467` round 1).
    — **Done when:** `bats tests/test_dry_run_leaks.bats` prints `not ok` for exactly the two defect cases and `ok` for the control plus all seven earlier cases; the fixture case's failure output shows the recorded value as unset. Fails before the edit because the base runs hooks bare.
    — **Consumers affected:** gate only.
- [ ] **2.2** Fix `deploy_plugins()`: invoke each hook with DRY_RUN, AUTO_ACCEPT and REPO_DIR delivered explicitly (per-variable environment assignments prefixed onto the `bash` invocation — the spelling the fixture case pins; a plain global export would also leak the values to every other child process of the deploy). 
    — **Why:** this is the minimal delivery that makes the `:3594` comment true without widening the hook's environment beyond the three documented variables.
    — **Done when:** `bats tests/test_dry_run_leaks.bats` is fully green (ten cases: both defect cases flip to `ok`, the control stays `ok`); `git diff` on `deploy_plugins()` is confined to the hook invocation line. Fails before the edit: evidence recorded in 2.1.
    — **Consumers affected:** every current and future `plugins/*/provision.sh`; real-run hooks receive byte-identical values (control proves the real path still writes).

### Phase 3: Ticket-exit gate

- [ ] **3.1** Run the full gate as the repo's CI runs it (the `test` job of `.github/workflows/release.yml`): every `tests/*.bats` with the vendored-bats-equivalent toolchain, plus the job's other steps available locally (`node --check` on the three installer `.mjs` files, the registry drift guard, `jq` on `package.json`, the npm tarball guard), all under a throwaway home with credential variables unset. Compare against the untouched-base baseline recorded before Phase 1.
    — **Why:** the ticket exit gate is full by contract (verification-loop-skill); both fixes touch `deploy/setup.sh`, a file many suites exercise.
    — **Done when:** every suite's pass/fail state matches the recorded baseline and `tests/test_dry_run_leaks.bats` is green; the `GATE` memo line for the implementation commit is appended to `## Trace`.
    — **Consumers affected:** gate only.

## Technical Notes

- `log()` writes every level to `$LOG_FILE` — the DEBUG level is terminal-suppressed only (`:423`), which is why the runner's debug line is a file leak, not just noise.
- The `run_cmd` single-arg legacy form evals its argument; multi-arg form executes directly. Both log `$*` first — the fix works at the argument level, so both forms stay safe.
- `setup_shell_vars()` on Windows uses `setx_env()`, which logs only the key name and hands the value directly to `setx` (`:4751-4772`) — never through the runner, never echoed.
- `register_provider_auth()` already moves the key via the `AUTH_KEY` env (`:4793`, `#471`); `seed_pi_provider()` / `seed_codex_provider()` pass only config paths on argv and the node scripts read the environment.
- Test-shape conventions in this file: POSIX grep only (CI has no ripgrep), one command per test, no `&&` chains, no backtick phrases inside assertions, positive controls next to every functional pin.
- The parallel worker on #764 owns `tests/test_provider_credentials.bats` and the test isolation helpers (`tests/test_helper/`); this change adds no helpers and touches neither.

## Dependencies

None. Found while reviewing #751 (PR #762); no blocked-by. Parent: betekk/canvastekk-tracker#4444.

## Risks & Mitigation

- Sourcing `deploy/setup.sh` executes top-level code in tests — established precedent in this same file (its first case) with `HOME` redirected to a temp dir; the new cases keep exactly that shape, and the bats process env never carries the dummy key.
- The laya-guard real-run control attempts a real `npm install`; the hook tolerates offline failure (warn + exit 0) and the asserted artifact (`sidecar.mjs`) is copied before npm runs.
- The laya-guard hook gates provisioning on Node ≥ 24 + npm + Linux; on a machine without them the dry-run case cannot observe the plan line. CI (Node 24, ubuntu-latest) and this environment both pass the gates, matching `release.yml`.
- The Windows `setx` path cannot be executed on Linux — sweep-verified only (no value ever reached a logging call there).
- Pre-existing, out of scope: the interactive prompt echoes a masked key prefix (`:2318`, `:2341` — first 8 + last 4 chars by design). Left as is; noted for the orchestrator.

## Trace

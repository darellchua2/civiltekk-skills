# PLAN: Remove the ar-enable/ar-disable shell helper feature from deploy/setup.sh

**Branch**: feat/727
**Issue**: https://github.com/darellchua2/civiltekk-skills/issues/727
**Base**: dev

## Acceptance Criteria
- [x] `grep ar-enable deploy/setup.sh` returns nothing (installer block removed from `setup_shell_vars`).
- [x] README.md no longer names `ar-enable` as an enable path for the iteration protocol.
- [x] `setup_shell_vars` still returns 0; no other setup.sh behavior changes (plan wiring, prompts, function boundaries intact).
- [x] `bash -n deploy/setup.sh` passes.
- [x] Scoped bats suites (deploy_delegate, parse_arguments, help parity, dry-run leaks, err-trap/nounset, cleanup_old_backups) pass.
- [x] `AUTORESEARCH_PROTOCOL=1` skill-side protocol untouched (out of scope — documented in the issue).

## Dependency & Consumer Map

| Node (file/module) | Depends on (must precede) | Consumers (who depends on this) | Change risk |
|---------------------|---------------------------|---------------------------------|-------------|
| `deploy/setup.sh` (`setup_shell_vars` body, ~4602-4636) | — | `run_plan` (same file, full-mode plan step); users' `~/.bashrc`/`~/.zshrc` (runtime artifact, not code) | low |
| `README.md` (line 355, iteration-protocol blurb) | deploy/setup.sh removal (docs must not reference a helper the repo no longer installs) | repo docs readers; `test_default_behavior.bats` greps are scoped to `skills/`, not README | low |

No cross-module code consumers: the removed block is self-contained inside one function; removing it does not move any function declaration (`deploy_delegate.bats`'s first-occurrence line-order pin targets declarations, untouched). README edit is a one-line doc delta.

## Implementation Phases

### Phase 1: Remove the ar-enable installer block from deploy/setup.sh
- [x] **1.1** Delete the ar-enable/ar-disable installer block inside `setup_shell_vars` (comment "Offer to install autoresearch protocol helpers" through the closing `fi` before `return 0`).
    — **Why:** the feature does not belong in a configurator repo (#727) — setup.sh should not inject shell functions into users' rc files; `export AUTORESEARCH_PROTOCOL=1` remains the documented opt-in.
    — **Done when:** `grep -c ar-enable deploy/setup.sh` prints `0` and the `setup_shell_vars` function still ends with `return 0` followed by `}`.
    — **Consumers affected:** `run_plan` (behavior only — one fewer prompt path in the shell-vars step); none else.
    — **Done:** block (lines 4602-4636) removed; `grep -c ar-enable deploy/setup.sh` = 0; function tail `return 0` + `}` intact; files: deploy/setup.sh; fixes: none
- [x] **1.2** Syntax-check the edited script: `bash -n deploy/setup.sh`.
    — **Why:** deleting a bracketed `if` block is the classic way to unbalance `if/fi`; the check proves the function body is still well-formed before any test runs.
    — **Done when:** `bash -n` exits 0 with no output.
    — **Consumers affected:** all setup.sh entry points.
    — **Done:** `bash -n deploy/setup.sh` exit 0, silent; files: deploy/setup.sh; fixes: none

### Phase 2: Drop the ar-enable mention from README
- [x] **2.1** In README.md's iteration-protocol blurb (line ~355), change "enable via `AUTORESEARCH_PROTOCOL=1` or `ar-enable`" to "enable via `AUTORESEARCH_PROTOCOL=1`".
    — **Why:** docs must not advertise an enable path the repo no longer installs; the env var remains the only (and sufficient) mechanism.
    — **Done when:** `grep -c ar-enable README.md` prints `0`.
    — **Consumers affected:** docs readers; no code.
    — **Done:** phrase dropped, blurb otherwise preserved verbatim; `grep -c ar-enable README.md` = 0; files: README.md; fixes: none

## Technical Notes
- Block location verified on `origin/dev` @ f720596: `deploy/setup.sh` lines 4602-4636, inside `setup_shell_vars`, entirely within the `if ! is_windows; then ... fi` arm.
- `deploy/setup.ps1` verified clean (delegates to setup.sh; no mirrored block).
- `tests/` verified clean — no test asserts the ar-enable prompt exists.
- The `AUTORESEARCH_PROTOCOL` protocol blocks in ~29 skills stay (separate opt-in feature; out of scope per #727).

## Dependencies
None external. Single ticket, no blocked-by refs.

## Risks & Mitigation
- **Unbalanced if/fi after deletion** → mitigated by step 1.2 (`bash -n`).
- **Hidden test pin on the removed prompt** → mitigated: repo-wide grep found zero test references; scoped bats suites in the exit gate confirm.
- **deploy_delegate.bats line-order pin drift** → low risk: the deletion removes lines inside a function body without moving any function declaration; the suite runs in the exit gate to confirm.

## Trace
- GATE ef38677+worktree tier=light lint=n.a typecheck=n.a build=n.a unit=t e2e=n.a — scoped bats: deploy_delegate, parse_arguments, test_help_parity, test_dry_run_leaks, test_err_trap_nounset, cleanup_old_backups, test_headless_default, test_subcommands — 64/64 ok (bats 1.11.1, installed --no-save; no repo linter configured for bash, bash -n rides step 1.2)
- GATE 1174a1a tier=full lint=n.a typecheck=n.a build=n.a unit=t e2e=n.a — full bats suite 750/750 ok + bash -n clean; ticket exit gate (e2e skipped: backend-only phase, no Playwright config; code review verdict: 0 findings, caller coverage complete)

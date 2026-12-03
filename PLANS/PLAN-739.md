# PLAN: Fix #739 — align stale test contracts with #737's shipped behavior

**Branch**: feat/739
**Issue**: https://github.com/darellchua2/civiltekk-skills/issues/739
**Base**: dev

## Acceptance Criteria
- [ ] Full bats suite on the branch: zero failures (the 6 #739 failures resolved, no new ones)
- [ ] Every fix aligns a test to #737's shipped contract — no production-code changes
- [ ] Fixes are environment-independent (no reliance on machine-local installs)

## Dependency & Consumer Map

| Node (file/module) | Depends on (must precede) | Consumers (who depends on this) | Change risk |
|---------------------|---------------------------|---------------------------------|-------------|
| `tests/test_plan_executor.bats` | #737's `false|nodejs|` plan step | CI gate | low |
| `tests/test_select_items.bats` | #737's nvm removal (both scripts) | CI gate | low |
| `tests/test_v2_cli_package.bats` | #737's flavor gate + installer-first migration wording | CI gate | low |

Single-module change: test files only; zero overlap with PR #741 (`deploy/setup.sh`, `deploy/setup.ps1`, `tests/test_setup_flavor.bats`). Plan-review triage: zero reviewers selected (test-only contract alignment; full-suite gate + CI backstop).

## Implementation Phases

### Phase 1: stale assertion + dead-contract removal
- [x] **1.1** `test_plan_executor.bats`: grep `false|nvm|` → `false|nodejs|Set up Node.js|setup_nodejs`
    — **Why:** #737 renamed the env step (setup.sh:3942); the old grep matches nothing
    — **Done when:** plan_full_mode_shape passes
    — **Done:** assertion updated with rename rationale comment; test green; files: tests/test_plan_executor.bats; fixes: none
    — **Consumers affected:** CI gate
- [x] **1.2** `test_select_items.bats`: delete `nvm_bumped_to_26_in_both_scripts_no_stale_24`
    — **Why:** asserts `nvm install 26` in both scripts; #737 removed nvm handling entirely (grep: zero occurrences in setup.sh AND setup.ps1) — the contract is dead by design, so the test is deleted, not re-stringed
    — **Done when:** test block gone; suite count drops by one
    — **Done:** block removed; files: tests/test_select_items.bats; fixes: none
    — **Consumers affected:** CI gate

### Phase 2: v1→v2 migration tests realigned to the flavor-gated npm flow
- [x] **2.1** `test_v2_cli_package.bats`: replace shell-function opencode stubs with real stub files under a fake `node_modules/@opencode/cli/bin` on PATH (`make_npm_stub`)
    — **Why:** #737's flavor gate early-returns non-npm flavors; a function stub makes `command -v opencode` resolve to a bare name → flavor "other" → the migration flow is unreachable (root cause of 3 of the 4 failures)
    — **Done when:** tests 1/2/4 reach the npm branch and pass
    — **Done:** make_npm_stub helper + PATH exports in tests 1/2/4; header comment documents the reachability contract; files: tests/test_v2_cli_package.bats; fixes: none
    — **Consumers affected:** CI gate
- [x] **2.2** Migration-wording assertions updated to #737's shipped UX: 4th assertion is now the official installer (`RUN-CMD: curl -fsSL https://opencode.ai/v2/install | bash`), not `npm install -g @opencode/cli@latest`
    — **Why:** #737 changed the v1 migration to uninstall-then-official-installer; #739 flagged these assertions as needing the intended wording
    — **Done when:** detects_v1 test green against current strings
    — **Done:** assertion swapped; files: tests/test_v2_cli_package.bats; fixes: none
    — **Consumers affected:** CI gate
- [x] **2.3** Fresh-install test rewritten to the installer-first contract (`setup_opencode_fresh_install_offers_official_installer_first`) with a PATH scrub
    — **Why:** the old test asserted the removed npm-primary flow; #737 makes the curl installer primary. PATH scrub keeps flavor "none" — on dev machines with the Desktop symlink the fixture would classify desktop and early-return (environment-dependence caught during execution)
    — **Done when:** renamed test green on a machine WITH and (by scrub) WITHOUT a system opencode
    — **Done:** test rewritten + PATH scrub; files: tests/test_v2_cli_package.bats; fixes: environment-dependence fix during 2.3 verification
    — **Consumers affected:** CI gate

### Phase 3: full gate
- [x] **3.1** Full bats suite on the branch — zero failures required
    — **Why:** this ticket's definition of done is the suite going green so all PRs unblock
    — **Done when:** `bats tests/` reports 0 `not ok`
    — **Done:** 749 ok / 0 not-ok (was 751 ok / 6 not-ok on dev base; net −1 test deleted, flavor suite lives on feat/740); files: none (verification); fixes: none
    — **Consumers affected:** PR CI, PR #741 unblock

## Technical Notes
- #738 (open, unrelated skill-boundary PR) merely surfaced this red; no duplicate work — fixes built fresh on feat/739.
- Unblocks PR #741: after merge, `feat/740` rebases onto the updated base and its CI can go green.

## Dependencies
None.

## Risks & Mitigation
- CI runner differences (no `/opt/OpenCode`, no `~/.opencode`) → fixtures scrub PATH and stub files are sandbox-local; flavor suite on #740 already skip-guards machine-specific tests.

## Trace
GATE c36b41c tier=full lint=t(n.a — tests only; bash -n on sourced scripts inside tests) typecheck=n.a build=n.a unit=t(full suite 749 ok / 0 not-ok — first fully green run since #737) e2e=n.a

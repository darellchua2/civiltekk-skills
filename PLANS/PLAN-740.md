# PLAN: Recognize OpenCode Desktop .deb CLI as a first-class install flavor

**Branch**: feat/740
**Issue**: https://github.com/darellchua2/civiltekk-skills/issues/740
**Base**: dev

## Acceptance Criteria
- [x] `detect_opencode_flavor` reports `desktop` for `/opt/OpenCode/resources/opencode-cli`
- [x] `./deploy/setup.sh --doctor` lists the desktop-bundled CLI and never suggests removing it
- [x] `--update` / `-C` on a desktop flavor print the deb/install-desktop update path, never the npm registry check
- [x] `setup_opencode` skips install offers when a `desktop` flavor is detected
- [x] `deploy/setup.ps1` header mentions the desktop flavor; `setup.cmd` unchanged
- [x] bats green for touched areas (pre-existing dev red scoped to test_plan_executor/test_select_items/test_v2_cli_package per #739), with new coverage for the desktop classification

## Dependency & Consumer Map

| Node (file/module) | Depends on (must precede) | Consumers (who depends on this) | Change risk |
|---------------------|---------------------------|---------------------------------|-------------|
| `deploy/setup.sh` `detect_opencode_flavor` | — | `setup_opencode`, `update_opencode_cli`, `check_for_updates_only`, `opencode_doctor` (all same file) | low |
| `deploy/setup.sh` `opencode_doctor` | flavor classification (inline case twin of `detect_opencode_flavor`) | `--doctor` plan step (print-only) | low |
| `deploy/setup.sh` `setup_opencode` / `update_opencode_cli` / `check_for_updates_only` | `OPENCODE_FLAVOR` from `detect_opencode_flavor` | full / update / check-update plan modes | low |
| `deploy/setup.ps1` header comment | — | `setup.cmd` forwarder (pass-through, no logic), readers | low |
| `tests/test_setup_flavor.bats` (new) | sourced `setup.sh` functions | bats suite | low |

Single-module change: every bash consumer lives inside `deploy/setup.sh`; no
cross-module consumer beyond pass-through launchers (`setup.cmd` →
`setup.ps1` → `setup.sh`) and the bats suite. Plan-review triage: zero
reviewers selected (stated assumption — contained single-module change; Step 9
code review backstops unconditionally).

## Implementation Phases

### Phase 1: flavor classification
- [x] **1.1** Add `*/opt/OpenCode/*) OPENCODE_FLAVOR="desktop" ;;` to `detect_opencode_flavor`'s case (before the generic `*)`) and update the function comment's flavor list
    — **Why:** the classification owner must know the desktop layout before any caller can branch on it
    — **Done when:** a PATH-resolved symlink to `/opt/OpenCode/resources/opencode-cli` classifies as `desktop`
    — **Done:** case arm added after npm, before `*)`; comment lists `desktop`; sandbox probe (`$T/opt/OpenCode/resources/opencode-cli` via PATH symlink) returns `desktop`; `bash -n` green; files: deploy/setup.sh; fixes: none
    — **Consumers affected:** `setup_opencode`, `update_opencode_cli`, `check_for_updates_only`, `opencode_doctor`

### Phase 2: update-path routing
- [x] **2.1** `setup_opencode`: extend the skip-install case to `standalone|brew|other|desktop)` and add the desktop hint line (`./deploy/setup.sh --install-desktop`)
    — **Why:** a machine with the desktop CLI already carries a full engine; npm/curl install offers are wrong there
    — **Done when:** desktop flavor prints the `--install-desktop` hint and returns 0 with no install prompt
    — **Done:** desktop joined the skip arm; hint line added; probe prints "npm install skipped" + install-desktop hint, returns before any prompt; files: deploy/setup.sh; fixes: none
    — **Consumers affected:** full-setup plan mode (`opencode-install` step)
- [x] **2.2** `update_opencode_cli`: add a `desktop` case arm printing the Desktop-package update path
    — **Why:** the npm registry check can never act on a deb-owned binary
    — **Done when:** `--update` on a desktop flavor exits 0 printing `--install-desktop` guidance, with no npm call
    — **Done:** desktop arm added between brew and other; probe prints the Desktop-package path, returns 0 pre-npm; files: deploy/setup.sh; fixes: none
    — **Consumers affected:** update plan mode
- [x] **2.3** `check_for_updates_only`: add a `desktop` arm to the non-npm flavor case
    — **Why:** `-C` must report the deb update path, not a misleading npm "update available"
    — **Done when:** `-C` on a desktop flavor prints the `--install-desktop` path and returns 0
    — **Done:** desktop arm added; probe prints "Updates via: ./deploy/setup.sh --install-desktop"; files: deploy/setup.sh; fixes: none
    — **Consumers affected:** check-update plan mode

### Phase 3: doctor inventory
- [x] **3.1** `opencode_doctor`: scan `/opt/OpenCode/resources/opencode-cli`; the inline flavor case gains `desktop`; non-PATH-owner desktop engines get role `desktop engine`, are exempt from `rm` cleanup, and print an optional-symlink hint
    — **Why:** doctor's cleanup table must never advise deleting a binary the Desktop package owns and updates
    — **Done when:** `--doctor` lists the desktop CLI with flavor `desktop`, emits no `rm` line for it, and prints the symlink hint when it is not the PATH owner
    — **Done:** scan list + inline case + `desktop engine` role + cleanup exemption + trailing hint; live sandbox doctor run shows desktop flavor 2.4.4, zero rm lines, hint present; files: deploy/setup.sh; fixes: none
    — **Consumers affected:** doctor plan mode (print-only)

### Phase 4: windows mirror + tests
- [x] **4.1** `deploy/setup.ps1`: extend the flavor-aware header comment with the desktop-deb line; `setup.cmd` untouched
    — **Why:** the ps1 is the delegation launcher; its doc must not teach the old four-flavor model
    — **Done when:** the header names the desktop flavor with zero logic change
    — **Done:** header comment extended above the param block (no pin contact — `$Select` arm untouched); setup.cmd not modified; files: deploy/setup.ps1; fixes: none
    — **Consumers affected:** `setup.cmd` (forwarder, unchanged), readers
- [x] **4.2** Add `tests/test_setup_flavor.bats`: desktop classification, `setup_opencode` / `update_opencode_cli` / `check_for_updates_only` routing, doctor table + no-rm + symlink hint
    — **Why:** the ticket requires new coverage; the flavor functions had zero prior pinning
    — **Done when:** `bats tests/test_setup_flavor.bats` passes in a sandboxed HOME
    — **Done:** 7 tests, 7/7 green; fixed one bats `run`-subshell global assertion (direct call for OPENCODE_BIN_PATH); files: tests/test_setup_flavor.bats; fixes: test-assertion fix only
    — **Consumers affected:** bats suite

### Phase 5: verification gate
- [x] **5.1** Run the touched-area gate (`bash -n`, shellcheck when present, the new bats file plus neighbor setup bats files) and the full bats suite, triaging every failure against #739's pre-existing list
    — **Why:** exit-gate evidence must distinguish new breakage from inherited dev red
    — **Done when:** zero new failures vs #739's list; gate memo lines appended to `## Trace`
    — **Done:** full suite 751 ok / 6 not-ok — identical failure set on pristine dev@889f7c7 (test_plan_executor 1, test_select_items 1, test_v2_cli_package 4 = #739); zero new failures; bash -n green; files: none (verification); fixes: none
    — **Consumers affected:** PR creation (Step 10a gate citation)

## Technical Notes
- Doctor scans a fixed path list; `/opt/OpenCode/resources/opencode-cli` is the Linux .deb layout. The macOS .app bundle layout is out of scope (recorded ceiling; future ticket if needed).
- `test_help_parity.bats` pins the ps1 `$Select` arm's first-match line — the ps1 edit is header-comment-only above the param block; no pin contact.
- `bats` is not a declared dependency (no CI test workflow): install locally with `npm i --no-save bats` inside the worktree (`node_modules/` is gitignored).

## Dependencies
None (single ticket; no blocked-by).

## Risks & Mitigation
- Pre-existing dev red (#739) could mask new failures → compare failure lists explicitly against `test_plan_executor` / `test_select_items` / `test_v2_cli_package`.
- `readlink -f` Git Bash edge cases → classification falls back to the unresolved path (existing behavior preserved verbatim).

## Trace

GATE ede4434 tier=light lint=t typecheck=n.a build=n.a unit=t(probe) e2e=n.a
GATE 71a711c tier=light lint=t(bash -n; shellcheck unavailable) typecheck=n.a build=n.a unit=t(3-function probe: skip+hint, update path, -C path) e2e=n.a
GATE 6b27fec tier=light lint=t(bash -n; shellcheck unavailable) typecheck=n.a build=n.a unit=t(live sandbox doctor: desktop row, no rm lines, symlink hint) e2e=n.a
GATE dd853b3 tier=light lint=t(bash -n; shellcheck unavailable) typecheck=n.a build=n.a unit=t(7/7 bats test_setup_flavor; doctor live probes case A owner-symlink / B no-PATH) e2e=n.a
GATE 3205830 tier=full lint=t(bash -n; shellcheck unavailable) typecheck=n.a build=n.a unit=t(full suite 751 ok / 6 not-ok, failure set identical to pristine dev@889f7c7 = #739 pre-existing; test_setup_flavor 7/7) e2e=n.a
LOG review-fix 06f5e3e: doctor desktop role now resolves the PATH owner via readlink -f (uncommitted refinement caught by inline review — pushed tree had the stale string-equality form)
GATE 06f5e3e tier=full lint=t(bash -n; shellcheck unavailable) typecheck=n.a build=n.a unit=t(full suite on FIXED tree: 751 ok / 6 not-ok identical to dev base = #739; test_setup_flavor 7/7) e2e=n.a
LOG red-fix-1 2124a86: test_setup_flavor doctor test 6 gains the /opt/OpenCode presence skip-guard (CI machines lack the deb; caught reviewing the inherited-red CI run)
GATE 2124a86 tier=full lint=t(bash -n) typecheck=n.a build=n.a unit=t(full suite: 751 ok / 6 not-ok identical to dev base = #739; test_setup_flavor 7/7) e2e=n.a
LOG rebase-red-fix 77f79ff: post-#739-merge rebase exposed machine-state dependence in flavor test 6 (owner-machine shape) — added the owner skip-guard
GATE 77f79ff tier=full lint=t(bash -n) typecheck=n.a build=n.a unit=t(full suite on rebased+fixed tree: 756 ok / 3 skips / 0 not-ok) e2e=n.a

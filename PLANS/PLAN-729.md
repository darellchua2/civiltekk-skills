# PLAN: Flavor-aware opencode install — standalone-first, desktop, doctor

**Branch**: feat/729
**Issue**: https://github.com/darellchua2/civiltekk-skills/issues/729
**Base**: dev

## Acceptance Criteria
- [ ] `setup_opencode` installs via the curl installer when no opencode exists; reports flavor and skips npm when a standalone/brew install exists
- [ ] `update_opencode_cli` and `check_for_updates_only` respect flavor (standalone → re-run installer; brew → `brew upgrade`; npm → existing logic)
- [ ] `--install-desktop` detects OS before choosing the command: Linux `.deb`/`.rpm` only (no AppImage; pacman/apk → URL + manual hint), macOS scripted `.dmg`, Windows `.exe` download + instruction, WSL → URL + skip
- [ ] `--doctor` prints a flavor/version/PATH-owner inventory plus cleanup commands for non-owner copies, and mutates nothing
- [ ] `detect_opencode_flavor` classifies correctly on Linux and Git Bash/Windows shim layouts
- [ ] `setup.ps1` forwards `-InstallDesktop` and `-Doctor`; `setup.cmd` remains a working thin forwarder
- [ ] `setup_nodejs` banner matches the version it actually installs (v24 text vs `nvm install 26`)
- [ ] `deploy_delegate.bats` (5), `test_setup_shim.bats` (5), `test_setup_ps1_vars.bats` (6) pass with unchanged counts; `show_help` + README updated

## Dependency & Consumer Map

| Node (file/module) | Depends on (must precede) | Consumers (who depends on this) | Change risk |
|---------------------|---------------------------|---------------------------------|-------------|
| `deploy/setup.sh` `detect_opencode_flavor()` | placed after `normalize_version()` (line ~1331) | steps 2.1, 2.2, 2.3, 3.1, 4.1 | low |
| `deploy/setup.sh` `setup_opencode()` (line ~2613) | 1.1 flavor helper | full-mode plan step `opencode-install`; ps1/cmd via delegation; `civiltekk-setup`/`opencode-setup` shims | medium |
| `deploy/setup.sh` `update_opencode_cli()` (line ~2706) | 1.1 | `--update` mode, `update` subcommand; ps1 `-Update` | medium |
| `deploy/setup.sh` `check_for_updates_only()` (line ~4699) | 1.1 | `-C`/`--check-update` mode | low |
| `deploy/setup.sh` `install_opencode_desktop()` (new step fn, below `deploy_agents`) | 1.1; `DRY_RUN`/`run_cmd`/`download_file`/`DETECTED_OS`/`PACKAGE_MANAGER` | desktop plan branch; ps1 `-InstallDesktop` | medium |
| `deploy/setup.sh` `opencode_doctor()` (new step fn, below `deploy_agents`) | 1.1 | doctor plan branch; ps1 `-Doctor` | low (print-only) |
| `deploy/setup.sh` `parse_arguments`/`validate_mode_conflicts`/`build_plan`/`main` (lines 868/3846/~4000/~4900) | 3.1, 4.1 | `tests/test_setup_shim.bats` sources setup.sh + runs `build_plan`; PATH shims | medium |
| `deploy/setup.ps1` (param block + forward table) | flag names from 3.2/4.2 | `deploy/setup.cmd` (thin forwarder); `test_setup_ps1_vars.bats` StrictMode audit | low |
| `deploy/setup.sh` `setup_nodejs` banner text (line ~2540) | — | docs accuracy | low |
| `README.md` flag table (lines ~447–474) | final flag names | README readers | low |

## Implementation Phases

### Phase 1: Flavor detection foundation
- [x] **1.1** Add `detect_opencode_flavor()` to `deploy/setup.sh` in UTILITY FUNCTIONS immediately after `normalize_version()`. Resolves `command -v opencode`; empty → `OPENCODE_FLAVOR="none"`. Else `readlink -f` the resolved path and classify: contains `/node_modules/` or `/.nvm/` → `npm`; contains `/.opencode/` → `standalone`; contains `/Cellar/`, `/opt/homebrew`, or `/home/linuxbrew` → `brew`; anything else → `other`. Sets `OPENCODE_FLAVOR` + `OPENCODE_BIN_PATH`, echoes the flavor. On Windows shim layouts (`.exe`/`.cmd` under npm global bin) the path still contains `/node_modules/` after `readlink -f` when Git Bash resolves the chain — the string match must run on the FULLY RESOLVED path, falling back to the unresolved path when `readlink -f` fails.
    — **Why:** every install/update/check branch in Phases 2–4 needs one classification source; scattering path checks per call site is the drift class the repo already fought (#466/#470 single-owner rules).
    — **Done when:** `grep -c "^detect_opencode_flavor()" deploy/setup.sh` prints 1 (prints 0 pre-edit) AND `bash -n deploy/setup.sh` exits 0.
    — **Consumers affected:** steps 2.1, 2.2, 2.3, 3.1, 4.1.
    — **Done:** flavor helper added after normalize_version; classifies none/npm/standalone/brew/other on resolved path with readlink fallback; live-verified standalone+none. files: deploy/setup.sh; fixes: none

### Phase 2: Install/update/check paths become flavor-aware
- [x] **2.1** Rewrite `setup_opencode()`: first branch calls `detect_opencode_flavor` — `standalone`/`brew`/`other` → log flavor + `OPENCODE_BIN_PATH` + that flavor's update path, return 0 (npm is never touched); `npm` → existing body (v1-migration target switches from `npm install -g @opencode/cli@latest` to the curl installer, keeping the `opencode-ai` uninstall); `none` → prompt to install via `run_cmd "curl -fsSL https://opencode.ai/v2/install | bash"` (default y), on decline offer the existing npm prompt as fallback.
    — **Why:** the core AC — the repo must stop fighting non-npm installs and default to the platform-self-detecting installer (handles arch/musl/baseline better than npm on every OS).
    — **Done when:** `grep -qf <(printf '^.*opencode\\.ai/v2/install') deploy/setup.sh` succeeds (fails pre-edit) AND `bash -n deploy/setup.sh` exits 0 AND `grep -c "^setup_opencode()" deploy/setup.sh` prints 1.
    — **Consumers affected:** full-mode plan; ps1/cmd forwards; shims.
    — **Done:** flavor branch first (standalone/brew/other → report+skip); none → curl installer default with npm fallback prompt; v1 npm migrates to the installer; post-install verified by ~/.opencode/bin file not PATH. files: deploy/setup.sh; fixes: none
- [x] **2.2** Add the flavor branch at the top of `update_opencode_cli()`: `standalone` → offer to re-run the curl installer via `prompt_yes_no` (execute through `run_cmd`, so `--dry-run` previews), then return; `brew` → print `brew upgrade` hint, return 0; `other` → print the resolved path + manual-update hint, return 0; `none`/`npm` → existing body unchanged.
    — **Why:** `--update` currently npm-updates blindly, which would resurrect the duplicate-install problem on standalone/brew machines.
    — **Done when:** live on this machine (standalone flavor): `bash -c "cd $(pwd) && ./deploy/setup.sh --update -y" </dev/null` exits 0 and its output names the standalone flavor; the run performs no npm install (output contains no `npm install`).
    — **Consumers affected:** `--update` mode; ps1 `-Update`; `update` subcommand.
    — **Done:** standalone/brew/other branches return before the npm check; standalone offers installer re-run (auto-accept-aware). files: deploy/setup.sh; fixes: none
- [x] **2.3** Flavor-gate `check_for_updates_only()`: after computing `current_version`, if flavor is not `npm`, print current version + managed-by line naming the flavor and its update path, skip the npm registry compare + skip the update-log write beyond `update_last_check_time`, return 0.
    — **Why:** comparing an npm registry latest against a standalone install invites a misleading "update available" that the npm path cannot act on.
    — **Done when:** live on this machine: `./deploy/setup.sh -C -y </dev/null` exits 0 and output contains `standalone`; `bash -n deploy/setup.sh` exits 0.
    — **Consumers affected:** `-C` mode; scheduled-check users.
    — **Done:** non-npm flavors print version+manager+update path, skip the registry compare, still bump the check timestamp. files: deploy/setup.sh; fixes: none

### Phase 3: `--install-desktop` mode (OS-gated, no AppImage on Linux)
- [x] **3.1** Add `install_opencode_desktop()` step function in the extracted-step-functions section below `deploy_agents()`. Arch: `uname -m` x86_64→x64 (deb: amd64, rpm: x86_64), aarch64/arm64→arm64 (deb: arm64). Every download/mutation behind an explicit `[ "$DRY_RUN" = true ]` gate (pattern: `install_pack_runtime`) — `download_file` has no dry-run gate of its own; downloads target a dedicated `${TMPDIR:-/tmp}/opencode-desktop-$$` dir. Dispatch on `DETECTED_OS`: Linux deb family (`-f /etc/debian_version` or `apt` in `PACKAGE_MANAGER`) → download `opencode-desktop-linux-amd64|arm64.deb`, probe `sudo -n dpkg -i` (password needed → print the exact command for the user); rpm family (`dnf`/`zypper` in `PACKAGE_MANAGER` or `-f /etc/redhat-release`) → download `.rpm`, same sudo probe with `sudo dnf install`/`sudo zypper in` hint; pacman/apk/none → print the download URL + manual hint (NO AppImage); `Windows*`/`Windows-GitBash` → download `opencode-desktop-win-x64|arm64.exe` + print "run the installer"; `Windows-WSL` → print the Windows URL + skip; `macOS` → download `.dmg`, `hdiutil attach`, `cp -R` the `.app` to `/Applications`, `hdiutil detach` (each through `run_cmd`). Base URL per V2 docs: `https://opencode.ai/update/api/latest/desktop/opencode/opencode-desktop-<target>.<ext>`.
    — **Why:** desktop installation differs per OS (Windows cannot use the Linux commands and vice versa) and the ticket bans AppImage on Linux; the OS gate must precede any command choice.
    — **Done when:** `grep -c "^install_opencode_desktop()" deploy/setup.sh` prints 1 (0 pre-edit) AND `bash -n deploy/setup.sh` exits 0 AND a dry-run invocation `bash -c "source deploy/setup.sh >/dev/null 2>&1; DRY_RUN=true AUTO_ACCEPT=true install_opencode_desktop"` exits 0, prints `[DRY-RUN]` lines, and leaves no `opencode-desktop-$$` dir under `${TMPDIR:-/tmp}` (counterexample: any real download would create it).
    — **Consumers affected:** step 3.3 plan wiring; ps1 `-InstallDesktop`.
- [x] **3.2** Wire the flag: `parse_arguments` gains `--install-desktop` → `INSTALL_DESKTOP=true`; `validate_mode_conflicts` adds `--install-desktop` to `modes[]` and to the `packless[]` list (packs never apply to it).
    — **Why:** the mode-exclusivity gate (#466) is the contract every other mode follows; an unvalidated flag silently combines.
    — **Done when:** `bash -c "source deploy/setup.sh >/dev/null 2>&1; parse_arguments --install-desktop; echo \$INSTALL_DESKTOP"` prints `true` AND `bash -c "source deploy/setup.sh >/dev/null 2>&1; parse_arguments --install-desktop --update" </dev/null 2>&1; echo $?` — the combined form must exit 1 (pre-edit, the flag itself errors as unknown: also non-zero, but the single-flag form is the new behavior).
    — **Consumers affected:** steps 3.3, 4.2 (same wiring pattern); ps1 forwarding.
- [x] **3.3** `build_plan` gains a desktop branch (placed after the peonping branch): `PLAN_MODE="desktop"`, single non-critical step `false|desktop|Install OpenCode Desktop|install_opencode_desktop`; `main`'s completion `case` gains `desktop) echo "Desktop install complete!"`.
    — **Why:** the plan model (#470) owns every mode; a flag without a plan branch never executes.
    — **Done when:** `bash -c "source deploy/setup.sh >/dev/null 2>&1; INSTALL_DESKTOP=true build_plan; echo \$PLAN_MODE; printf '%s\\n' \"\${PLAN_STEPS[@]}\""` prints `desktop` and a step naming `install_opencode_desktop` (pre-edit counterexample: the variable is not read anywhere — `build_plan` prints `full`).
    — **Consumers affected:** main epilogue routing (desktop is a single-step mode: skips the full/quick/skills-only epilogue by design); ps1 `-InstallDesktop`.
- [x] **3.4** `show_help`: one SETUP MODES row and one OPTIONS row documenting `--install-desktop`.
    — **Why:** help text is the discovered interface for CLI flags; README parity lands in 5.3.
    — **Done when:** `bash deploy/setup.sh --help | grep -c "install-desktop"` prints ≥ 2 (0 pre-edit).
    — **Consumers affected:** README step 5.3.
    — **Done:** SETUP MODES row + OPTIONS row (--doctor row landed in the same table edit; 4.3 verifies wiring end-state). files: deploy/setup.sh; fixes: none

### Phase 4: `--doctor` mode (print-only inventory)
- [x] **4.1** Add `opencode_doctor()` step function below `deploy_agents()`. Scan (all read-only): for each `$HOME/.nvm/versions/node/*/` probe `lib/node_modules/opencode-ai`, `lib/node_modules/@opencode/*`, `bin/opencode`, `bin/opencode2` **independently** (real machine had a package-dir-without-bins copy: v24.21.0); then `$HOME/.opencode/bin/{opencode,opencode2}`, `$HOME/.local/bin/opencode`, `/usr/local/bin/opencode`, `/usr/bin/opencode`, `$HOME/.bun/bin/opencode`, and `$(brew --prefix 2>/dev/null)/bin/opencode`. For each hit print one row: path, flavor (via `detect_opencode_flavor` logic on that path), version (`timeout 5 <path> --version` when executable). Mark the PATH owner via `command -v opencode`. Print a Cleanup commands block: one exact removal line per non-owner copy — `rm -rf` of the package tree + bin links as the PRIMARY form for every flavor (observed this session: `npm uninstall -g` silently no-ops with "up to date" on stale node-version trees, so npm removal lines are unreliable there; print the per-version `npm uninstall` only as a secondary note under a stale-tree caveat). Zero mutations.
    — **Why:** the duplicate pileup this ticket came from was invisible until manual find-sweeps; the doctor makes it a one-command check.
    — **Done when:** `grep -c "^opencode_doctor()" deploy/setup.sh` prints 1 (0 pre-edit) AND live on this (now clean) machine `./deploy/setup.sh --doctor -y </dev/null` exits 0, its inventory names exactly one PATH owner (`$HOME/.opencode/bin/opencode`), and the cleanup block is empty for owners.
    — **Consumers affected:** step 4.2 plan wiring; ps1 `-Doctor`.
- [x] **4.2** Wire `--doctor` → `DOCTOR_ONLY=true` in `parse_arguments`; add to `modes[]` and `packless[]` in `validate_mode_conflicts`; `build_plan` doctor branch after the update branch: `PLAN_MODE="doctor"`, step `false|doctor|Inventory opencode installs|opencode_doctor`; completion line `doctor) echo "Doctor report complete!"`.
    — **Why:** same plan-model contract as 3.2/3.3 — one owner for mode semantics.
    — **Done when:** `bash -c "source deploy/setup.sh >/dev/null 2>&1; DOCTOR_ONLY=true build_plan; echo \$PLAN_MODE"` prints `doctor` AND the combined `--doctor --update` form exits 1 through `parse_arguments`+`validate_mode_conflicts`.
    — **Consumers affected:** ps1 `-Doctor`; help.
- [x] **4.3** `show_help` rows for `--doctor` (SETUP MODES + OPTIONS).
    — **Why:** same as 3.4.
    — **Done when:** `bash deploy/setup.sh --help | grep -c "\-\-doctor"` prints ≥ 2 (0 pre-edit).
    — **Consumers affected:** README step 5.3.
    — **Done:** help rows present from the Phase 3 table edit; wiring now complete behind them. files: deploy/setup.sh; fixes: none

### Phase 5: Wrappers, docs, banner accuracy
- [x] **5.1** `deploy/setup.ps1`: add `[switch]$InstallDesktop` and `[switch]$Doctor` to the `param()` block; forward `--install-desktop` / `--doctor` in the flag-translation table; update the header comment (lines ~16–17) to state the standalone-first install policy. `setup.cmd` needs no change (thin `%*` forwarder).
    — **Why:** Windows users reach every new mode only through ps1/cmd forwarding; the StrictMode audit requires every read `$Var` to be a declared param.
    — **Done when:** `grep -q 'InstallDesktop' deploy/setup.ps1 && grep -q '"--install-desktop"' deploy/setup.ps1 && grep -q '"--doctor"' deploy/setup.ps1` succeeds (fails pre-edit) AND the StrictMode audit test in `tests/test_setup_ps1_vars.bats` passes (run in 6.2).
    — **Consumers affected:** `setup.cmd` users (inherit); `test_setup_ps1_vars.bats`.
- [x] **5.2** Remove the nvm install dependency (user-directed scope change, 2026-12-03): delete the `nvm` plan step and the `setup_nvm()` function entirely; rewrite `setup_nodejs()` as a node-presence check with non-nvm install hints (winget/choco on Windows, brew/apt/dnf/pacman on Unix, nodejs.org fallback) — no nvm loading, no `nvm install`; purge the stale v24/v26 banner lines and nvm prose from the help menu listing, the usage-header comment, and the REQUIREMENTS section. Node itself remains a documented prerequisite (installer CLI + resolver run on it).
    — **Why:** the standalone install is node-version-independent, so the nvm machinery is dead weight — and removing it eliminates the v24-banner/v26-body mismatch at the root instead of re-labeling it (AC 7 satisfied by elimination).
    — **Done when:** `grep -c "^setup_nvm()" deploy/setup.sh` prints 0 (1 pre-edit) AND `grep -c "nvm install" deploy/setup.sh` prints 0 (≥2 pre-edit) AND `grep -c "Node.js v24" deploy/setup.sh` prints 0 (5 pre-edit) AND `bash -n deploy/setup.sh` exits 0.
    — **Consumers affected:** full-mode plan (one fewer step); fresh-machine users (hints instead of an nvm install); `setup.ps1` node-error text.
- [x] **5.3** `README.md`: add `--install-desktop` / `-InstallDesktop` and `--doctor` / `-Doctor` rows to the flag table (`| flag | ps1 param | description` format, lines ~447–474), and one prose line in the setup-modes paragraph (line ~90) naming the desktop and doctor modes.
    — **Why:** README is the usage-docs home; repo sync rules require flag docs to land with the flags.
    — **Done when:** `grep -c "install-desktop" README.md` prints ≥ 1 AND `grep -c "\-\-doctor" README.md` prints ≥ 1 (both 0 pre-edit).
    — **Consumers affected:** README readers.
    — **Done:** flag-table rows for --install-desktop/-InstallDesktop and --doctor/-Doctor + Install-policy prose paragraph + prerequisites line updated to the non-nvm wording. files: README.md; fixes: none

### Phase 6: Verification gate (full tier)
- [x] **6.1** `bash -n deploy/setup.sh` exits 0.
    — **Why:** syntax gate before any behavioral run.
    — **Done when:** exit code 0 with no output.
    — **Consumers affected:** all.
    — **Done:** exit 0, no output. files: none; fixes: none
- [x] **6.2** `npx -y bats tests/deploy_delegate.bats tests/test_setup_shim.bats tests/test_setup_ps1_vars.bats` exits 0 with counts 5/5/6 (`npx -y bats -c` per file matches baseline — bats is not installed locally; counts recorded in Technical Notes).
    — **Why:** the three suites pin the structural contracts this change touches (delegation order, shim source-ability + build_plan output, ps1 StrictMode/delegation).
    — **Done when:** exit 0 AND per-file `bats -c` output equals `5`, `5`, `6` (any drift = a pinned test was lost or added outside this plan's scope).
    — **Consumers affected:** CI.
    — **Done:** 16/16 bats ok (5/5/6 counts unchanged). files: none; fixes: none
- [x] **6.3** Live smoke on this machine (standalone flavor, post-cleanup): `--doctor -y` exits 0 with one PATH owner; `--install-desktop -d -y` exits 0 printing `[DRY-RUN]` lines and downloads nothing; `--skills-only -d -y` exits 0 (deploy path regression); `-C -y` exits 0 naming `standalone`; `--update -y` exits 0 naming the standalone update path without running npm.
    — **Why:** the ticket's behavioral ACs are only proven against a real flavor-diverse → clean machine; this host is that fixture.
    — **Done when:** all five invocations exit 0 with the named output signals, each prefixed with `export PATH="$HOME/.opencode/bin:$PATH";` (a fresh non-interactive shell does not source the bashrc PATH append — without the export, flavor resolves `none` and the `--update -y` none-branch would auto-install an npm duplicate mid-verification; counterexamples: pre-change, `--doctor`/`--install-desktop` are unknown-option errors that exit 1).
    — **Consumers affected:** none (read-only or dry-run invocations).
    — **Done:** 5/5 smoke invocations exit 0 with named signals (doctor single PATH owner; desktop DRY-RUN + zero tmp dirs; skills-only completes; -C and --update name standalone). files: none; fixes: none
- [x] **6.4** Write the gate memo (`tier=full` line) into this PLAN's `## Trace` section for the final tree.
    — **Why:** pipeline Step 10a cites the memo SHA in the PR body; `verification-loop-skill` contract.
    — **Done when:** `## Trace` section contains a `GATE <short-sha> tier=full` line whose short-sha matches the last implementation commit.
    — **Consumers affected:** PR creation (Step 10a).

## Technical Notes
- bats is not installed on the host — the gate uses `npx -y bats`. Baseline counts recorded pre-change: `deploy_delegate.bats` = 5, `test_setup_shim.bats` = 5, `test_setup_ps1_vars.bats` = 6 (16 total). No new tests are added by this plan; counts must be unchanged.
- Structural pins respected: `deploy_delegate.bats` pins `run_migration` < `deploy_content` < `RESOLVER_CONFIG_ONLY=true run_resolver` line order inside `deploy_agents()` — no edits inside that function; new step functions (`install_opencode_desktop`, `opencode_doctor`) go in the extracted-step-functions section BELOW `deploy_agents()`, matching the existing placement convention.
- `tests/test_setup_shim.bats` sources setup.sh and runs `build_plan` headless: all new code must be definition-only at source time (no top-level execution), and `build_plan`'s full/skills-only PLAN_STEPS content must not change.
- `setup.ps1` StrictMode audit (python) rejects any undeclared `$Var` read — the two new params must be declared in `param()`.
- `download_file()` has no dry-run gate; `install_opencode_desktop` gates explicitly (mirrors `install_pack_runtime`).
- Windows desktop arm cannot be executed on this Linux host — its code path is print-instruction-only and verified by inspection + code review (stated limitation, not a silent assumption).
- The curl installer is invoked through `run_cmd` single-string form: dry-run prints the command without eval; real runs eval the pipe (existing repo pattern, e.g. peonping installer).
- sudo is unavailable non-interactively on this host — desktop install probes `sudo -n` and falls back to printing the exact command (non-critical step, warn-and-continue).
- Machine evidence feeding the doctor design (2026-12-03): 6 installs found across nvm versions; one partial copy had a package dir with no bin links; npm `uninstall -g` reported `up to date` while leaving trees intact on stale node versions.

## Dependencies
None (no blocked-by tickets).

## Risks & Mitigation
- **npm-prefix edge cases on stale node versions** (observed: uninstall no-ops) → doctor prints per-version npm binary paths so cleanup commands target the right prefix; cleanup remains user-executed.
- **`readlink -f` absent or failing on Git Bash** → classification falls back to the unresolved path; worst case an install is classified `other`, which the never-fight rule treats as safe.
- **sudo-gated desktop installs fail headless** → non-critical step; exact command printed; mode completes with a warning (matches peonping semantics).
- **Flag/README drift** → help + README done-whens grep the exact flag spellings; ps1 parity pinned by the forwarding-table greps in 5.1.

## Trace
GATE df4733e tier=full lint=t(bash -n) typecheck=n.a build=n.a unit=t(16/16 bats after rebase onto origin/dev 42277e8; 5/5 live smokes) e2e=n.a
LOG rebase: origin/dev advanced (42277e8, #731); .gitignore EOF negation conflict resolved keep-both; full gate re-run green on df4733e per the stale-base re-gate rule
GATE e31a5d1 tier=full lint=t(bash -n) typecheck=n.a build=n.a unit=t(16/16 bats, counts 5/5/6 unchanged; 5/5 live smokes incl. doctor/desktop-dry/skills-only-dry/-C/--update) e2e=n.a
GATE d081b5f6 tier=light lint=t(bash -n) typecheck=n.a build=n.a unit=t(5.2 counts 0/0/0; setup_nodejs live present+absent; ps1_vars 6/6 + shim 5/5 via npx bats) e2e=n.a
LOG 5.2 USER-DIRECTED scope change (2026-12-03): nvm install dependency removed entirely — the standalone install is node-agnostic; AC 7 (banner matches installed version) is satisfied by eliminating the mismatched lines rather than re-labeling them
GATE 3e5abbf1 tier=light lint=t(bash -n) typecheck=n.a build=n.a unit=t(live --doctor -y: single PATH owner, opencode2=compat alias, no stale-copy cleanup lines; PLAN_MODE=doctor; combined --doctor --update exit 1) e2e=n.a
LOG 4.1 first live run flagged the installer's own opencode2 shim as stale — false positive; added same-dir compat-alias rule before the memo
GATE cfb9e642 tier=light lint=t(bash -n) typecheck=n.a build=n.a unit=t(dry-run desktop: exit 0, DRY-RUN output, zero tmp dirs; parse=true; combined exit=1 via build_plan + real CLI; build_plan=desktop+step; help greps=2) e2e=n.a
GATE 9e4ec996 tier=light lint=t(bash -n) typecheck=n.a build=n.a unit=t(live --update -y: standalone named, no npm install; live -C -y: standalone-managed line, exit 0) e2e=n.a
GATE e5b3d6ce tier=light lint=t(bash -n; shellcheck unavailable) typecheck=n.a build=n.a unit=t(source+flavor probe, empty-HOME and live-standalone) e2e=n.a

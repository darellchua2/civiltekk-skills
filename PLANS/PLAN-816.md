# PLAN: Uninstall picker for skills, subagents and plugins

**Branch**: feat/816
**Issue**: https://github.com/darellchua2/civiltekk-skills/issues/816
**Base**: dev

## Acceptance Criteria
- [x] Lists only installer-added items, with none pre-ticked
- [x] Warns when a remaining item needs a selected one
- [x] Backs up, then confirms with default no
- [x] `--dry-run` changes nothing; no names without a terminal exits non-zero
- [x] Clears records whose files are already gone
- [x] `setup.ps1` forwards the option

## Dependency & Consumer Map

| Node (file/module) | Depends on (must precede) | Consumers (who depends on this) | Change risk |
|---------------------|---------------------------|---------------------------------|-------------|
| `installer/uninstall-items.mjs` (new, pure) | `resolveSelection` in `installer/init.mjs` | `cmdRemove`, `deploy/tui.mjs` | medium |
| `installer/init.mjs` `cmdRemove` | the module above; #813's recorded-target rule | `remove`/`rm` verbs, `setup.sh` | high (deletes files) |
| `installer/tui-primitives.mjs` `multiSelect` | — | install wizard packs step, new flow | medium |
| `deploy/tui.mjs` flow `select-uninstall` | inventory module, `multiSelect` | `setup.sh` | low |
| `deploy/setup.sh` | all of the above | CLI, menu, `setup.ps1` | high |
| `deploy/setup.ps1`, `README.md`, `installer --help` | the flag | users; `tests/test_help_parity.bats` | low |

## Design

**Ownership.** The installer decides what is removable and removes it. `setup.sh` owns the mode, the backup and the confirmation. The TUI only collects names.

**What is listed.**
- Skills and subagents: names in the user manifest, at their recorded targets only.
- Plugins: catalog plugin files (`scanPluginNames`) present in the user plugins dir, plus the manifest's `plugins`. Companions (`pluginCompanions`) are not listed; one is removed with its plugin only when no remaining installed plugin or skill needs it. User-editable config beside `opencode.json` (`vibeguard.config.json`) is left in place and the output says so.
- Records whose files are gone at every recorded target: not listed one by one. One row, "Clear N records whose files are already gone", with the reserved name `missing`.

**Required-by.** For each installed entry that would remain, take its closure from `resolveSelection`; a selected name in that closure is "needed by" it. Warn, never block. Do not write a second edge walker.

**CLI.**
- `civiltekk-init remove <name...>`: several names, space or comma separated. All names are validated before anything is deleted; an unknown name exits non-zero with nothing removed when more than one name is given. The single-name outputs and the single-name dry-run JSON keep their current shape; with several names the dry run prints `{ dryRun, scope, items: [...], requiredBy: {name: [..]}, plugins: [...] }`.
- `civiltekk-init --list removable`: JSON inventory, read-only.
- `setup.sh --uninstall` opens the picker; `--uninstall a,b` names items; subcommand `uninstall [a,b]`; menu option 7, which runs alone like option 4.

**Flow in `setup.sh` (`uninstall_items`).** Resolve names (argument, else picker on a TTY, else error) → show the plan and warnings → stop here under `--dry-run` → confirm, default no → back up → `remove` → report. `prompt_yes_no` returns the default under `--yes`, so handle `AUTO_ACCEPT` explicitly: `--yes` with explicit names proceeds; `--yes` without names is an error, never "everything".

**Backup.** `restore_from_dir` replaces the whole skills and agents dirs, so a partial backup would destroy the rest on rollback. Take a full snapshot in the existing backup layout (`skills/`, `agents/`, `opencode.json`, `AGENTS.md`) plus `plugins/` and `.skill-manifest.json`. Copies removed from other tools' dirs go under `other-targets/<target>/`. Extend `restore_from_dir` to restore the manifest, and to copy `plugins/` back over without deleting others. If the backup fails, nothing is removed.

**After.** Say that a normal setup run puts plugins back, because plugins install by default.

## Implementation Phases

### Phase 1: Inventory and multi-name remove
- [x] **1.1** Tests in new `tests/test_uninstall.bats` (throwaway `HOME`): inventory lists only recorded items and never a hand-made skill dir; `requiredBy` names the remaining owner; two names remove both and nothing else; one unknown name among several removes nothing and exits non-zero; `missing` clears only records with no files left at any recorded target; a partly missing entry is not treated as gone; plugin removal takes a companion only when unshared; names containing `/` or `..` are rejected
    — **Why:** this code deletes user files
    — **Done when:** they fail on the unmodified tree
    — **Consumers affected:** CI only
    — **Done:** 14 tests in tests/test_uninstall.bats, all red on the unmodified tree (module absent, remove single-name only), then green; files: tests/test_uninstall.bats; fixes: none
- [x] **1.2** Add `installer/uninstall-items.mjs`, extend `cmdRemove`, add `--list removable`, update `--help`
    — **Why:** one owner for what may be deleted
    — **Done when:** 1.1 passes and all existing remove tests pass unedited
    — **Consumers affected:** `remove`, `rm`
    — **Done:** pure module (inventory, requiredBy via resolveSelection, companions, validation), cmdRemove takes several space/comma names, `missing` reserved name, user-config companions never deleted, backupOf/targetDirs map for setup.sh; files: installer/uninstall-items.mjs, installer/init.mjs, .github/workflows/release.yml; fixes: selected[kind] plural-key crash caught by 1.1 gate

### Phase 2: The picker
- [x] **2.1** Give `multiSelect` a scrolling window when the list is taller than the terminal; short lists render exactly as before. Put the window arithmetic in a small exported pure function and test that
    — **Why:** it draws every row today, so 100+ items corrupt the screen
    — **Done when:** the pure function's tests cover top, middle, bottom, and a terminal shorter than the list; they fail before the change
    — **Consumers affected:** wizard packs step
    — **Done:** `selectWindow(total, cursor, rows)` exported from installer/tui-primitives.mjs (pure, top/middle/bottom/rows=1/short-list covered), multiSelect renders the window with an `… a-b of n` indicator only when windowed — short lists byte-identical; files: installer/tui-primitives.mjs, tests/test_uninstall_picker.bats; fixes: none
- [x] **2.2** Add flow `select-uninstall` to `deploy/tui.mjs`: rows grouped by type, `(needed by X)` in the label, nothing ticked, writes the chosen names as a JSON array to `--out`; non-TTY exits 2; empty selection writes nothing and exits 1 as cancelled
    — **Why:** the ticket's checklist
    — **Done when:** tests cover the non-TTY exit and the row list through an exported pure row builder, including that none is pre-ticked
    — **Consumers affected:** `setup.sh`
    — **Done:** flowSelectUninstall reads the manifest/plugins dir under the throwaway-or-real HOME, inventory + neededByMap via the shared module and init.mjs's exported TARGETS (no forked table); rows via buildUninstallRows (checked:false everywhere); --out JSON array; non-TTY exit 2 before any prompt, cancel/empty exit 1 writing nothing; files: deploy/tui.mjs, installer/init.mjs; fixes: test pointed at tui-primitives for selectWindow (its real home)

### Phase 3: Setup mode
- [x] **3.1** Tests: `--uninstall a,b --yes` removes them and leaves a full backup; `--dry-run` leaves the throwaway home byte-identical; no names and no TTY exits non-zero and removes nothing; `--yes` with no names removes nothing; default answer at the prompt removes nothing; a failed backup removes nothing; rollback from that backup restores the removed item, keeps the others, and restores the manifest; the mode conflicts with `--quick`, `--select` and `--enable-pack`
    — **Why:** the ticket's safety criteria live here
    — **Done when:** they fail on the unmodified `setup.sh`
    — **Consumers affected:** CI only
    — **Done:** 12 tests in tests/test_uninstall_setup.bats (11 red pre-implementation; the no-TTY case rode the pre-change unknown-flag exit — the parse test is its red proof), incl. the beyond-plan round trip: three installs + one hand-made dir → uninstall one → rollback latest → whole-tree checksum identical; files: tests/test_uninstall_setup.bats; fixes: failed-backup injection moved to the inner SKILL.md (a chmod-000 skills dir empties the plan instead of failing the backup), round-trip caught the nested-duplicate backup bug
- [x] **3.2** Implement the flag, subcommand, menu option 7, plan branch, `validate_mode_conflicts` entries, `uninstall_items`, and the `restore_from_dir` additions. Do not run the install epilogue for this mode
    — **Why:** the deliverable
    — **Done when:** 3.1 passes with `tests/test_menu_multipick.bats`, `tests/test_plan_executor.bats` and `tests/test_backup_rollback.bats`
    — **Consumers affected:** all setup entry points
    — **Done:** --uninstall [NAMES] + `uninstall` subcommand + menu 7 (standalone, addons rejected at parse) + PLAN_MODE=uninstall (no install epilogue) + packless/add-on validator entries; uninstall_items: names → plan+warnings → dry-stop → default-no confirm → VERIFIED full backup (skills/, agents/, opencode.json, AGENTS.md, plugins/, .skill-manifest.json, other-targets/<t> with .dest markers) → remove → rollback hint on partial failure; restore_from_dir merges plugins/, restores the manifest and other-targets; files: deploy/setup.sh, installer/init.mjs; fixes: single-name dry JSON gained additive backupOf/targetDirs so one-name uninstalls get other-target backups too
- [x] **3.3** `setup.ps1` parameter forwarding with and without names (follow the `-Rollback` / `-RollbackTarget` pattern) and its pin in `tests/test_help_parity.bats`; `setup.sh --help`; README flag table and a short uninstall passage; `skills/civiltekk-skills-assistant/references/routes/catalog/maintain.md` remove section
    — **Why:** the Windows launcher silently drops unknown flags otherwise
    — **Done when:** the parity test covers the new arm and fails before it
    — **Consumers affected:** Windows users
    — **Done:** -Uninstall/-UninstallItems with the -or value-pattern + parity pin (red proof: parity test failed with setup.ps1 stashed); --help modes/options/subcommands text; README flag row + uninstalling passage; maintain.md remove section rewritten; files: deploy/setup.ps1, tests/test_help_parity.bats, deploy/setup.sh, README.md, skills/civiltekk-skills-assistant/references/routes/catalog/maintain.md; fixes: none

## Technical Notes
- bash 3.2: no associative arrays, guard empty arrays under nounset.
- Quote names and pass them as separate arguments; never build a command string from them.
- `package.json` `files` must ship the new module; `release.yml` runs `node --check` on listed files only.
- Phases 1 and 2 gate light, Phase 3 is the ticket exit gate (`tier=full`).

## Dependencies
blocked-by: #813 (recorded-target removal).

## Risks & Mitigation
- Deleting something the user wrote → recorded targets only, names validated, full backup, default no.
- Skill allow rules for removed items stay in `opencode.json`. They are inert; leave them.

## Trace

GATE eaab9cde tier=light lint=t typecheck=n.a build=- unit=t e2e=n.a (tests/test_uninstall.bats 14/14, tests/init.bats 56/56, test_help_parity+test_count_drift+test_select_items+test_setup_ps1_vars 40/40; node --check init.mjs uninstall-items.mjs; red proof: all 14 failed pre-implementation) +staged
GATE 4b2bad64 tier=light lint=t typecheck=n.a build=- unit=t e2e=n.a (tests/test_uninstall_picker.bats 7/7 — selectWindow+flow pins red pre-change; test_install_wizard+test_select_items+test_uninstall+init.bats 96/96; node --check tui-primitives/tui/init) +staged
LOG 3.1: full-suite run 1 of the exit gate was 974/975 — the one red was tests/test_subcommands.bats "help_documents_subcommands_and_new_flags", which pinned the exact subcommands alias line this ticket deliberately extends; updated the pin to the new line (uninstall added) and re-ran the gate below
GATE e14edeab tier=full lint=t typecheck=n.a build=- unit=t e2e=n.a (bash -n setup.sh; node --check init.mjs uninstall-items.mjs tui-primitives.mjs tui.mjs; build-registry --check agents=34 skills=79; git diff --check clean; shard suite 975/975 planned=975 ok=975 not_ok=0) +staged
LOG review R1 (all red evidence on de9eaff1, then fixed): (1) `--uninstall '*'` glob-expanded and removed every skill — test_uninstall_setup "glob characters are never expanded" red(rc0,both gone)→green; split via IFS=', ' read -r -a (no mapfile) for the argument and newline read -r for picker output. (2) "name --dry-run" dried the real run and logged Uninstalled; -y eaten as a name — allowlist ^[A-Za-z0-9][A-Za-z0-9._-]*$ in invalidRemovalName + setup-side pre-node validation + --uninstall arm treats any -* as flag; tests red→green (module, CLI, parse, e2e). (3) hand-written plugins/opencode-mine.ts was listed and removed — disk plugins now listed only if scanPluginNames(repo plugins) ships them or the manifest records them; same rule in cmdList, cmdRemove, tui.mjs (catalogPluginNames); test red→green. (4) existsSync read chmod-000 dirs and dangling links as gone and unknown targets as gone — pathPresent (lstat, ENOENT/ENOTDIR-only, anything else throws→exit non-zero nothing changed), probeRecordedTargets shared by inventory+removal (no-entry fallback probes opencode; unknown targets surfaced in the row, never missing), dangling link present and removable as link, scanUserPluginNames swallows ENOENT only; 4 tests red→green. (5) --uninstall missing / single gone record printed "Nothing to remove" — explicit recordChanges/missingRecords fields in BOTH dry shapes (note never parsed); 2 setup tests red→green. (6) symlinked skills/ backed up as a link — cp -R dir/. content copies (links inside stay links), restore_tree_over writes through a surviving link, per-planned-path verify (-e/-L + diff -r, symlinks by readlink match), symlink round trip red→green incl. nuked dotfiles target. (7) one-second mkdir -p + failure rm -rf could destroy an earlier backup — plain mkdir, -N suffix (resolve_backup_target resolves it), only our own dir deleted; sourced test red→green. (8) skill+agent dual name dropped both records but removed only the skill's files — skill+agent kind removes both; test red→green. (9) backup_dir=$( ) captured log lines so the rollback command was garbage — path via UNINSTALL_BACKUP_DIR; success and partial-failure outputs print exact `./setup.sh --rollback <ts>` commands, tests run them verbatim; both red→green. (10) "Uninstall complete!" after cancel/dry/nothing + unknown single name exit 0 through setup — UNINSTALL_COMPLETED gate + unknownNames field makes setup exit non-zero (installer single-name behavior unchanged); tests red→green. (11) plugins-back note now only when the plan removes plugins; test 1 inverted red→green + keep-case pinned. (12, by reading) create_pre_rollback_backup saves the manifest and plugins (content copies) too. (13) a,a deduped in splitRemovalArgs (Set) + setup-side; test red→green. (14) menu hint "(1-3, or 4 or 7 on their own)" / "(0-3, ...)"; grep test red→green. Harness fix: run_setup now printf-%q-quotes args (it silently dropped quotes, so the flags-as-names token never reached the split as one argument). Round-trip extended: symlinked skills/ variant + two-target (opencode+claude) variant, snapshot now covers ~/.claude too.
GATE de9eaff1 tier=full lint=t typecheck=n.a build=- unit=t e2e=n.a (bash -n setup.sh; node --check init.mjs uninstall-items.mjs tui-primitives.mjs tui.mjs; build-registry --check; git diff --check clean; shard suite planned=997 ok=997 not_ok=0; affected suites first: uninstall×3 files + init + backup_rollback + menu_multipick + subcommands + help_parity 184/184) +staged
LOG review R2 (all red evidence on a0845784): (1) BLOCKING — flowSelectUninstall read parsed.out but the shared parseArgs returns {opts,rest}, so --out was never seen: the picker printed JSON to stdout, setup.sh's temp file stayed empty, the run died on "No items named"; pty e2e "picker in a real terminal" red→green — python3 pty drives setup.sh --uninstall (text-triggered, 120s hard timeout): space toggles the first row, Enter, y → skill gone, other kept, backup exists; second case answers plain Enter at "Proceed with uninstall?" → "Uninstall cancelled", nothing removed, no backup. (2) 140-char labels wrapped on 80 columns and the one-line-per-row redraw corrupted the screen — truncateText (pure, exported, "…" clip, fitting rows byte-identical) applied to the label before colouring; needed-by labels cap at two owners + "+N more"; picker tests 8/9/10 red→green (the old row-template grep pin updated: rendering deliberately restructures, byte-identity now pinned by truncateText). (3) readJsonSyncMaybe read a corrupt/unreadable manifest as "nothing installed" → setup reported a cancel — readManifestStrict (missing=null, corrupt/unreadable=throw with a fix-it message), picker exits 3 on load error, and setup.sh's picker branch now distinguishes rc 3 (error, nothing removed) from 1/2 (cancel); strict-reader test + pty corrupt-manifest case red→green. (4) unparsable picker output printed a node stack trace then "No items named" — the parse is guarded (one clear line, rc≠0, nothing removed); pty stub-picker case (real uninstall_items path with an --out-writing stub) red→green, asserting no stack lines. (5) restore_tree_over resolved one hop, so skills→mid→realdir left stale top-level files and swallowed clear/copy errors — full chain resolution (cd -P && pwd -P, textual walk for dangling chains), failures returned; restore_from_dir propagates and rollback exits non-zero with a keep-your-backup message; chain test red→green (stale-marker cleared, unreadable target → non-zero). (6) pre_dir=$(create_pre_rollback_backup) captured log lines (the visible hint survived only because basename kept the last line) — path now via PRE_ROLLBACK_BACKUP_DIR; sourced contract test red→green plus the e2e hint-timestamp pin. (7) the plan line for an unknown name said "record only, no files left" — it now reads "not installed by this tool"; e2e test red→green.
GATE a0845784 tier=full lint=t typecheck=n.a build=- unit=t e2e=n.a (bash -n setup.sh; node --check init.mjs uninstall-items.mjs tui-primitives.mjs tui.mjs; build-registry --check agents=34 skills=79; git diff --check clean; shard suite planned=1009 ok=1009 not_ok=0; affected suites first 222/222 incl. the new pty file) +staged
LOG CI run 51083265630 red: tests/test_uninstall_pty.bats wrote to /tmp/opencode, which CI runners do not have; moved to BATS_TEST_TMPDIR and dropped leftover debug logs
GATE 738a6e35+staged tier=full lint=t typecheck=n.a build=- unit=t e2e=n.a (shard-suite planned=1009 ok=1009 not_ok=0; test-only change)

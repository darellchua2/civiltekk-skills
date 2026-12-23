# PLAN: Let add take several names

**Branch**: feat/831
**Issue**: https://github.com/darellchua2/civiltekk-skills/issues/831
**Base**: dev

## Acceptance Criteria
- [x] `add a b c` and `add a,b,c` install every named skill and subagent with their dependencies
- [x] If any name is unknown, nothing is installed, every unknown name is listed, and the exit code is not 0
- [x] Repeated names are installed once
- [x] It works with `--project`, `--target` (including `auto`), `--dry-run` and `--no-deps`
- [x] A single name behaves as before

## Dependency & Consumer Map

| Node (file/module) | Depends on (must precede) | Consumers (who depends on this) | Change risk |
|---------------------|---------------------------|---------------------------------|-------------|
| `installer/init.mjs` `cmdAdd` | — | the CLI, `npx … add`, `setup.sh` callers | medium |

## Implementation Phases

### Phase 1: Several names
- [x] **1.1** Tests in `tests/init.bats` (or a new file if it fits better), through the CLI in a throwaway `HOME`: spaces, commas, both mixed; a skill plus a subagent; duplicates; one unknown among known names writes nothing at all; two unknown names are both listed; `--project`, one `--target`, `--target auto`, `--dry-run` (still one valid JSON document listing everything) and `--no-deps`
    — **Why:** the current failure is silent
    — **Done when:** the multi-name cases fail on the unmodified tree
    — **Consumers affected:** CI only
    — **Done:** 17 tests in new `tests/test_init_add_multi.bats` (all 1.1 cases plus single-name regression pins); red run on unmodified tree: 14 multi-name failures, 3 single-name sanity passes; files: tests/test_init_add_multi.bats; fixes: none
- [x] **1.2** Implement in `cmdAdd`: split like `remove` does (reuse `splitRemovalArgs`, renamed if its name no longer fits), validate all names before writing, resolve them as one selection so there is one write and one manifest update. Keep the "also installing required skill" notice, naming what requires it. Update the CLI help and README
    — **Why:** the deliverable
    — **Done when:** 1.1 and the existing installer tests pass
    — **Consumers affected:** CLI users
    — **Done:** `cmdAdd` splits via `splitRemovalArgs` → renamed `splitNameArgs` (add+remove share it), validates every name before the first write (all-or-nothing; every unknown listed, exit 2; single-unknown message byte-identical to before), resolves one selection per run, notice attributes each dep to its requesting name(s) and never reports a user-named skill; help + README §1 updated; files: installer/init.mjs, installer/uninstall-items.mjs, README.md; fixes: none

## Technical Notes
- One phase, so its gate is the ticket exit gate (`tier=full`).

## Trace
- LOG 1.1 red run on unmodified tree (37c5585e): `bats tests/test_init_add_multi.bats` → not ok 1–14 (every multi-name case), ok 15–17 (single-name sanity); the silent first-name-only bug reproduced.
- LOG affected suites after implementation: init.bats + test_requires_skills.bats + test_ships_plugins.bats + test_uninstall.bats + test_uninstall_picker.bats + parse_arguments.bats + test_installer_config_guard.bats = 145 ok / 0 not ok; test_skill_advisor.bats + update.bats = 30 ok / 0 not ok; test_dry_run_leaks.bats 0 not ok; tests/test_init_add_multi.bats 17/17 ok.
- LOG static gate: `bash -n deploy/setup.sh` ok; `node --check installer/init.mjs installer/uninstall-items.mjs` ok; `node installer/build-registry.mjs --check` → "registry OK (agents=34, skills=77, no drift)"; `git diff --check` clean.
- LOG full suite (shard-suite, 10 isolated shards): planned=1093 ok=1093 not_ok=0 shard_exits= 10 exit=0.
- GATE 37c5585e+staged tier=full lint=t typecheck=n.a build=- unit=t e2e=n.a

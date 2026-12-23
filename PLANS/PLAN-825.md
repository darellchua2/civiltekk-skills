# PLAN: Make setup previews leave no trace

**Branch**: feat/825
**Issue**: https://github.com/darellchua2/civiltekk-skills/issues/825
**Base**: dev

## Acceptance Criteria
- [x] No dry-run mode creates or removes anything in the home directory apart from the log file
- [x] Empty backup folders don't count towards the number kept
- [x] The preview says "Would remove", never "Cleaned up"

## Dependency & Consumer Map

| Node (file/module) | Depends on (must precede) | Consumers (who depends on this) | Change risk |
|---------------------|---------------------------|---------------------------------|-------------|
| `deploy/setup.sh` `create_backup` | — | every step that backs up a file; `deploy_user_agents_md` checks the backup exists before writing | high |
| `deploy/setup.sh` `cleanup_old_backups` | — | end of every deploy; deletes folders | high |

## Implementation Phases

### Phase 1: Previews change nothing
- [x] **1.1** Tests in `tests/test_dry_run_leaks.bats`: compare a listing with checksums of a throwaway `HOME` before and after `--dry-run` for `--quick`, `--skills-only`, `--skills-only --all`, `--models-only`, `--rollback latest` and `--uninstall <name>`, on a home that already has config, an outdated `AGENTS.md`, content and seven backups; only the log file may differ. Retention: five full backups plus three newer empty folders, a real run keeping five deletes no full backup. The preview output contains no "Cleaned up". Positive control: the same real run does create a backup and does remove the oldest
    — **Why:** deleting a good backup can't be undone
    — **Done when:** the leak, retention and message cases fail on the unmodified tree
    — **Consumers affected:** CI only
    — **Done:** eight tests appended (6 dry-run listing+checksum comparisons, 1 retention/symlink/exact-pattern unit, 1 real-run positive control); all six modes run the real `deploy/setup.sh --dry-run --yes` in a throwaway HOME with a real one-item install as content. Red on the unmodified rebased tree: `--quick`/`--skills-only`/`--skills-only --all` leaked the empty backup folder + `.dry-run-preview/` + said "Cleaned up 5 old backup(s)"; `--models-only` leaked only the preview dir; `--rollback latest`/`--uninstall` were already clean; the retention unit deleted full backups; the positive control showed the real run deleting every full backup. Fixture note: the retention fixture is five full + three empty + one odd-named empty folder (the plan's prose says "seven backups" but the retention spec "five full plus three newer empty" is what the assertions pin); files: `tests/test_dry_run_leaks.bats`; fixes: none. Round 1 review added a fifth scenario (interrupted dry run) as test 19, driven through a pty per the shared pattern (a background child ignores SIGINT); its pin was verified by temporarily reverting the INT trap (red: PREVIEW-REMAINS) and restoring
- [x] **1.2** Fix `create_backup`, `cleanup_old_backups` and any other write the listing test exposes. Count and keep only non-empty folders. Remove an empty one only if its name matches the timestamp pattern exactly, using `rmdir`, and never in a dry run
    — **Why:** the deliverable
    — **Done when:** 1.1 passes with `tests/test_backup_rollback.bats`, `tests/test_agents_md_local_section.bats` and `tests/test_uninstall_setup.bats`
    — **Consumers affected:** all setup modes
    — **Done:** `create_backup` mkdirs through `run_cmd` and only when a file exists; `cleanup_old_backups` counts only non-empty folders, rmdirs empty folders whose name matches `^\.opencode-backup-[0-9]{8}_[0-9]{6}$` exactly (never in dry run, preview says "Would remove"), and dry runs no longer print "Cleaned up"; the listing test also exposed the resolver's `.dry-run-preview/` staging left in the home and the `KEEP_MODELS_FROM` tmp capture surviving an aborted run — main's epilogue now removes the preview dir at the end of a dry run and drops an unconsumed capture. After the #826 rebase the run_resolver/setup_config/capture_old_models restriction was lifted and these were fixed in place; files: `deploy/setup.sh`, `tests/test_dry_run_leaks.bats`; fixes: none. Round 1 review: retention now orders by the timestamp in the name across both prefixes (a plain path sort -r ranked every `.opencode-update-backup-*` ahead of every `.opencode-backup-*` and a keep-5 real run deleted its own fresh backups); only managed names (`<prefix>-YYYYMMDD_HHMMSS` with an optional `-N` collision suffix, N ordered numerically) are counted or deleted, and this run's own `$BACKUP_DIR` is never a deletion candidate; the empty-folder rmdir uses the same name rule; `cleanup_run_traces` removes the preview dir (fixed `${CONFIG_DIR}/.dry-run-preview` path, dry runs only) and drops an unconsumed models capture on every exit path — epilogue, `cleanup_on_error`, INT trap — with exit codes unchanged; no README/help/log text pointed users at the preview folder, so nothing needed correcting there; the `create_backups` fixture helper in `tests/cleanup_old_backups.bats` generated `YYYYMMDD_010N` (4-digit time) names, which are not managed backup names, and was moved to real `YYYYMMDD_HHMMSS` timestamps; files: `deploy/setup.sh`, `tests/cleanup_old_backups.bats`, `tests/test_dry_run_leaks.bats`; fixes: none

## Technical Notes
- A run in the same second as an earlier one shares its backup name; don't remove a folder another run may be filling. `rmdir` is safe for that.
- One phase, so its gate is the ticket exit gate (`tier=full`).

## Trace
- LOG tests-first (on 14dc2761, the unmodified rebased tree): the eight new #825 tests fail where they must — `dry_run_{quick,skills_only,skills_only_all,models_only}_leaves_no_trace` (empty backup folder created, `.dry-run-preview/` staged in the home, preview says "Cleaned up 5 old backup(s)" and names every full backup as a removal), `real_cleanup_keeps_full_backups_and_rmdirs_only_exact_pattern_empties` (retention counted the empty folders and rm -rf'd full backups), `real_run_creates_backup_and_removes_the_oldest_positive_control` (the real run deleted every full backup, e.g. `data-2` gone); `--rollback latest` and `--uninstall` were already clean and passed, pinning that.
- LOG round-1 review tests-first (on the round-0 fix, before it): `retention_orders_by_name_timestamp_across_prefixes`, `same_second_collision_suffixes_order_numerically`, `a_non_matching_backup_name_is_never_counted_or_deleted` and `cleanup_never_deletes_this_run_s_own_backup_folder` all red in `tests/cleanup_old_backups.bats`; `interrupted_dry_run_leaves_no_preview_folder` red in `tests/test_dry_run_leaks.bats`.
- LOG round-1 implementation: `cleanup_old_backups` now keys rows on `TS<TAB>N<TAB>name` and sorts `-k1,1r -k2,2nr` so retention orders by the name timestamp across both prefixes with numeric collision suffixes; a single managed-name regex governs counting, deletion and the empty-folder rmdir; the run's own `$BACKUP_DIR` is filtered out of the deletion candidates; `cleanup_run_traces` (preview dir + models capture) is wired into main's epilogue, `cleanup_on_error` and the INT trap. The pty INT pin was verified by temporarily reverting the trap (red PREVIEW-REMAINS) and restoring.
- GATE 14dc2761+staged tier=full lint=t typecheck=n.a build=- unit=t e2e=n.a — `bash -n deploy/setup.sh` ok; no changed .mjs (node --check n.a.); `node installer/build-registry.mjs --check` ok (agents=34, skills=79, no drift); `git diff --check` ok; shard suite planned=1067 ok=1067 not_ok=0, 10 shards exit=0.
- CI: newer `gh` writes `~/.local/state/gh/device-id` on any call, so the three content-mode listing tests failed there; `gh` is now stubbed in that fixture and a failure names the changed paths.

# PLAN: Make setup previews leave no trace

**Branch**: feat/825
**Issue**: https://github.com/darellchua2/civiltekk-skills/issues/825
**Base**: dev

## Acceptance Criteria
- [ ] No dry-run mode creates or removes anything in the home directory apart from the log file
- [ ] Empty backup folders don't count towards the number kept
- [ ] The preview says "Would remove", never "Cleaned up"

## Dependency & Consumer Map

| Node (file/module) | Depends on (must precede) | Consumers (who depends on this) | Change risk |
|---------------------|---------------------------|---------------------------------|-------------|
| `deploy/setup.sh` `create_backup` | — | every step that backs up a file; `deploy_user_agents_md` checks the backup exists before writing | high |
| `deploy/setup.sh` `cleanup_old_backups` | — | end of every deploy; deletes folders | high |

## Implementation Phases

### Phase 1: Previews change nothing
- [ ] **1.1** Tests in `tests/test_dry_run_leaks.bats`: compare a listing with checksums of a throwaway `HOME` before and after `--dry-run` for `--quick`, `--skills-only`, `--skills-only --all`, `--models-only`, `--rollback latest` and `--uninstall <name>`, on a home that already has config, an outdated `AGENTS.md`, content and seven backups; only the log file may differ. Retention: five full backups plus three newer empty folders, a real run keeping five deletes no full backup. The preview output contains no "Cleaned up". Positive control: the same real run does create a backup and does remove the oldest
    — **Why:** deleting a good backup can't be undone
    — **Done when:** the leak, retention and message cases fail on the unmodified tree
    — **Consumers affected:** CI only
- [ ] **1.2** Fix `create_backup`, `cleanup_old_backups` and any other write the listing test exposes. Count and keep only non-empty folders. Remove an empty one only if its name matches the timestamp pattern exactly, using `rmdir`, and never in a dry run
    — **Why:** the deliverable
    — **Done when:** 1.1 passes with `tests/test_backup_rollback.bats`, `tests/test_agents_md_local_section.bats` and `tests/test_uninstall_setup.bats`
    — **Consumers affected:** all setup modes

## Technical Notes
- A run in the same second as an earlier one shares its backup name; don't remove a folder another run may be filling. `rmdir` is safe for that.
- One phase, so its gate is the ticket exit gate (`tier=full`).

## Trace

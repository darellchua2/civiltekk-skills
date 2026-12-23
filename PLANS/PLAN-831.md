# PLAN: Let add take several names

**Branch**: feat/831
**Issue**: https://github.com/darellchua2/civiltekk-skills/issues/831
**Base**: dev

## Acceptance Criteria
- [ ] `add a b c` and `add a,b,c` install every named skill and subagent with their dependencies
- [ ] If any name is unknown, nothing is installed, every unknown name is listed, and the exit code is not 0
- [ ] Repeated names are installed once
- [ ] It works with `--project`, `--target` (including `auto`), `--dry-run` and `--no-deps`
- [ ] A single name behaves as before

## Dependency & Consumer Map

| Node (file/module) | Depends on (must precede) | Consumers (who depends on this) | Change risk |
|---------------------|---------------------------|---------------------------------|-------------|
| `installer/init.mjs` `cmdAdd` | — | the CLI, `npx … add`, `setup.sh` callers | medium |

## Implementation Phases

### Phase 1: Several names
- [ ] **1.1** Tests in `tests/init.bats` (or a new file if it fits better), through the CLI in a throwaway `HOME`: spaces, commas, both mixed; a skill plus a subagent; duplicates; one unknown among known names writes nothing at all; two unknown names are both listed; `--project`, one `--target`, `--target auto`, `--dry-run` (still one valid JSON document listing everything) and `--no-deps`
    — **Why:** the current failure is silent
    — **Done when:** the multi-name cases fail on the unmodified tree
    — **Consumers affected:** CI only
- [ ] **1.2** Implement in `cmdAdd`: split like `remove` does (reuse `splitRemovalArgs`, renamed if its name no longer fits), validate all names before writing, resolve them as one selection so there is one write and one manifest update. Keep the "also installing required skill" notice, naming what requires it. Update the CLI help and README
    — **Why:** the deliverable
    — **Done when:** 1.1 and the existing installer tests pass
    — **Consumers affected:** CLI users

## Technical Notes
- One phase, so its gate is the ticket exit gate (`tier=full`).

## Trace

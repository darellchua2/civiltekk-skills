# PLAN: Install skills and subagents only on request

**Branch**: feat/815
**Issue**: https://github.com/darellchua2/civiltekk-skills/issues/815
**Base**: dev

## Acceptance Criteria
- [ ] A fresh default, `--quick` or `--skills-only` run installs no skills or subagents
- [ ] `--all` installs the full catalog
- [ ] Re-runs update installed items without restoring deleted ones
- [ ] `setup.ps1`, menu, wizard, help, README and `MIGRATION.md` match

## Dependency & Consumer Map

| Node (file/module) | Depends on (must precede) | Consumers (who depends on this) | Change risk |
|---------------------|---------------------------|---------------------------------|-------------|
| `deploy/setup.sh` `deploy_content` | a new `INSTALL_ALL` flag | `deploy_agents` in the full, quick and skills-only plans | high (changes the default) |
| `deploy/setup.sh` args, menu, conflicts, help, summary | the flag | CLI, `setup.ps1`, menu | medium |
| `deploy/tui.mjs` install wizard, `apply_install_plan` | the flag | `--from-plan` | medium |
| `deploy/setup.ps1` | the flag | Windows; `tests/test_help_parity.bats` | low |
| `README.md`, `MIGRATION.md`, `AGENTS.md` | final behaviour | users, scripts | low |

## Design

| Run | Skills and subagents |
|---|---|
| default, `--quick`, `--skills-only` | manifest present: `init.mjs update --prune`. No manifest: install nothing and say how to add some |
| `--select` | the picks and what they require (unchanged) |
| `--all` | today's path: `init.mjs add --all --yes`, then `update --prune` |

- `--all` is a modifier on the config-deploy modes (full, quick, skills-only). It conflicts with `--select`, with `--uninstall`, and with every mode that deploys no content; use the same style of error as `--enable-pack`.
- Plugins and config still deploy by default. MCP packs are unchanged.
- `--skills-only` keeps its name for existing scripts, but is described as "config only" in the menu, wizard, help and README.
- The menu gets add-on 8, "Install the full skill and subagent catalog". Picking 6 and 8 together is rejected.
- The wizard gets one new step, "Skills and subagents": none (default), choose items, full catalog. The plan gains `content: "none" | "select" | "all"`. A missing field means `none`; any other value is rejected. The step is skipped for the `update` mode.
- An existing install with no manifest is not adopted silently: the message names `--all`.

## Implementation Phases

### Phase 1: The default
- [ ] **1.1** Tests in new `tests/test_install_on_request.bats`, real runs of the plan with a throwaway `HOME` and the stubs `tests/test_skills_only_parity.bats` uses: a fresh run of each of the three modes leaves no skill or subagent files and still deploys `opencode.json`, `AGENTS.md` and plugins; `--all` installs every registry entry; with two items installed and one deleted from disk, a re-run refreshes the first when its source hash differs, does not restore the second, and adds nothing else; a registry-removed entry is still pruned; `--dry-run` writes nothing; `--all` conflicts as designed
    — **Why:** this is a breaking change to the main path
    — **Done when:** the fresh-run and `--all` cases fail on the unmodified tree
    — **Consumers affected:** CI only
- [ ] **1.2** Add `INSTALL_ALL`, `--all`, the conflict checks, and the branch in `deploy_content`. Keep the content snapshot before any write. Keep the resolver, pack and skill-profile steps running as now
    — **Why:** the deliverable
    — **Done when:** 1.1 passes; tests that pinned the blanket default are updated to pass `--all`/`INSTALL_ALL=true`, not deleted
    — **Consumers affected:** every setup user
- [ ] **1.3** Correct the output. Counts described as configured, deployed or installed must count what is on disk, not the repo catalog; "available" counts may use the catalog. When nothing is installed, print one line saying so with the three ways to add items (`--select`, `--all`, `npx … add <name>`). The hand-written agent lists in the config echo, summary and next steps must not claim agents that are absent
    — **Why:** setup would otherwise report 34 agents on a machine that has none
    — **Done when:** a test asserts a fresh run's summary does not claim installed catalog agents
    — **Consumers affected:** none

### Phase 2: Menu, wizard and Windows
- [ ] **2.1** Tests, then implementation, for menu add-on 8, the wizard `content` field and its mapping in `apply_install_plan` (including a plan with no `content` field and one with a bad value), and `-All` in `setup.ps1` with its parity pin
    — **Why:** every entry point must agree on the default
    — **Done when:** new assertions fail first, then pass with `tests/test_menu_multipick.bats`, `tests/test_install_wizard.bats` and `tests/test_help_parity.bats`
    — **Consumers affected:** wizard, menu and Windows users

### Phase 3: Documentation
- [ ] **3.1** Update `setup.sh --help` and header comments, the README install table, section 2, the redeploy contract and the flag table; every documented command meant to install the whole stack gains `--all`. Search the repo for other callers of the old behaviour
    — **Why:** the README's scripted "whole stack" command stops installing the catalog
    — **Done when:** no document claims a default run installs the catalog
    — **Consumers affected:** scripts and CI
- [ ] **3.2** `MIGRATION.md` entry headed as a breaking change: what changed, add `--all` to keep the old behaviour, existing installs keep updating, and the shipped commands that need a skill or subagent installed first, read from `deploy/opencode.json`: `/run-plan`, `/create-ticket`, `/review-arch`, `/review-inline`, `/worktree-pipeline-preview`
    — **Why:** those commands are configured but not usable on a bare install
    — **Done when:** the entry lists each command with the entry it needs
    — **Consumers affected:** upgraders

## Technical Notes
- `init.mjs update` reports deleted items as `missing` and does not restore them; rely on that and pin it.
- `update` exits 2 without a manifest, so check for the manifest rather than parsing the exit code.
- bash 3.2 rules apply.
- Phases 1 and 2 gate light, Phase 3 is the ticket exit gate (`tier=full`).
- The final commit and PR title carry `!`, and the body a `BREAKING CHANGE:` paragraph, so the release is a major version.

- `deploy_user_agents_md` prints the merge helper's raw JSON line on a migration; drop it while correcting the output in 1.3.
- Uninstalling an item (#816) removes its record, so a normal re-run must not bring it back. Pin that.

## Dependencies
Follows #816, which edits the same menu and flag code.

## Risks & Mitigation
- Scripts relying on the full catalog get none → major version, MIGRATION entry, and the run's own output says how to add items.

## Trace

# PLAN: Install skills and subagents only on request

**Branch**: feat/815
**Issue**: https://github.com/darellchua2/civiltekk-skills/issues/815
**Base**: dev

## Acceptance Criteria
- [x] A fresh default, `--quick` or `--skills-only` run installs no skills or subagents
- [x] `--all` installs the full catalog
- [x] Re-runs update installed items without restoring deleted ones
- [x] `setup.ps1`, menu, wizard, help, README and `MIGRATION.md` match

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
- [x] **1.1** Tests in new `tests/test_install_on_request.bats`, real runs of the plan with a throwaway `HOME` and the stubs `tests/test_skills_only_parity.bats` uses: a fresh run of each of the three modes leaves no skill or subagent files and still deploys `opencode.json`, `AGENTS.md` and plugins; `--all` installs every registry entry; with two items installed and one deleted from disk, a re-run refreshes the first when its source hash differs, does not restore the second, and adds nothing else; a registry-removed entry is still pruned; `--dry-run` writes nothing; `--all` conflicts as designed
    — **Why:** this is a breaking change to the main path
    — **Done when:** the fresh-run and `--all` cases fail on the unmodified tree
    — **Consumers affected:** CI only
    — **Done:** 13 tests in `tests/test_install_on_request.bats` driving real `main` runs (throwaway HOME, parity-test stubs); fresh default/quick/skills-only, `--all` catalog parity, rerun refresh/no-restore, prune, 2× dry-run, empty manifest, all-files-gone, conflicts. On the unmodified tree 10 of 13 failed (fresh runs installed the catalog; `add --all` on rerun resurrected the deleted skill; `--all` was an unknown option) — recorded here as the required red. files: tests/test_install_on_request.bats; fixes: none
- [x] **1.2** Add `INSTALL_ALL`, `--all`, the conflict checks, and the branch in `deploy_content`. Keep the content snapshot before any write. Keep the resolver, pack and skill-profile steps running as now
    — **Why:** the deliverable
    — **Done when:** 1.1 passes; tests that pinned the blanket default are updated to pass `--all`/`INSTALL_ALL=true`, not deleted
    — **Consumers affected:** every setup user
    — **Done:** `INSTALL_ALL` flag + `--all` parse arm; conflict block in `validate_mode_conflicts` mirroring the `--enable-pack` style (all no-content modes + `--select`); `deploy_content` branches: `--all` keeps today's `add --all` + warn-only convergence pass verbatim (deploy_delegate pins intact), default refreshes via `update --prune` with the manifest FILE as the no-manifest signal (exit 2 never swallowed — a failing update fails the step), missing items get the `--uninstall missing` hint. No existing test pinned the blanket default at the setup.sh layer, so none needed updating. files: deploy/setup.sh; fixes: none
- [x] **1.3** Correct the output. Counts described as configured, deployed or installed must count what is on disk, not the repo catalog; "available" counts may use the catalog. When nothing is installed, print one line saying so with the three ways to add items (`--select`, `--all`, `npx … add <name>`). The hand-written agent lists in the config echo, summary and next steps must not claim agents that are absent
    — **Why:** setup would otherwise report 34 agents on a machine that has none
    — **Done when:** a test asserts a fresh run's summary does not claim installed catalog agents
    — **Consumers affected:** none
    — **Done:** config echo now states catalog-available counts + the on-request note (hand list dropped); summary agents block and skills line count from disk with the add-items hint when zero; next-steps agents block likewise (usage line only when agents exist); `deploy_content` success lines count dest dirs; `agents_merge_write` no longer leaks the merge helper's raw JSON into the run log. `fresh_quick_run_installs_no_content` pins the output truth. files: deploy/setup.sh; fixes: none

### Phase 2: Menu, wizard and Windows
- [x] **2.1** Tests, then implementation, for menu add-on 8, the wizard `content` field and its mapping in `apply_install_plan` (including a plan with no `content` field and one with a bad value), and `-All` in `setup.ps1` with its parity pin
    — **Why:** every entry point must agree on the default
    — **Done when:** new assertions fail first, then pass with `tests/test_menu_multipick.bats`, `tests/test_install_wizard.bats` and `tests/test_help_parity.bats`
    — **Consumers affected:** wizard, menu and Windows users
    — **Done:** parse_menu_selection gains add-on 8 (6+8 rejected, 4/7 remain standalone, error text names it); menu renders option 8 and main maps `MENU_ADDON_ALL` → `INSTALL_ALL`; wizard gains the "Skills and subagents" step (none default, choose items, full catalog; skipped for update mode; plan field `content` omitted for update plans) and `apply_install_plan` validates/maps `content` (missing/none → nothing, select → `SELECT_ITEMS`, all → `INSTALL_ALL`, bad value → plan rejected); setup.ps1 gains `-All` with the same-line parity pin in test_help_parity. New PTY file `tests/test_install_on_request_pty.bats` drives the real wizard (both content choices) and a real menu run `2,8` that deploys the full catalog end to end. Red-first: the new menu/wizard/parity assertions failed on the Phase 1 tree (no addon 8, no content field, no -All). files: deploy/setup.sh, deploy/tui.mjs, deploy/setup.ps1, tests/test_menu_multipick.bats, tests/test_install_wizard.bats, tests/test_help_parity.bats, tests/test_install_on_request_pty.bats; fixes: PTY driver keys were eaten by python `splitlines()` (real CR bytes as line terminators) — PHASES now carries literal escape text; two more interactive prompts surfaced by the real menu run (v2 migration, laya-guard pre-pull) answered in the driver; `deploy_content`'s counts were computed before the install landed — now counted at log time

### Phase 3: Documentation
- [x] **3.1** Update `setup.sh --help` and header comments, the README install table, section 2, the redeploy contract and the flag table; every documented command meant to install the whole stack gains `--all`. Search the repo for other callers of the old behaviour
    — **Why:** the README's scripted "whole stack" command stops installing the catalog
    — **Done when:** no document claims a default run installs the catalog
    — **Consumers affected:** scripts and CI
    — **Done:** help (header comments, SETUP MODES rows for --quick/--skills-only/--all, OPTIONS, EXAMPLES, catalog sections labelled "installed on request", menu labels 1/2 reworded config-only); README (whole-stack table rows, §2 rewritten around the on-request default, wizard/menu paragraph with add-on 8 + content step, redeploy contract rewritten as refresh-never-restore, flag table --all row + reworded --quick/--skills-only, "What setup does", skill-profile sentence). Sweep results — blanket-catalog paths: deploy_content `add --all` (gated on INSTALL_ALL — changed); deploy_agents callers in the full/skills-only plans (step kept, content behavior changed inside); menu 0-3 and --from-plan (flags/plan mapping — changed); wizard (content step — changed); presets (models.json + deploy-plan.json consumed only with --select — deliberate, no change); --enable-pack (config toggle — deliberate); npx entry point (per-item by design, `add --all` explicit — deliberate); setup.ps1 (-All added); setup.cmd (verbatim %* forward, inherits -All). Doc callers of the old default: skills/civiltekk-skills-assistant/references/routes/catalog.md full-stack route (updated); documentation-sync references pin catalog counts only (still accurate). deploy/.AGENTS.md untouched. The reworded skill-profile sentence's count pin moved with it in tests/test_count_drift.bats (same-PR pin update, per that file's header contract). files: deploy/setup.sh, deploy/tui.mjs, README.md, AGENTS.md, skills/civiltekk-skills-assistant/references/routes/catalog.md, tests/test_count_drift.bats; fixes: none
- [x] **3.2** `MIGRATION.md` entry headed as a breaking change: what changed, add `--all` to keep the old behaviour, existing installs keep updating, and the shipped commands that need a skill or subagent installed first, read from `deploy/opencode.json`: `/run-plan`, `/create-ticket`, `/review-arch`, `/review-inline`, `/worktree-pipeline-preview`
    — **Why:** those commands are configured but not usable on a bare install
    — **Done when:** the entry lists each command with the entry it needs
    — **Consumers affected:** upgraders
    — **Done:** TL;DR bullet + section "Deploys install skills and subagents only on request (#815) — BREAKING": what changed, the `--all` command, the refresh-never-restore re-run contract, and the command→entry table read from deploy/opencode.json (`/run-plan` → plan-execution-skill; `/create-ticket` → ticketing-skill; `/review-arch` → architecture-review-subagent; `/review-inline` → architecture-review-skill; `/worktree-pipeline-preview` → worktree-pipeline-skill). files: MIGRATION.md; fixes: none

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

- Pre-flight: base c4d0d55f, 1009 tests green (orchestrator statement; worktree clean).
- 1.1 red-run: `bats tests/test_install_on_request.bats` on unmodified tree → 3 of 13 ok; failures 1,2,3 (fresh runs install the catalog), 4 (`--all` unknown option), 5 (rerun's blanket `add --all` resurrects the deleted skill), 9, 10, 11, 12, 13. Required red recorded.
- GATE c4d0d55f+staged tier=light lint=t typecheck=n.a build=- unit=t e2e=n.a
- 2.1 red-run: new menu/wizard/parity assertions failed on the Phase 1 tree (no addon 8, no content field, no -All, no content step) — recorded as the required red.
- GATE 9df3ab9a+staged tier=light lint=t typecheck=n.a build=- unit=t e2e=n.a
- Review (orchestrator): fresh, re-run, deleted-item, uninstalled, --all, stale-manifest and plan-file runs checked by hand in throwaway homes; wording fixes only (README slash-command note, `--all` spelling, "config only" labels).
- GATE ce596306+staged tier=full lint=t typecheck=n.a build=- unit=t e2e=n.a (shard-suite planned=1039 ok=1039 not_ok=0; bash -n, node --check, build-registry --check, git diff --check ok)

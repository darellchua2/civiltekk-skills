# PLAN: Retire the two opencode skills and the migration subagent

**Branch**: feat/822
**Issue**: https://github.com/darellchua2/civiltekk-skills/issues/822
**Base**: dev

## Acceptance Criteria
- [x] Both skill directories and `agents/opencode-v2-migration-subagent.md` are gone, following the `retire` route of `civiltekk-skills-assistant`
- [x] No reference to the three names remains outside history (`PLANS/`, `LEARNINGS/`, `CHANGELOG.md`) and the migration note
- [x] Requests that used to route to these skills point to the built-in `opencode` skill
- [x] `MIGRATION.md` says what replaces each one and how to remove an installed copy (`setup.sh --uninstall <name>`)
- [x] `node installer/build-registry.mjs --check` and the full bats suite pass

## Dependency & Consumer Map

| Node (file/module) | Depends on (must precede) | Consumers (who depends on this) | Change risk |
|---------------------|---------------------------|---------------------------------|-------------|
| the three catalog entries | — | everything below | medium |
| `deploy/opencode.json`, `deploy/skill-profiles.json` | removal | deployed allow rules, lean profile; the typo guard fails on a name with no directory | medium |
| `installer/agent-tiers.json`, `installer/registry.json` | removal | installer, resolver | medium |
| prose pointers (see 1.2) | — | agents and users | low |

## Implementation Phases

### Phase 1: Retire
- [x] **1.1** Follow `skills/civiltekk-skills-assistant/references/retire.md`, case "Retire" with a named replacement: the built-in `opencode` skill. Delete the three entries, their allow rules, lean keys and tier entry, then regenerate the registry
    — **Why:** the built-in skill reads current official docs; ours can go stale
    — **Done when:** `build-registry.mjs --check` is clean and an existing install that still lists a retired name re-runs setup without an error (pin this with a test: such a manifest entry is pruned and its allow rule dropped)
    — **Consumers affected:** installs that have them
    — **Done:** `git rm` of `skills/opencode-repo-setup-skill/` (8 files), `skills/opencode-v2-migration-skill/`, `agents/opencode-v2-migration-subagent.md`; removed both `action: skill` allow rules from `deploy/opencode.json`, both lean keys from `deploy/skill-profiles.json` (53→51), the tier entry from `installer/agent-tiers.json`; `node installer/build-registry.mjs` regenerated (agents=33, skills=77, no drift). Pins: `tests/test_install_on_request.bats` two new tests — manifest entry pruned + reported (`registry-removed (present locally): …` / `pruned: …`) + content-backup snapshot kept; allow rules absent from every config (re)write. No user copy is silently deleted: the run names what it removed and snapshot-then-prunes. `tests/skill_profiles.bats` lean-count literals 53→51. Files: the above; fixes: none
- [x] **1.2** Re-point references: `README.md` (rows, counts, notices), `AGENTS.md`, `MIGRATION.md`, `agents/pr-workflow-subagent.md`, the `mcp` route, `ticketing-skill` (`SKILL.md`, `references/github.md`), `civiltekk-coding-harness-setup-skill` (`SKILL.md`, `references/harnesses/opencode-v1.md`), `tests/test_mcp_count_consistency.bats`. Where text sent people to the guided repo setup, say what to do instead: the `mcp` route for enabling a server in a project, the built-in `opencode` skill for config questions. Text about copying issue templates must not promise a tool that is gone
    — **Why:** a pointer to a missing skill sends an agent to a dead end
    — **Done when:** the retire route's grep finds the names only in history and the migration note
    — **Consumers affected:** ticketing, PR and harness-setup users
    — **Done:** ticketing SKILL.md guard now states the actual step (FULL atlassian entry into the project `opencode.json` — nothing ships to copy since #709 — or the assistant's `mcp` route) and keeps the inert-stub warning + https://opencode.ai/docs/; github.md templates copy is now the agent's own job; `mcp` route points at its own Step 3 + docs; harness-setup Governance rows + opencode-v1.md load rule cite the official Migrate from V1 guide (https://opencode.ai/docs/migrate-v1/, verified live) and the built-in skill; pr-workflow-subagent guard defers to ticketing-skill §MCP Availability Guard with the stub warning kept; AGENTS.md reasoning tier list drops the subagent; README rows/counts updated (77 skills, 33 agents, lean 51, OpenCode Meta (3)) and the count-history notice extended with the three removed `add` names; test_mcp_count_consistency comment extended with the retirement pointer. Proof grep residuals: MIGRATION.md note, README count-history notice (retire.md keeps it), historical UPDATE comment, and the new tests. Files: the listed ones; fixes: none
- [x] **1.3** `MIGRATION.md` entry: what is gone, what replaces it, and `setup.sh --uninstall <name>` with its preview form first
    — **Why:** upgraders
    — **Done when:** all three names and their replacement are listed
    — **Consumers affected:** upgraders
    — **Done:** appended "#822 — BREAKING" entry: removal table (all three names → built-in `opencode` skill / official Migrate-from-V1 page / docs for other harnesses), `--dry-run --uninstall <names>` preview then real run (plan-first + backup + rollback, verified in setup.sh), `npx … remove <name>` alternative, and what a re-run actually does (snapshot → prune + report; preserved config keeps the stale inert allow rules until the next accepted overwrite). Also fixed the TL;DR's per-project atlassian advice, which recommended the inert bare stub. Files: MIGRATION.md; fixes: none

## Technical Notes
- The built-in skill ships with OpenCode itself, so other harnesses don't have it. Where a pointer is read on other harnesses, link https://opencode.ai/docs/ as well.
- Breaking: the commit carries `!` and a `BREAKING CHANGE:` paragraph naming the removed `add` names.
- One phase, so its gate is the ticket exit gate (`tier=full`).

## Trace

- TDD: new tests `rerun_prunes_retired_names_reports_them_and_keeps_a_snapshot` + `freshly_deployed_config_carries_no_retired_allow_rules` (tests/test_install_on_request.bats) fail on unmodified code — test 7: `registry-removed (present locally): …` line absent (names still registered); test 8: deployed config still carries the retired allow rules (`[ "$status" -eq 1 ]` failed).
- LOG: full-gate scope — ticket exit gate (single-phase PLAN); static: `bash -n deploy/setup.sh`, `git diff --check` clean, `node installer/build-registry.mjs --check` (agents=33, skills=77, no drift), `node --check` n.a. (no changed .mjs); suite via shard-suite: planned=1069 ok=1069 not_ok=0 (baseline 1067 + 2 new).
- NOTE (1.1 done-when nuance): setup does not edit a preserved `opencode.json` on re-run (init.mjs #379 repairs no allow rules), so the stale allow rule leaves only on the next accepted config overwrite or fresh copy — the test pins the drop on the config (re)write path, and MIGRATION.md states the preserved-config behavior instead of the PLAN's original "pruned and its allow rule dropped" as one re-run effect. The retired-name prune itself is pinned exactly as planned (files + manifest rows removed, reported, snapshot kept).
- GATE 7b3bb43b+staged tier=full lint=t typecheck=n.a build=- unit=t e2e=n.a

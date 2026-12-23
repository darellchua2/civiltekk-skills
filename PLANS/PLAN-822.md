# PLAN: Retire the two opencode skills and the migration subagent

**Branch**: feat/822
**Issue**: https://github.com/darellchua2/civiltekk-skills/issues/822
**Base**: dev

## Acceptance Criteria
- [ ] Both skill directories and `agents/opencode-v2-migration-subagent.md` are gone, following the `retire` route of `civiltekk-skills-assistant`
- [ ] No reference to the three names remains outside history (`PLANS/`, `LEARNINGS/`, `CHANGELOG.md`) and the migration note
- [ ] Requests that used to route to these skills point to the built-in `opencode` skill
- [ ] `MIGRATION.md` says what replaces each one and how to remove an installed copy (`setup.sh --uninstall <name>`)
- [ ] `node installer/build-registry.mjs --check` and the full bats suite pass

## Dependency & Consumer Map

| Node (file/module) | Depends on (must precede) | Consumers (who depends on this) | Change risk |
|---------------------|---------------------------|---------------------------------|-------------|
| the three catalog entries | — | everything below | medium |
| `deploy/opencode.json`, `deploy/skill-profiles.json` | removal | deployed allow rules, lean profile; the typo guard fails on a name with no directory | medium |
| `installer/agent-tiers.json`, `installer/registry.json` | removal | installer, resolver | medium |
| prose pointers (see 1.2) | — | agents and users | low |

## Implementation Phases

### Phase 1: Retire
- [ ] **1.1** Follow `skills/civiltekk-skills-assistant/references/retire.md`, case "Retire" with a named replacement: the built-in `opencode` skill. Delete the three entries, their allow rules, lean keys and tier entry, then regenerate the registry
    — **Why:** the built-in skill reads current official docs; ours can go stale
    — **Done when:** `build-registry.mjs --check` is clean and an existing install that still lists a retired name re-runs setup without an error (pin this with a test: such a manifest entry is pruned and its allow rule dropped)
    — **Consumers affected:** installs that have them
- [ ] **1.2** Re-point references: `README.md` (rows, counts, notices), `AGENTS.md`, `MIGRATION.md`, `agents/pr-workflow-subagent.md`, the `mcp` route, `ticketing-skill` (`SKILL.md`, `references/github.md`), `civiltekk-coding-harness-setup-skill` (`SKILL.md`, `references/harnesses/opencode-v1.md`), `tests/test_mcp_count_consistency.bats`. Where text sent people to the guided repo setup, say what to do instead: the `mcp` route for enabling a server in a project, the built-in `opencode` skill for config questions. Text about copying issue templates must not promise a tool that is gone
    — **Why:** a pointer to a missing skill sends an agent to a dead end
    — **Done when:** the retire route's grep finds the names only in history and the migration note
    — **Consumers affected:** ticketing, PR and harness-setup users
- [ ] **1.3** `MIGRATION.md` entry: what is gone, what replaces it, and `setup.sh --uninstall <name>` with its preview form first
    — **Why:** upgraders
    — **Done when:** all three names and their replacement are listed
    — **Consumers affected:** upgraders

## Technical Notes
- The built-in skill ships with OpenCode itself, so other harnesses don't have it. Where a pointer is read on other harnesses, link https://opencode.ai/docs/ as well.
- Breaking: the commit carries `!` and a `BREAKING CHANGE:` paragraph naming the removed `add` names.
- One phase, so its gate is the ticket exit gate (`tier=full`).

## Trace

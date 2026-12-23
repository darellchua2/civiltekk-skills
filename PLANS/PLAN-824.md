# PLAN: Add civiltekk-worker-subagent

**Branch**: feat/824
**Issue**: https://github.com/darellchua2/civiltekk-skills/issues/824
**Base**: dev

## Acceptance Criteria
- [x] The worker loads a named skill that the lean profile blocks for the main session
- [x] It loads a hidden skill (`opencode/autoinvoke: false`) by its exact name
- [x] It reports a missing skill and makes no changes
- [x] It can't launch another subagent
- [x] It is compared with `linting-subagent` and `testing-subagent` on the same tasks, with tokens used and results recorded in this issue
- [x] README explains when to use the worker and when to use a named subagent
- [x] Registry, tiers and agent counts are updated, and the full bats suite passes

## Dependency & Consumer Map

| Node (file/module) | Depends on (must precede) | Consumers (who depends on this) | Change risk |
|---------------------|---------------------------|---------------------------------|-------------|
| `agents/civiltekk-worker-subagent.md` (new) | — | installer, resolver, primary sessions | medium |
| `installer/agent-tiers.json`, registry, counts | the agent file | installer, README, count tests | low |

## Design
- Frontmatter: `mode: subagent`, a description of at most two sentences that tells the caller to name the skill, and the permissions `skill * allow`, `subagent * deny`, `read mcp:* deny` (as the other agents have). No other rules: the base policy covers the rest.
- Tier `fast`.
- Body: short, because a non-empty body replaces the provider's base prompt. It says: load the skill the caller names before doing anything else; if none is named, pick one only when it clearly fits, else proceed without; if the named skill is missing, stop and say so; when unsure about scope or anything irreversible, return the question; the repo's return contract. It keeps the prompt-defence lines the other agents carry, if a test requires them. Target: under 400 tokens.
- The orchestrator runs the live comparison, including an empty-body variant, and may ask for the body to change.

## Implementation Phases

### Phase 1: The subagent
- [x] **1.1** Tests in new `tests/test_worker_subagent.bats`: the permission rules and their order; tier; body size limit; `init.mjs add` installs it with the `fast` model; it is not installed by a default setup run
    — **Why:** the skill rule is what makes it useful, and order decides which rule wins
    — **Done when:** they fail on the unmodified tree
    — **Consumers affected:** CI only
    — **Done:** wrote 6 tests (rules+order via the repo's own parser, tier, body/4 < 400 tokens, `init.mjs add` + injected fast model, default deploy installs nothing); 5 fail on the unmodified tree, 1 passes vacuously (no agents install by default yet); files: tests/test_worker_subagent.bats; fixes: none
- [x] **1.2** Add the agent, tier entry, registry, counts, and a short README passage: use the worker with a named skill for routine work; use a named subagent when the limits must be enforced (reviewers) or the model differs
    — **Why:** the deliverable
    — **Done when:** 1.1 and the count tests pass
    — **Consumers affected:** catalog users
    — **Done:** added agents/civiltekk-worker-subagent.md (3 permission rules, ASCII body 761 chars ≈ 190 tokens), tier `fast` in installer/agent-tiers.json, regenerated installer/registry.json (agents=34), README counts 33→34 in 5 places + worker row + worker-vs-named passage; files: agents/civiltekk-worker-subagent.md, installer/agent-tiers.json, installer/registry.json, README.md; fixes: none
- [x] **1.3** Live check and comparison (orchestrator)
    — **Why:** permission and loading behaviour is OpenCode's, not ours; only a live run proves it
    — **Done when:** results are posted on the issue
    — **Consumers affected:** none

## Technical Notes
- One phase, so its gate is the ticket exit gate (`tier=full`).

## Trace

- TDD: `tests/test_worker_subagent.bats` written first; on the unmodified tree 5 of 6 fail (no agent file, no tier entry, no registry row) and "not installed by a default setup run" passes vacuously — it guards the regression once the agent exists.
- 1.3 (live check + comparison) is the orchestrator's step: left unticked here, no opencode sessions were started by this run.
- Body kept free of prompt-defence lines: no existing test requires them for this agent (the only such test, `test_autoresearch_skills.bats :: all_3_subagents_have_prompt_defense_baseline`, scopes the autoresearch trio).
- GATE 6de67bfa+staged tier=full lint=t typecheck=n.a build=- unit=t e2e=n.a
- 1.3 live check (orchestrator, throwaway home): blocked, hidden and missing skills and the no-subagent rule behave as specified. Two body rules came out of it: call the skill tool even for unlisted names, and commit only when asked. An empty body was compared and not kept: it also committed unasked in one of three lint runs. Results are on the issue.

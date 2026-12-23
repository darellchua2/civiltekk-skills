# PLAN: Store the provider key where OpenCode reads it

**Branch**: feat/830
**Issue**: https://github.com/darellchua2/civiltekk-skills/issues/830
**Base**: dev

## Acceptance Criteria
- [ ] After setup, OpenCode lists and uses the key whether or not it has run before
- [ ] A machine that already has the key only in `auth.json` is repaired by the next setup run
- [ ] A changed key replaces the one setup stored earlier
- [ ] An account the user added or selected in OpenCode is never replaced or deselected; setup prints the command to switch instead
- [ ] Running setup again with the same key adds no duplicates and doesn't restart the service
- [ ] The key never appears in output, logs or process arguments
- [ ] Setup says the key was saved only if OpenCode's own store confirms it

## Dependency & Consumer Map

| Node (file/module) | Depends on (must precede) | Consumers (who depends on this) | Change risk |
|---------------------|---------------------------|---------------------------------|-------------|
| `deploy/seed-provider-auth.mjs` new `store` command | OpenCode's `auth export/import/switch/logout` | `setup.sh` | high (handles secrets) |
| `deploy/setup.sh` `setup_provider_credentials`, `register_provider_auth` | the new command | config deploys, `--models-only`, `zai` vision fallback registration | high |

## Verified OpenCode v2.6.5 behaviour (live, fake keys)
- `auth.json` is read only while the database is being created.
- `auth export --standalone` prints `[{id, integrationID, label, active, value: {type: "key", key}}]`; `[]`-like or no output when empty: handle both.
- `auth import --standalone` reads that array on stdin. `id` is required. A stored `id` is skipped even if the key differs. The first credential of an integration becomes active; later ones stay inactive whatever `active` says. An object in the old `auth.json` shape is rejected.
- `auth switch <integration> <id> --standalone` and `auth logout <integration> <id> --standalone` run without a terminal.
- A running service sees imported credentials at once. No restart is needed for the key itself.
- Without a running service, the same commands without `--standalone` hang until killed. That is why the current verification fails.

## Design
`seed-provider-auth.mjs store --auth-ids <csv>`, key in the `AUTH_KEY` environment variable as today. It runs `opencode` through `execFile` without a shell, always `--standalone`, stdin closed or carrying the import, 20 s limit per call, and with `AUTH_KEY` removed from the child's environment. Per auth id:

| Stored in OpenCode | Action | Result |
|---|---|---|
| nothing | import with a random `cred_` id and label `civiltekk-setup` | `added` |
| this key, active | none | `unchanged` |
| this key, not active | leave the user's choice, print the switch command | `inactive` |
| another key, and the active credential is one setup stored | import, switch, then log out the old one | `replaced` |
| another key, and the active credential is not setup's | import nothing, say how to add or switch | `kept` |

- "One setup stored" means the label is `civiltekk-setup`, or its key equals what `auth.json` held for that id before this run (how earlier versions stored it). OAuth credentials are never setup's.
- Log out the old one only after an export confirms the new one is active. If a step fails, leave what is there and report `failed`.
- After the changes, export once more; a result counts only if that confirms it.
- Output is one JSON line of ids and results. No key, no part of one, and no child output that might contain one.
- `auth.json` is still written, and stays the only path when `opencode` is missing or has no `auth import` (older versions): result `file-only`, and the message says the key applies when OpenCode first starts.

`setup.sh`:
- The "already seeded" and "unchanged" shortcuts ask OpenCode's store, not `auth.json`. With no key in the environment but one in `auth.json` that the store lacks, repair from `auth.json` without prompting.
- Success, warning and next-step messages follow the results. The separate `opencode auth list` verification goes away.
- The service restart for MCP variables happens only for `added` or `replaced` with a key from this run. The restart rules (#767) don't change.
- Dry runs call none of this.

## Implementation Phases

### Phase 1: Store the key in OpenCode
- [ ] **1.1** Tests with a stub `opencode` that keeps a JSON store and follows the verified behaviour above, including the hang without `--standalone` (make the stub exit with an error instead of hanging). Cover every table row, a failed import, a failed switch, `file-only`, both auth ids of the `zai` preset, a repair run without a key in the environment, a second run changing nothing, and a key with quotes, spaces and `$`. The stub records its arguments and environment variable names; assert that the key is in neither, nor in setup's output or log file
    — **Why:** this code can lock a user out of a provider or leak a key
    — **Done when:** the store, repair and message cases fail on the unmodified tree
    — **Consumers affected:** CI only
- [ ] **1.2** Implement `store` and use it in `setup.sh`
    — **Why:** the deliverable
    — **Done when:** 1.1 and all `tests/test_provider_credentials*.bats` and `tests/test_agent_detection_seed.bats` pass
    — **Consumers affected:** every config deploy
- [ ] **1.3** README and help text where they mention `auth.json` or the key step
    — **Why:** they describe the broken path
    — **Done when:** the text matches the behaviour
    — **Consumers affected:** users
- [ ] **1.4** Live check with the real `opencode` (orchestrator)
    — **Why:** the stub is our reading of OpenCode, not OpenCode
    — **Done when:** the reproduction in the issue passes
    — **Consumers affected:** none

## Technical Notes
- One phase, so its gate is the ticket exit gate (`tier=full`).

## Trace

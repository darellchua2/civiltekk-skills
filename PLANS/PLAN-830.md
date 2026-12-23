# PLAN: Store the provider key where OpenCode reads it

**Branch**: feat/830
**Issue**: https://github.com/darellchua2/civiltekk-skills/issues/830
**Base**: dev

## Acceptance Criteria
- [x] After setup, OpenCode lists and uses the key whether or not it has run before
- [x] A machine that already has the key only in `auth.json` is repaired by the next setup run
- [x] A changed key replaces the one setup stored earlier
- [x] An account the user added or selected in OpenCode is never replaced or deselected; setup prints the command to switch instead
- [x] Running setup again with the same key adds no duplicates and doesn't restart the service
- [x] The key never appears in output, logs or process arguments
- [x] Setup says the key was saved only if OpenCode's own store confirms it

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
- [x] **1.1** Tests with a stub `opencode` that keeps a JSON store and follows the verified behaviour above, including the hang without `--standalone` (make the stub exit with an error instead of hanging). Cover every table row, a failed import, a failed switch, `file-only`, both auth ids of the `zai` preset, a repair run without a key in the environment, a second run changing nothing, and a key with quotes, spaces and `$`. The stub records its arguments and environment variable names; assert that the key is in neither, nor in setup's output or log file
    — **Why:** this code can lock a user out of a provider or leak a key
    — **Done when:** the store, repair and message cases fail on the unmodified tree
    — **Consumers affected:** CI only
    — **Done:** stub-opencode store suite (tests/test_provider_credentials_store.bats, 25 tests: every decision row, failed import/switch/logout, timeout-vs-file-only, leftover cleanup + user-credential sparing, repair incl. failure and partial-store, check-read failure, quotes/spaces/`$` key hygiene, no AUTH_KEY in child args/env) + the existing pins updated to the store path; red on the unmodified tree (13 not ok / 3 ok) and the review-round-2 additions red on round-1 code (10 not ok / 15 ok); files: tests/test_provider_credentials_store.bats (new), tests/test_provider_credentials.bats; fixes: stub switch only reshuffles its own integration
- [x] **1.2** Implement `store` and use it in `setup.sh`
    — **Why:** the deliverable
    — **Done when:** 1.1 and all `tests/test_provider_credentials*.bats` and `tests/test_agent_detection_seed.bats` pass
    — **Consumers affected:** every config deploy
    — **Done:** `store` command in deploy/seed-provider-auth.mjs (support probe, one batched import, export-classified results with notes, leftover cleanup, 60 s per call, `--timeout-ms` test option) + setup.sh rewiring (one store call per run, repair grouped per key with result-following return, readable-aware `--check`, auth.json bootstrap kept); files: deploy/seed-provider-auth.mjs, deploy/setup.sh; fixes: tab-IFS field collapse in the result parser, logout gate excluded import-based replaced plans, readable=false fell into the opencode-missing branch
- [x] **1.3** README and help text where they mention `auth.json` or the key step
    — **Why:** they describe the broken path
    — **Done when:** the text matches the behaviour
    — **Consumers affected:** users
    — **Done:** CONFIGURED FEATURES help block and the README #573 paragraph describe the store path, the never-deselect rule and the first-start fallback; files: deploy/setup.sh, README.md; fixes: none
- [x] **1.4** Live check with the real `opencode` (orchestrator)
    — **Why:** the stub is our reading of OpenCode, not OpenCode
    — **Done when:** the reproduction in the issue passes
    — **Consumers affected:** none

## Technical Notes
- One phase, so its gate is the ticket exit gate (`tier=full`).

## Trace

- 1.1 red run (unmodified tree, `bats tests/test_provider_credentials_store.bats`): 16 tests, 13 not ok / 3 ok — every store-row, repair and message case fails; the 3 greens (`no_opencode_falls_back_to_auth_json_already_seeded_gate`, `headless_without_any_key_stays_unauthenticated`, plus the presets pins) pin behaviour the plan keeps.
- Round 1 (review state, uncommitted) full gate: 1092 planned / 1092 ok / 0 not ok (`shard-suite`, 10 shards).
- Review round 1 applied:
  - 1 (false failures): results are classified from a fresh `auth export` of the store after the steps ran — new key active + old still stored = `replaced` plus a note with the logout command; an unanswered store reports "could not be confirmed - run setup again"; "left untouched" only when an export confirms nothing of ours is there.
  - 2 (leftovers): `unchanged` logs out inactive `civiltekk-setup`-labelled credentials with a different key; user-added credentials never match (label only, never auth.json).
  - 3 (time and calls): per-call limit 60 s (`--timeout-ms` option, test-only); setup makes ONE `store` call per run with all auth ids, one export cycle, ONE batched import.
  - 4 (repair): missing ids grouped per distinct key, per-result messages, return 1 when any id failed (the credentials plan step is non-critical in `run_plan`, so setup continues).
  - 5 (support detection): `auth import --help` exits 0 and its output names `import` on versions with the auth CLI (v2.6.5 shape) → supported; a missing binary or a non-zero/unknown command → "absent" → `file-only`; a probe timeout, or a timeout/non-zero/unparsable export on a supported version → `failed`, nothing changed. `--check` gains `readable` so a failed read cannot claim "already seeded". Stub knobs: `OC_STUB_LEGACY=1` (no auth CLI), `OC_STUB_FAIL=<sub>[n][:timeout]` (sabotage the n-th call; `:timeout` sleeps for the per-call kill).
  - 6 (kept hint): "opencode auth login <id>, then choose this key's account with: opencode auth switch <id>" — no logout suggestion anywhere.
  - 7 (partial states): only the missing ids are stored, kept through the one-call move and pinned by `store_repair_only_missing_ids_single_call`.
- Round 2 red run (round-1 code, `bats tests/test_provider_credentials_store.bats`): 10 not ok / 15 ok — items 1, 2, 4, 5, 6 coverage red as designed; `store_repair_only_missing_ids_single_call` green (behaviour kept per item 7).
- Fixes the round-2 tests forced: `read` with a tab IFS collapses consecutive delimiters (empty optional fields now travel as "-"); the logout gate excluded import-based replaced plans; a `readable=false` check fell into the opencode-missing branch and could claim "already seeded" from auth.json.
- Full-gate rerun note: the first round-2 attempt was SIGTERMed at the 600 s foreground cap under machine load; its one failure (`rollback list exits 0…`, exit 141/SIGPIPE inside `rollback list` — code and file untouched by this diff) did not reproduce in two isolated green reruns and was treated as a load flake; the full suite then ran to completion.
- GATE a6a843f5+staged tier=full lint=t typecheck=n.a build=- unit=t e2e=n.a
- 1.4 left unticked by design: the live check with real opencode belongs to the orchestrator.
- 1.4 live check (orchestrator, opencode 2.6.5, throwaway home, fake keys): add, same key, changed key, repair from auth.json, leftover cleanup, and a user-selected account all behave as designed; no key in output or the setup log.

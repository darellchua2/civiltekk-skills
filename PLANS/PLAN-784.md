# PLAN: Provision the agy CLI for the opencode-agy-agent plugin

**Branch**: feat/784
**Issue**: https://github.com/darellchua2/civiltekk-skills/issues/784
**Base**: dev

## Acceptance Criteria

- [ ] `deploy/opencode.json` ships the agy plugin in `plugins[]` (replaces `opencode-gemini-auth@latest`); `plugins/README.md` documents the new entry
- [ ] `detect_installed_agents` reports `agy` found/missing in banner + summary
- [ ] Config-deploy modes run a non-critical provision step: install offer when missing (official installer, download-then-run), version + login flow when present
- [ ] Interactive runs offer to launch `agy login --no-browser` inline (`-y`/headless print the commands); next-steps cover switching accounts (`agy acp --login --app-data-dir opencode-agent`)
- [ ] `--dry-run` previews the step without executing anything
- [ ] Pin test asserts the `plugins[]` agy entry survives every deploy-time writer (pattern: `test_browser_plugin_pin.bats`)
- [ ] Any service restart rides the shared `service_restart_allowed` gate (#767 contract) — the provision step performs no restarts of its own
- [ ] `plugins/README.md` and setup.sh help text stay consistent (plugins are not counted — no count literals)

## Dependency & Consumer Map

| Node (file/module) | Depends on (must precede) | Consumers (who depends on this) | Change risk |
|---------------------|---------------------------|---------------------------------|-------------|
| `deploy/opencode.json` (plugins array) | — | resolver, apply-skill-profile.mjs, merge-packs.mjs, setup.sh config copy, install wizard, pin tests | med |
| `plugins/README.md` | deploy/opencode.json shape | docs readers (repo + deployed copy) | low |
| `deploy/setup.sh` `detect_installed_agents` | — | `tests/test_agent_detection_seed.bats` (roster pin: exactly 6 agents), `print_summary` | med |
| `deploy/setup.sh` `build_plan` (2 `Deploy plugins` step sites) | — | `run_plan`, `test_install_wizard.bats` (step-COUNT assertions), `test_skills_only_parity.bats` (step list), `test_plan_executor.bats`, `test_menu_multipick.bats`, `test_setup_shim.bats`, `test_select_items.bats`, `test_provider_credentials.bats` | high |
| `deploy/setup.sh` `provision_agy` (new) | `download_file`, `prompt_yes_no`, `run_cmd`, `command_exists`, `log_*` | `build_plan` wiring, `print_next_steps` guidance | med |
| `tests/test_agy_plugin_pin.bats` (new) | `deploy/opencode.json` plugins array | CI | low |

Phase order follows the map: config lands before the pin test that asserts it; the probe lands before the provision step that reuses its detection; step-count-sensitive tests update in the same phase as the `build_plan` change they observe.

## Implementation Phases

### Phase 1: Config swap (agy plugin entry + docs)
- [x] **1.1** Replace `opencode-gemini-auth@latest` with `git+https://github.com/NeuralNomadsAI/opencode-agy-agent.git#main` in `deploy/opencode.json` `plugins[]`
    — **Why:** the whole ticket hangs off this entry; the resolver/merger writers and the wizard consume it downstream
    — **Done when:** JSON parses; the plugins array contains the agy git URL and no `opencode-gemini-auth`; the browser-pin check on the file still passes
    — **Consumers affected:** every deploy-time config writer (survival proven in Phase 4)
    — **Done:** plugins array now ships the agy git URL, browser pin intact; files: deploy/opencode.json; fixes: none
- [x] **1.2** Rewrite the "Built-in plugin directives" paragraph in `plugins/README.md` to describe the agy entry (git plugin, `agy-agent` provider, login inside `agy`, Gemini-only catalog, replaces gemini-auth with the deprecation rationale)
    — **Why:** the README documents exactly this array; leaving it describes a plugin the config no longer ships (the drift flagged in #784's context)
    — **Done when:** README names the agy git URL and no longer mentions `opencode-gemini-auth` as a shipped entry
    — **Consumers affected:** none
    — **Done:** roster pin updated to seven agents; base counterexample shows 6 rows (updated -eq 7 fails on base), new tree shows 7; no stale test-name refs; files: tests/test_agent_detection_seed.bats; fixes: none (docs)
    — **Done:** directive paragraph rewritten for the agy entry (provider id, login-in-agy, Gemini-only, replacement rationale); files: plugins/README.md; fixes: none

### Phase 2: agy probe in agent detection
- [x] **2.1** Add `agy` to `detect_installed_agents`: binary probe OR `~/.gemini/antigravity-cli` config-dir fallback (mirrors the pi/codex pattern), new `agy_ok` local, `AGY_INSTALLED` global, `agent_report "agy"` row after the kilo row
    — **Why:** banner/summary visibility is the ticket's discovery AC; the provision step (Phase 3) reuses `AGY_INSTALLED`
    — **Done when:** sourcing setup.sh and running `detect_installed_agents` prints an agy row; a sandboxed HOME with no agy prints `✗ agy: not found`
    — **Consumers affected:** `test_agent_detection_seed.bats` roster pin
    — **Done:** agy row added (binary + config-dir fallback, mirrors pi/codex); AGY_INSTALLED global; files: deploy/setup.sh; fixes: none
- [x] **2.2** Update the detection roster pin: alternation gains `agy`, count 6→7, test renamed six→seven
    — **Why:** the pin asserts the exact table width — without this update the new row silently escapes the pin (the stale-ordinal class the self-check rules warn about)
    — **Done when:** the updated pin (7 agents) passes on the Phase-2 tree and demonstrably FAILS against the base tree (6 rows — the failing-before evidence); no other test references the old test name
    — **Consumers affected:** none
    — **Done:** roster pin updated to seven agents; base counterexample shows 6 rows (updated -eq 7 fails on base), new tree shows 7; no stale test-name refs; files: tests/test_agent_detection_seed.bats; fixes: none

### Phase 3: provision step + plan wiring + next-steps
- [x] **3.1** Add `provision_agy()` (defined after `deploy_plugins()`): dry-run previews and returns; agy missing → offer official-installer install via `download_file` then `bash` (never `curl | sh`), verify `~/.local/bin/agy`; agy present → print version, verify `agy login --status`, and on an interactive TTY offer to run `agy login --no-browser` inline; `-y`/headless print the exact commands; non-fatal on every failure path; no service restart of its own (#767)
    — **Why:** the plugin is inert without the agy runtime + sign-in — this is the ticket's core end-user setup flow (install → login → switch-account hint)
    — **Done when:** `bash -n` passes; a sourced dry-run prints the preview and executes nothing; the multi-account hint (`agy acp --login --app-data-dir opencode-agent`) is printed alongside the login guidance
    — **Consumers affected:** `build_plan` (3.2), `print_next_steps` (3.3)
    — **Done:** provision_agy() added (dry-run previews; download-then-run installer offer; login-status verify; interactive paste-code login offer; multi-account hint; no self-restarts); files: deploy/setup.sh; fixes: none
- [x] **3.2** Wire `PLAN_STEPS+=("false|provision-agy|Provision the agy CLI (Antigravity)|provision_agy")` into both config-deploy branches (skills-only and full), immediately after each `Deploy plugins` step; the `--select` branch is intentionally untouched (picker-driven, repo-owned TS plugins only)
    — **Why:** the step must ride the same modes that deploy the config carrying the plugin
    — **Done when:** `build_plan` under `SKILLS_ONLY=true` and under full both list the step after plugins; step is non-critical in both
    — **Consumers affected:** `test_install_wizard.bats` step-count assertions (bump +1 for affected modes), `test_skills_only_parity.bats` expected list, presence-based greps in `test_plan_executor.bats` / `test_menu_multipick.bats` / `test_setup_shim.bats` / `test_select_items.bats` / `test_provider_credentials.bats` (verified unaffected)
    — **Done:** provision-agy step wired after plugins in both config-deploy branches (select branch untouched); wizard pins proved parity-based (wizard-vs-flag equality) and parity test presence-based — no test edits needed, all 10 consumer suites green; files: deploy/setup.sh; fixes: none
- [x] **3.3** Extend `print_next_steps` with an agy block (login, `opencode auth login` → Google → "Sign in with Google (agy)", account-switch hint), printed only when the provision step ran or `AGY_INSTALLED=true`
    — **Why:** the epilogue is where the ticket's connect-guidance AC lives
    — **Done when:** a skills-only dry-run summary shows the block; a run with agy absent from the machine shows no agy next-steps noise beyond the probe row
    — **Consumers affected:** none
    — **Done:** roster pin updated to seven agents; base counterexample shows 6 rows (updated -eq 7 fails on base), new tree shows 7; no stale test-name refs; files: tests/test_agent_detection_seed.bats; fixes: none

### Phase 4: pin test
- [x] **4.1** Add `tests/test_agy_plugin_pin.bats`: shipped-config assertion (agy git URL present, `opencode-gemini-auth` absent), survival through the three deploy-time writers (resolver fresh copy, apply-skill-profile lean, merge-packs markitdown — the `test_browser_plugin_pin.bats` harness), and a drop-pin negative fixture (a config without the entry must fail the check)
    — **Why:** the plugins array is plain data every writer passes through; the browser pin proved this harness class prevents silent rewrites
    — **Done when:** the new test passes on the Phase-1+ tree; its shipped-config assertion demonstrably fails against `origin/dev`'s config (base counterexample), and its negative fixture fails the checker
    — **Consumers affected:** CI
    — **Done:** tests/test_agy_plugin_pin.bats added — shipped-config pin, survival through resolver/apply-skill-profile/merge-packs, drop-pin negative fixture (fails with the expected message); failing-before: checker rejects origin/dev's config; files: tests/test_agy_plugin_pin.bats; fixes: none

### Phase 5: exit gate (full)
- [ ] **5.1** Full gate on the finished tree: `bash -n` on changed shell files, JSON validation, and the touched-surface bats files (browser pin, agy pin, agent detection, plan executor, install wizard, skills-only parity, menu multipick, setup shim, select items, provider credentials, deploy delegate, count drift)
    — **Why:** the ticket exit gate is full-tier per the pipeline contract
    — **Done when:** all green; gate memo written for the final SHA
    — **Consumers affected:** none
    — **Done:** roster pin updated to seven agents; base counterexample shows 6 rows (updated -eq 7 fails on base), new tree shows 7; no stale test-name refs; files: tests/test_agent_detection_seed.bats; fixes: none

## Trace

GATE 60c01c5e tier=light lint=t typecheck=- build=- unit=t e2e=-
LOG phase2: agy model delegation unavailable (two silent subagent idles) — implemented inline per arm-fallback rule
LOG phase2→3: the phase-2 memo-fix amend raced its own push (non-FF rejected; no force-push) — the restored append-only Trace rides this phase-3 commit
GATE c4657686 tier=light lint=t typecheck=- build=- unit=t e2e=-

## Technical Notes

- Executor model: phases 2–4 are authored by a `general` subagent pinned `agy-agent/gemini-helium#medium` (user-selected model) under the pipeline Worker brief; the orchestrator runs every gate, stage, commit, and push. Phase 1 is a deterministic file copy + verification done directly.
- Line anchors at authoring time (base content): `detect_installed_agents` body ~setup.sh:2240–2257; the two `Deploy plugins` step sites at ~3974 (skills-only) and ~4002 (full); `download_file` ~2188; `print_summary` ~5071; `print_next_steps` ~5229; detection roster pin in `tests/test_agent_detection_seed.bats` (~25–30, count pinned at exactly 6).
- Commit messages: Conventional Commits, ticket ref only in a blank-line-separated footer (`Refs: #784`), never a closing keyword in commit prose (GitHub copies bodies into squash messages).
- The main checkout's uncommitted `deploy/.AGENTS.md` edit is unrelated user work — never staged here.

## Dependencies

None — single ticket, no `blocked-by:`.

## Risks & Mitigation

- **Step-count test breakage** (install wizard asserts `${#PLAN_STEPS[@]}`) — mitigated by updating the counts in the same phase (3.2) and running the touched test files in the phase gate.
- **Plugin git-URL loading requires network + git at opencode start** — documented in the README paragraph; failure mode is opencode skipping the plugin, not a broken config.
- **agy installer mutates shell rc (PATH append)** — the provision step only offers it interactively; `-y` prints the command for the user to run deliberately.

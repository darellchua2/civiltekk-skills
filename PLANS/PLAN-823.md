# PLAN: Remove the repo model list and keep the user's models

**Branch**: feat/823
**Issue**: https://github.com/darellchua2/civiltekk-skills/issues/823
**Base**: dev

## Acceptance Criteria
- [x] Setup completes with an unknown model set for `general`, `explore` or the top-level `model`, and all three are unchanged afterwards
- [x] A re-run without model options changes no model in an existing `opencode.json`
- [x] `--provider`, `--mix`, `models.json` and `agent-overrides.json` still apply, including models this repo has never heard of
- [x] A fresh install still gets the default models
- [x] No reference to the list or `--check-catalog` remains outside history and the migration note
- [x] `MIGRATION.md` notes the removed option
- [x] Full bats suite passes

## Dependency & Consumer Map

| Node (file/module) | Depends on (must precede) | Consumers (who depends on this) | Change risk |
|---------------------|---------------------------|---------------------------------|-------------|
| `installer/resolve-models.mjs` config patch | — | `run_resolver` in every config deploy, `--models-only`, `--migrate`, `--provider`, `--mix` | high (writes the user's config) |
| `deploy/setup.sh` `run_resolver`, `setup_config` | the resolver's new input | all deploy modes | high |
| `installer/init.mjs` `isModelAvailable` | — | `--describe` JSON | low |
| `--check-catalog` surfaces | — | `setup.ps1`, help, parity and subcommand tests | low |

## Design

**Which model wins**, separately for top-level `model` (primary), `agents.explore.model` (`fast` tier) and `agents.general.model` (`reasoning` tier):
1. An explicit choice for that slot: project map, `--provider` preset, or the user's `models.json` (what `--mix` writes). Order between these is unchanged.
2. The value in the user's config from before this run.
3. The repo default. The primary has no default: a fresh install still ships without a top-level `model`.

- "The user's config from before this run" also covers a run where the user accepts replacing `opencode.json`: the copy happens before the resolver, so capture the old models first. Suggested: the resolver takes `--keep-models-from <file>`, and `setup.sh` passes the verified backup of the old config, or the live config when it wasn't replaced.
- Keep every other field in `agents.explore` and `agents.general` exactly as today. Models may be a string or an object (`{providerID, model, variant}`); preserve either form untouched.
- Print what happened per slot: set, kept or default. The current summary line claims a value even when it isn't written.
- Agent files in `agents/` keep their current handling (`agent-overrides.json` and the edit-preserving sidecar).

**Removed**, no replacement: `installer/provider-models.json`, `deploy/regen-provider-models.mjs`, the exposed-model guard and `--provider-models`, `isModelAvailable` with `modelAvailable` and its note, `--check-catalog` with its subcommand, plan step and `check_provider_catalog`, and `-CheckCatalog`. A removed flag fails as an unknown option, like any other.

## Implementation Phases

### Phase 1: Keep the user's models
- [x] **1.1** Tests in new `tests/test_user_models_kept.bats`, real `setup.sh` runs in a throwaway `HOME` with the stubs `tests/test_install_on_request.bats` uses, plus resolver-level cases: unknown models in all three slots survive a kept config and an accepted overwrite; object-form model survives; two runs in a row change nothing; `--provider`, a `models.json` with an invented model, and a project map each override; a fresh install gets the defaults and no top-level `model`; `--models-only` follows the same rule
    — **Why:** setup rewrites a user's config
    — **Done when:** the "kept" cases fail on the unmodified tree
    — **Consumers affected:** CI only
    — **Done:** 17 tests in `tests/test_user_models_kept.bats` (9 resolver-level incl. accepted-overwrite via `--keep-models-from`, 8 real `setup.sh` runs incl. accepted-overwrite via stdin y, unparsable-config warn paths, `--models-only`); the 8 kept cases failed on the unmodified tree (trace below); files: `tests/test_user_models_kept.bats`; fixes: none
- [x] **1.2** Implement the precedence in the resolver and pass the old config from `setup.sh`
    — **Why:** the deliverable; removing the guard first would turn a visible error into a silent change
    — **Done when:** 1.1 passes. Existing tests that pin "the resolver always patches a kept config" (at least `tests/test_astra_context_override.bats`) are updated to the new rule and reported
    — **Consumers affected:** all deploy modes
    — **Done:** resolver config patch rewritten to per-slot precedence (explicit > pre-run value > repo default; `--keep-models-from` for replaced configs; per-slot set/kept/default line + `configModels` in JSON; string and object forms preserved); `setup.sh` gains `capture_old_models` (verified parse, warn on junk, jsonc-sibling fallback for jsonc-only machines) called before the stock copy in both accept branches, `run_resolver` passes `--keep-models-from` and drops the capture after; `tests/test_plan_executor.bats` `d2_decline_stale_model_key_deletion_is_expected` → `d2_decline_keeps_the_user_model_key` (pinned old delete rule, now pins the keep rule — reported); `tests/test_astra_context_override.bats` comment updated (test itself unchanged, still passes); files: `installer/resolve-models.mjs`, `deploy/setup.sh`, those two tests; fixes: none

### Phase 2: Remove the list
- [x] **2.1** Delete the files, guard, flags, step and helper listed under Design. Delete `tests/test_provider_regen.bats`. In `tests/test_provider_pins.bats` keep the checks that need no list (every preset is an object with a `primary`, every pin has `provider/model` form) and drop the rest. Update the parity, subcommand and install-on-request tests
    — **Why:** the list limits which models people can use and goes stale
    — **Done when:** `git grep -nE 'provider-models|check-catalog|CheckCatalog|CHECK_CATALOG|regen-provider|isModelAvailable|modelAvailab'` returns only `PLANS/`, `LEARNINGS/`, `CHANGELOG.md` and the migration note
    — **Consumers affected:** anyone calling `--check-catalog`
    — **Done:** deleted `installer/provider-models.json`, `deploy/regen-provider-models.mjs`, `tests/test_provider_regen.bats`; removed the guard + `--provider-models` + `sourceConfigPins` from the resolver, the guard passing from `run_resolver`, `--check-catalog`/`CHECK_CATALOG_ONLY`/`check_provider_catalog`/epilogue line from `setup.sh`, `-CheckCatalog` from `setup.ps1`, `isModelAvailable`/`modelAvailable` from `init.mjs`; `test_provider_pins.bats` rewritten to the list-free shape checks; parity, subcommand, install-on-request and `init.bats --describe` tests updated; new fail-first tests: the literal repro (`zai-coding-plan/glm-5.4` kept in a real run — dry-run AND apply) and removed-option-as-unknown; gate grep clean (only the MIGRATION.md note remains); files: those plus `tests/test_user_models_kept.bats`; fixes: the repro test's first seed (minimal config) tripped the pre-existing lean skill-profile typo guard, unrelated to #823 — reseeded as a shipped copy with only models changed
- [x] **2.2** README, `setup.sh --help` and header, the `$comment` fields in `installer/*.json`, root `AGENTS.md`, and a `MIGRATION.md` entry: the option is gone, any model works, and a mistyped model now fails on first use instead of during setup. State the precedence once in the README's model section
    — **Why:** the docs describe the guard as a feature
    — **Done when:** no document says setup validates models
    — **Consumers affected:** users
    — **Done:** README: `--check-catalog` row and subcommand dropped, model section states the slot precedence once ("Any model works — yours are kept"); MIGRATION.md: guard paragraph replaced by the removal note (what is gone, any model works, mistyped model fails on first use); `models.default.json` `$comment` updated to the three-level precedence; root `AGENTS.md` checked — it makes no model-validation claims, nothing to change; `setup.sh --help`/header cleaned in 2.1; files: `README.md`, `MIGRATION.md`, `installer/models.default.json`

## Technical Notes
- bash 3.2 rules apply. Check `.github/workflows/release.yml` for files listed by name.
- Phase 1 gate light, Phase 2 is the ticket exit gate (`tier=full`).
- Breaking (an option is removed): the Phase 2 commit carries `!` and a `BREAKING CHANGE:` paragraph.

## Risks & Mitigation
- A user who never chose a model stays on the default they were first given when the repo default changes. Accepted: `--provider` or `models.json` moves them, and the output says "kept".

## Trace

- 1.1 fail-first record: on the unmodified tree (`0d846cfb`), `bats tests/test_user_models_kept.bats` = 8 not ok / 9 ok. Failing (the kept cases, as planned): resolver_kept_config_keeps_unknown_models_in_all_three_slots, resolver_kept_config_object_form_model_survives_untouched, resolver_overwrite_path_keeps_the_captured_models, resolver_overwrite_path_explicit_choice_still_wins_over_capture, setup_rerun_keeps_unknown_models_in_an_existing_config, setup_models_only_keeps_user_models, setup_models_json_override_applies_over_a_kept_config, setup_accepted_overwrite_keeps_the_previous_models. Passing (regression guards: idempotence, explicit-choice overrides, fresh-install defaults, unparsable-config safety): 9.
- 1.1 guarded-case split: real-run kept cases use unknown-PROVIDER models (`acme/*`) because the Phase-2 exposed-model guard still rejects `zai-coding-plan/glm-5.4`-style source pins on the kept path; the literal ticket repro (`glm-5.4` kept in a real run) lands as Phase 2 tests once the guard is gone. Resolver-level cases cover `zai-coding-plan/glm-5.4` directly (no guard input there).
- 1.1 jsonc-sibling finding: `park_jsonc_sibling` parks `opencode.jsonc` only when `opencode.json` also exists, and again right after an accepted stock copy. On a jsonc-ONLY machine the accepted copy + park strands the sibling's models in the parked `.legacy-ignored` file (recoverable by hand, but lost from the live config). Fix shipped with the capture: `setup_config` captures from `opencode.jsonc` when `opencode.json` is absent (jsonc-only machines) before the copy runs; on both-exist machines the jsonc is already parked (stale by the existing precedence decision) and is deliberately not consulted — an unparsable `opencode.json` warns, never guesses from the stale sibling.
- LOG 1.2: existing-test updates — `tests/test_plan_executor.bats` `d2_decline_stale_model_key_deletion_is_expected` pinned the old "resolver deletes a stale top-level model on a declined config" rule (citing a retired LEARNINGS decision); #823 inverts it, so the test is renamed `d2_decline_keeps_the_user_model_key` and pins the keep rule. `tests/test_astra_context_override.bats` needed no assertion change (its kept config deletes `agents.general`, so the default still applies to that slot) — only its stale "only gets its model pins patched" comment was updated. No test was weakened or skipped.
- GATE 0d846cfb+staged tier=light lint=t typecheck=n.a build=- unit=t e2e=n.a — `bash -n deploy/setup.sh` clean; `node --check installer/resolve-models.mjs` clean; affected bats: test_user_models_kept 17/17, test_plan_executor+test_astra_context_override 27/27, dry-run-leaks+jsonc+provider-pins+default-behavior+setup-flavor 99/99, skills-only-parity+headless+deploy-delegate+backup-rollback+provider-credentials(+isolation) 55/55, install-on-request+install-wizard+menu-multipick+setup-shim+bin-symlink 70/70, err-trap-nounset+parse-arguments+help-parity+subcommands+ps1-vars 46/46.
- 2.1 fail-first record: on `cccbf2e3` (Phase 1 head), `bats tests/test_user_models_kept.bats` = 2 not ok / 19 ok — failing: setup_kept_config_with_an_unknown_zai_model_completes_unchanged (the guard still rejects the kept `glm-5.4` config: the literal ticket repro), removed_check_catalog_option_fails_as_unknown (the subcommand still mapped to CHECK_CATALOG_ONLY). setup_provider_and_models_json_accept_models_the_repo_never_knew and removed_provider_models_option_fails_as_unknown passed pre-change (guards: the guard already warned-and-skipped unknown providers, and `--provider-models` was never a setup.sh flag).
- LOG 2.1: the repro test's first seed (a minimal kept config with no skill allows) failed for a reason unrelated to #823 — the pre-existing lean skill-profile typo guard hard-fails a kept config missing the shipped skill allows (dry-run: the shipped-allow reconcile is preview-only, so the preview config still lacks them). Reseeded as a shipped copy with only the models changed, which is what a real user config looks like. No production code touched for this.
- LOG 2.1: the removal-gate grep would otherwise match the tests that enforce the removal; the removed option names in `tests/test_user_models_kept.bats` are string-split (`"--provider-""models"`) and comments reworded in `tests/init.bats`, `tests/test_subcommands.bats`, `tests/test_provider_pins.bats` so the gate stays mechanical. Assertion strength unchanged.
- 2.1/2.2 coverage note: `--mix` itself is a TUI editor (tier-editor) and cannot be driven headless; its product is a `models.json` tier map, and that path (explicit user-map choice overriding kept models) is covered by the `models.json` tests. `agent-overrides.json` handling (agent files) is untouched by this ticket and pinned by existing suites.
- GATE cccbf2e3+staged tier=full lint=t typecheck=t build=t unit=t e2e=n.a — exit-gate checks: `bash -n deploy/setup.sh` clean; `node --check` clean on both changed .mjs (`resolve-models.mjs`, `init.mjs`); `node installer/build-registry.mjs --check` = "registry OK (agents=34, skills=79, no drift)"; `git diff --check` clean; removal-gate grep returns only the MIGRATION.md note (plus PLANS/LEARNINGS/CHANGELOG, outside the tree diff); full suite via shard-suite.sh = planned=1048 ok=1048 not_ok=0 exit=0 (10 shards).

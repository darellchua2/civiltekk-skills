# PLAN: Remove the repo model list and keep the user's models

**Branch**: feat/823
**Issue**: https://github.com/darellchua2/civiltekk-skills/issues/823
**Base**: dev

## Acceptance Criteria
- [ ] Setup completes with an unknown model set for `general`, `explore` or the top-level `model`, and all three are unchanged afterwards
- [ ] A re-run without model options changes no model in an existing `opencode.json`
- [ ] `--provider`, `--mix`, `models.json` and `agent-overrides.json` still apply, including models this repo has never heard of
- [ ] A fresh install still gets the default models
- [ ] No reference to the list or `--check-catalog` remains outside history and the migration note
- [ ] `MIGRATION.md` notes the removed option
- [ ] Full bats suite passes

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
- [ ] **1.1** Tests in new `tests/test_user_models_kept.bats`, real `setup.sh` runs in a throwaway `HOME` with the stubs `tests/test_install_on_request.bats` uses, plus resolver-level cases: unknown models in all three slots survive a kept config and an accepted overwrite; object-form model survives; two runs in a row change nothing; `--provider`, a `models.json` with an invented model, and a project map each override; a fresh install gets the defaults and no top-level `model`; `--models-only` follows the same rule
    — **Why:** setup rewrites a user's config
    — **Done when:** the "kept" cases fail on the unmodified tree
    — **Consumers affected:** CI only
- [ ] **1.2** Implement the precedence in the resolver and pass the old config from `setup.sh`
    — **Why:** the deliverable; removing the guard first would turn a visible error into a silent change
    — **Done when:** 1.1 passes. Existing tests that pin "the resolver always patches a kept config" (at least `tests/test_astra_context_override.bats`) are updated to the new rule and reported
    — **Consumers affected:** all deploy modes

### Phase 2: Remove the list
- [ ] **2.1** Delete the files, guard, flags, step and helper listed under Design. Delete `tests/test_provider_regen.bats`. In `tests/test_provider_pins.bats` keep the checks that need no list (every preset is an object with a `primary`, every pin has `provider/model` form) and drop the rest. Update the parity, subcommand and install-on-request tests
    — **Why:** the list limits which models people can use and goes stale
    — **Done when:** `git grep -nE 'provider-models|check-catalog|CheckCatalog|CHECK_CATALOG|regen-provider|isModelAvailable|modelAvailab'` returns only `PLANS/`, `LEARNINGS/`, `CHANGELOG.md` and the migration note
    — **Consumers affected:** anyone calling `--check-catalog`
- [ ] **2.2** README, `setup.sh --help` and header, the `$comment` fields in `installer/*.json`, root `AGENTS.md`, and a `MIGRATION.md` entry: the option is gone, any model works, and a mistyped model now fails on first use instead of during setup. State the precedence once in the README's model section
    — **Why:** the docs describe the guard as a feature
    — **Done when:** no document says setup validates models
    — **Consumers affected:** users

## Technical Notes
- bash 3.2 rules apply. Check `.github/workflows/release.yml` for files listed by name.
- Phase 1 gate light, Phase 2 is the ticket exit gate (`tier=full`).
- Breaking (an option is removed): the Phase 2 commit carries `!` and a `BREAKING CHANGE:` paragraph.

## Risks & Mitigation
- A user who never chose a model stays on the default they were first given when the repo default changes. Accepted: `--provider` or `models.json` moves them, and the output says "kept".

## Trace

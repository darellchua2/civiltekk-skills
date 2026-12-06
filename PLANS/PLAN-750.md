# PLAN: remove --dry-run prints a plan and writes nothing

**Branch**: feat/750
**Issue**: https://github.com/darellchua2/civiltekk-skills/issues/750
**Base**: dev (`c42716c4`)

## Acceptance Criteria

- [x] `remove <skill> --dry-run` prints one JSON plan that carries `"dryRun": true` and the paths it would remove, and leaves the skill folder and its manifest entry in place
- [x] A dry-run `remove` writes nothing: no delete, no manifest rewrite, no by-product
- [x] Every other `init.mjs` subcommand that can write honours `--dry-run`; a gap the sweep finds is fixed the same way or reported
- [x] A bats case in `tests/` asserts that the skill folder and its manifest entry survive `remove <skill> --dry-run` and that the output carries `"dryRun": true`
- [x] The repo's own gate is green on the final tree (registry `--check`, `node --check`, tarball guard, every `tests/*.bats`), with counts compared against the untouched base

## Dependency & Consumer Map

| Node (file/module) | Depends on (must precede) | Consumers (who depends on this) | Change risk |
|---------------------|---------------------------|---------------------------------|-------------|
| `installer/init.mjs` `cmdRemove()` (`:1577`) | — | CLI `remove` / `rm` dispatch (`:1935-1936`). No script calls it: `deploy/`, `skills/` and `README.md` hold no `remove` invocation. Real run pinned by `tests/init.bats` (#564 rm alias) and the remove cases of `tests/{agents,claude,copilot,kilo,kimi,zcode}_target.bats` | medium: destructive verb; dry-run output goes from one prose line to a JSON doc |
| `installer/init.mjs` `doPrune()` (`:895`) | — | preset/init flow `--prune` (`main()` `:1981`) and prune-only mode (`:1960`); CLI only. Real run pinned by `tests/init.bats` (#561 and the `:129` preset-prune case) | medium: destructive path |
| `installer/init.mjs` `sweepLegacySkillCopies()` (`:880`) | — | `writeInstall()` (`:618`, already behind `!dry`) and `doPrune()` (`:922`) | low: one optional argument whose default deletes as before |
| `skills/civiltekk-skills-assistant/references/retire.md` §4 (`:98-111`) | — | documents `remove <old-name>` and `prune --dry-run` for installed copies, and names the preset flow with `--prune` as the way project installs are removed | none: every statement there stays true, no edit |
| `tests/init.bats` | 1.2, 2.2 | gate | low |

## Implementation Phases

### Phase 1: remove --dry-run prints a plan and writes nothing

- [x] **1.1** Add the case `remove --dry-run prints the plan and writes nothing (#750)` to `tests/init.bats`, after the #564 rm-alias case: install `tdd-workflow-skill` in a swapped `HOME`, run `remove tdd-workflow-skill --dry-run`, and assert the output carries `"dryRun": true`, parses as one JSON doc with `scope` `user`, `paths` equal to the installed folder and a manifest record for the name, that the folder and a byte-identical manifest survive, and that a name the manifest does not know also answers with a `"dryRun": true` doc.
    — **Why:** the regression has to be observable before the fix; on the unmodified tree this exact run deletes the skill.
    — **Done when:** `bats tests/init.bats` reports this case `not ok` on the unmodified `installer/init.mjs` (it fails at the `"dryRun": true` grep because the run prints `removed 'tdd-workflow-skill' from user scope.`).
    — **Consumers affected:** gate only.
    — **Done:** the case sits after the #564 rm-alias case and failed on the unmodified `init.mjs` (`not ok 40`, at the `"dryRun": true` grep, 46 of 47 ok); files: `tests/init.bats`; fixes: none
- [x] **1.2** Restructure `cmdRemove()` into plan then apply: compute read-only the agent files and skill folders that exist (every `TARGETS` row), the manifest record and the shipped plugin artifacts that stay; with `opts.dryRun` print `{ dryRun: true, scope: "user", name, paths, manifest, pluginsRemain?, note? }` (update's dry-run shape, `:1778`) and return before the first write; a real run deletes the planned paths and keeps its prose.
    — **Why:** every write now sits after one dry return, so a later edit cannot add an ungated delete ahead of it, and the JSON doc is what `--help` already promises every command ("preview, write nothing").
    — **Done when:** the 1.1 case passes and the real-remove cases still pass (`tests/init.bats` #564, the remove cases of `tests/{agents,claude,copilot,kilo,kimi,zcode}_target.bats`).
    — **Consumers affected:** people running `remove`/`rm --dry-run`: the output changes from one prose line to a JSON doc and nothing parses it; the real run's output is unchanged.
    — **Done:** `cmdRemove()` computes the plan read-only, prints `{ dryRun, scope, name, paths, manifest, pluginsRemain?, note? }` under `--dry-run` and returns before its first write; the 1.1 case passes and the seven real-remove cases pass (10 affected files, 125 ok, 0 not ok); files: `installer/init.mjs`; fixes: none

### Phase 2: the preset-flow prune honours --dry-run

- [x] **2.1** Add the case `--prune --dry-run prunes nothing (#750)` to `tests/init.bats`, after the #561 case: install `tdd-workflow-skill` into `$TMP_PROJ`, preview a switch to `core` with `--prune --dry-run` (stdout must be one JSON doc whose skills do not hold the name), then prune-only `--prune --dry-run`; assert both notices name the folder and the folder and a byte-identical manifest survive.
    — **Why:** the sweep found the same gap one verb away: `--prune --dry-run` deleted every entry outside the new set and then printed `"dryRun": true`.
    — **Done when:** `bats tests/init.bats` reports this case `not ok` on the unmodified `installer/init.mjs` (stdout starts with `pruned 1 previously-installed entries`, so the JSON parse fails).
    — **Consumers affected:** gate only.
    — **Done:** the case sits after the #561 case and failed on the unmodified `doPrune()` (`not ok 33`, at the stdout JSON parse, 47 of 48 ok); files: `tests/init.bats`; fixes: none
- [x] **2.2** Gate `doPrune()`: read `opts.dryRun`, skip the two `rm` calls and the legacy-dir sweep (new optional `dry` argument on `sweepLegacySkillCopies()`), and report the would-prune list on stderr; the real run is unchanged.
    — **Why:** stderr keeps a `--prune --dry-run` preset flow's stdout the one JSON doc `writeInstall` prints after the prune.
    — **Done when:** the 2.1 case passes and the real-prune cases still pass (`tests/init.bats` #561 and the `:129` preset-prune case).
    — **Consumers affected:** preset/init flow `--prune` users: a dry run no longer deletes and its notice moves to stderr.
    — **Done:** `doPrune()` reads `opts.dryRun`: no `rm`, the legacy sweep reports instead of deleting (its new `dry` argument), and the would-prune list goes to stderr; the 2.1 case passes and the real-prune cases pass (#561 and the `:129` preset-prune case; 10 affected files, 126 ok, 0 not ok); files: `installer/init.mjs`; fixes: none

### Phase 3: Verification

- [x] **3.1** Run the full gate on the final tree with `HOME` under `/tmp/opencode/`: `node --check` on the `.mjs` files, `jq . package.json`, the npx tarball guard, `build-registry --check`, every `tests/*.bats` file; then the end-to-end proof (`npm pack` the tree, run the packed CLI through `npm exec`): `remove --dry-run` prints the plan and leaves a size+mtime snapshot of the throwaway `HOME` unchanged, a real `remove` deletes, and both `--prune --dry-run` forms leave the project snapshot unchanged.
    — **Why:** `cmdRemove` and `doPrune` are the only writers on their paths, but the suite is the PR CI and nothing else exercises the packed tree users actually run; the snapshot is the "writes nothing" proof, not a folder check.
    — **Done when:** the non-bats axes pass; every bats file exits 0 with `not ok` 0 and `ok` equal to the baseline plus the two new cases; in the packed-tree proof each `SNAPSHOT-OK` line reads `unchanged` for a dry run and the real `remove` reports the folder gone.
    — **Consumers affected:** none (verification).
    — **Done:** full gate on the clean tree `65d32e8c`: `node --check`, `jq . package.json`, `git diff --check` and the tarball guard ok; registry `--check` ok; 64 bats files 793 ok, 0 not ok, 1 skip (the baseline's 791 plus the two new cases); packed-tree proof through `npm exec` on the `npm pack` output: eight dry-run snapshots unchanged (packed and checkout `remove --dry-run`, not found, no manifest, `pluginsRemain`, a two-target agent, preset `--prune`, prune-only), the real `remove` deleted the folder and the real prune-only deleted everything; files: none; fixes: none

## Technical Notes

- Line references are on `dev` at `c42716c4` (the ticket cites `f2c95e87`): `cmdRemove` `:1577`, dispatch `:1935-1936`, `dryRun` in `BOOL_FLAGS` `:210`, update's dry-run doc `:1778`.
- **Sweep: every writer in `installer/` against `--dry-run`** (`grep -n 'await \(writeFile\|rm\|mkdir\|cp\|copyFile\|mkdtemp\|rename\)(' installer/*.mjs`, then each site traced to its guard):

  | Writer | Reached from | `--dry-run` |
  |---|---|---|
  | `writeInstall()` `:591` | preset/init flow, `add --project` | honours: returns at `:674` before any write; the legacy sweep sits behind `!dry` (`:617`) |
  | `writeUserScopeInstall()` `:1042` (with `writeSkillSidecar`, `shipPluginArtifacts`, `permitMerge`) | `add`, user scope | honours: returns at `:1052` |
  | `cmdUpdate()` `:1627` | `update` | honours: `dry` at `:1662`, `prune && !dry` at `:1671`, `!dry` at `:1732`, JSON at `:1777` |
  | `cmdPrune()` `:1813` | `prune` | honours: `:1826`, `:1840` |
  | `stampMissingRef()` `:114` | version router only | unreachable: the router needs `!opts.dryRun` (`:1865`) |
  | `cmdRemove()` `:1577` | `remove`, `rm` | **did not** — the ticket |
  | `doPrune()` `:895` with `sweepLegacySkillCopies()` `:880` | preset flow `--prune` (`:1981`), prune-only (`:1960`) | **did not** — the sweep finding; reproduced on the base tree: `--preset docs --yes --prune --dry-run` deleted 3 agents and 20 skills, prune-only `--prune --dry-run` deleted the rest |

  `resolve-models.mjs` gates every write on `!O.dryRun` (`:175`, `:400`, `:431`, `:474`). The `tui-primitives.mjs` CLI offers no `--dry-run` flag and writes only its explicit `--out`.
- **Found and not changed** (no write, outside this ticket): `prune --dry-run` prints its report as prose on stdout (`:1841`), pinned by `tests/test_prune_verb.bats`; `add --dry-run` from a checkout previews the running tree while a real `add` without `--ref` installs the latest tag, because the router skips dry runs (`:1865`).
- **Safety**: every test, dry run and repro for this ticket runs with `HOME` under `/tmp/opencode/`. The suite is not self-isolating: `tests/test_provider_credentials.bats` writes `auth.json` through `XDG_DATA_HOME` when that variable is exported, so the gate env sets `HOME` and `XDG_CONFIG_HOME` only, as the pipeline rule and CI do.
- **Baseline on the untouched tree `c42716c4`**, same env and the pinned `tests/lib/bats-core` (`d9faff0d`): 64 files, 791 ok, 0 not ok, 1 skip (`test_setup_flavor.bats`, a desktop-CLI condition this env does not meet); `node --check`, the tarball guard and `build-registry --check` pass. The exit gate must read 793 ok, 0 not ok, 1 skip.

## Dependencies

None.

## Risks & Mitigation

- **Dry-run output changes shape** (prose to JSON for `remove --dry-run`): nothing parses it; the real run's lines are unchanged and pinned by the existing remove cases.
- **The real run deletes from the computed plan** instead of probing again: same `existsSync` predicate, and the seven real-remove cases run in both the phase gate and the exit gate.
- **A second ungated writer could be added later**: each fix has a case that fails without its gate, and the sweep table above is the checklist for the next `init.mjs` writer.

## Trace

LOG Plan review (2026-12-06): triage selected no reviewer. No cross-module consumer: every caller of `cmdRemove()`, `doPrune()` and `sweepLegacySkillCopies()` is in `installer/init.mjs`, and `deploy/setup.sh` reaches the installer only through `add`, `update` and `prune`. No frontend files. Requirements gate skipped: five concrete ACs on a bug ticket, and the "or reported" branch of AC 3 is settled by the sweep table in Technical Notes.
LOG Phase 1 gate, fix-on-fail 1/3: the lint axis read FAIL on `PLANS/PLAN-750.md:87: new blank line at EOF`, the PLAN commit's trailing blank line. Removed in this commit; the range check reads the fix only once committed, so the lint axis was re-run on the commit before the push.
GATE 1fd65c37 tier=light lint=t typecheck=n.a build=- unit=t e2e=-
GATE 65d32e8c tier=light lint=t typecheck=n.a build=- unit=t e2e=-
LOG Full verification at exit: ticket exit gate (3.1) on the implementation commit `65d32e8c`; every axis ran in a throwaway HOME under /tmp/opencode/.
GATE 65d32e8c tier=full lint=t typecheck=n.a build=t unit=t e2e=t
LOG Code review (2026-12-06), inline, `origin/dev...feat/750`: 0 Critical, 0 Major, 4 Minor (the plan loop joins each path twice; `doPrune()` carries two near-identical report blocks; `manifest.path` is constant per HOME; the dry no-manifest note omits the adoption hint the real run prints). Direct-caller coverage complete: `sweepLegacySkillCopies()` (`writeInstall()`, `doPrune()`), `doPrune()` (both `main()` call sites), `cmdRemove()` (the `remove`/`rm` dispatch). No fix, so no re-gate. No requirements gaps. Capture candidates went back to the orchestrator.

# PLAN: update keeps what its source cannot supply

**Branch**: feat/757
**Issue**: https://github.com/darellchua2/civiltekk-skills/issues/757
**Base**: dev

## Acceptance Criteria

- [x] `update` run from an npx tree (`npm pack` output) reports an unchanged skill as unchanged and writes nothing into it. Case "update from the pack tree leaves an unchanged skill untouched"; live npx run 2 reports `updated 0`.
- [x] A re-copy, from any source, keeps the installed `.skill-source.json` and the files npm never packs (nested `.gitignore`, `.npmignore`) when the source does not supply them. The two stamp cases, and live npx run 1.
- [x] Alternating `update` between a checkout and an npx tree does not change the verdict for an unchanged skill. Case "the verdict does not follow the source".
- [x] A bats test runs `update` against an `npm pack` tree and fails on the previous behaviour. Existing suites pass. `tests/test_update_npm_tarball.bats`: 5 of 6 cases fail on `dev`'s `init.mjs`; 64 files, 790 ok.

## Dependency & Consumer Map

| Node (file/module) | Depends on (must precede) | Consumers (who depends on this) | Change risk |
|---------------------|---------------------------|---------------------------------|-------------|
| `installer/init.mjs` `hashSkillDir()` | — | `add` manifest hash (`init.mjs:1089`), legacy-manifest upgrade (`:1626`), `update` source hash (`:1698`, `:1700`) | med: one shared hash; the change only removes two names from it |
| `installer/init.mjs` `cmdUpdate()` skill re-copy (`:1704-1716`) | `hashSkillDir()` | cross-module: `deploy/setup.sh` calls `update` (`:3751` convergence pass, `:4034`); README `:429-430`; tests `deploy_delegate.bats`, `test_ships_plugins.bats`, `test_dry_run_leaks.bats` | med: setup.sh depends on the CLI contract; output lines and exit codes (`:3859`) do not change |
| `tests/test_update_npm_tarball.bats` (new) | `npm` on PATH; `npm pack` of this repo | gate | low |

## Implementation Phases

### Phase 1: Hash only what npm can ship

- [x] **1.1** Add `NPM_NEVER_PACKS` (`.gitignore`, `.npmignore`) beside `SIDECAR` and skip those names in the `hashSkillDir()` walk; export `hashSkillDir` so a test can call it.
    — **Why:** an npx tree can never contain those files, so a hash that counts them gives the same content two hashes, one per source.
    — **Done when:** `hashSkillDir()` returns the same value for `skills/cad-viewer-skill` in the checkout and in a packed tree; `tests/test_update_npm_tarball.bats` case "tree and pack hash the same for every skill" passes.
    — **Consumers affected:** every `hashSkillDir()` caller (`add` `:1089`, legacy upgrade `:1626`, `update` `:1698`/`:1700`); one-time `updated 1` for a checkout-installed skill that holds a nested ignore file.
    — **Done:** `NPM_NEVER_PACKS` (`.gitignore`, `.npmignore`) beside `SIDECAR`; `hashSkillDir()` skips those names and is exported; files: `installer/init.mjs`; fixes: none
- [x] **1.2** Add `tests/test_update_npm_tarball.bats` with a `setup_file` that packs the repo once, and the parity case: every `skills/*` dir hashes the same in the tree and in the pack.
    — **Why:** the fix assumes the two never-packed names are the only difference between a tree and its pack; this case is what fails first if npm ever drops another file class.
    — **Done when:** the case passes on the fix and fails against the base `init.mjs` for `cad-viewer-skill`.
    — **Consumers affected:** gate only.
    — **Done:** `tests/test_update_npm_tarball.bats` packs the repo once per run; precondition and parity cases pass (`same 79 skills`); with the export but not the skip the parity check prints `DIFF 79 skills: cad-viewer-skill`; files: `tests/test_update_npm_tarball.bats`; fixes: none

### Phase 2: Keep what the source cannot supply

- [x] **2.1** In the `cmdUpdate()` skill branch, read the sidecar and any nested `.gitignore` / `.npmignore` from the installed dir before the `rm`, and write back the ones the copied source did not supply.
    — **Why:** the re-copy mirrors its source. From an npx tree that deletes the stamp and the ignore file; from any source it deletes the stamp.
    — **Done when:** in a sandbox, a change applied from a packed tree reports `updated 1`, lands the new content, and leaves `.skill-source.json` and `scripts/viewer/.gitignore` in place; the same holds from the checkout.
    — **Consumers affected:** `deploy/setup.sh` (`update`, `update --prune`), README `:429-430`.
    — **Done:** `cmdUpdate()` reads the stamp and the never-packed files before the `rm` and writes back the ones the copy did not supply (`readKeptFiles()` / `restoreKeptFiles()`); sandbox: unchanged via the pack `updated 0`, checkout after pack `updated 0`, a change via the pack and via a complete tree `updated 1` with the stamp byte-identical and the ignore file kept; files: `installer/init.mjs`; fixes: none
- [x] **2.2** Add the behaviour cases to the same file: unchanged skill through the pack tree (`updated 0`, both files intact); changed skill through the pack tree; changed skill from the checkout; checkout run after a pack run stays `unchanged`.
    — **Why:** a checkout never shows the defect; only a packed tree does, and each case pins one line of the ticket.
    — **Done when:** the four cases pass on the fix; against the base `init.mjs` the unchanged case, both stamp cases and the flip-flop case fail.
    — **Consumers affected:** gate only.
    — **Done:** four behaviour cases in `tests/test_update_npm_tarball.bats` (unchanged via the pack, pack run then checkout run, change via the pack, change via a complete tree); 6 of 6 pass here, 5 of 6 fail on `dev`'s `init.mjs`, and only the two stamp cases fail with the carry-over removed; files: `tests/test_update_npm_tarball.bats`; fixes: none

### Phase 3: Verification

- [x] **3.1** Run the full gate on the final tree: `node --check` on the changed `.mjs`, registry `--check`, every `tests/*.bats`; then the pushed branch through real npx in a sandbox seeded from the maintainer's manifest and `cad-viewer-skill` copy, and a `--dry-run` against the real install.
    — **Why:** the hash is shared by `add` and `update`, and setup.sh drives `update`; only the whole suite plus a real npx run covers them all. The seeded sandbox shows what the maintainer's first real run will do.
    — **Done when:** all bats files green with a count recorded; in the seeded sandbox the first npx run reports `updated 1` and leaves `.skill-source.json` and `scripts/viewer/.gitignore` in place, the second reports `updated 0`; the dry-run against the real install prints a plan and changes no file under `~/.config/opencode`.
    — **Consumers affected:** none (verification).
    — **Done:** full gate on the clean tree `47e7977d`: lint ok, `npm pack --dry-run` guard ok, 64 bats files 790 ok 0 not ok 0 skip; real npx (`github:darellchua2/civiltekk-skills#feat/757`, fetched `47e7977d`) in a sandbox seeded from a copy of the maintainer's manifest and skill: run 1 `updated 1` with stamp and ignore file byte-identical, run 2 `updated 0`; dry-run against the real install changed 0 files under `~/.config/opencode` and plans `updated ["cad-viewer-skill"]`, unchanged 112; files: `PLANS/PLAN-757.md`, `docs/decisions.md`, `docs/runbooks.md`; fixes: none

## Technical Notes

Evidence gathered on `dev` at `74a425c4`, sandboxed `HOME`, real `npm pack` (npm 11.19.0, 3 s, 6.8 MB):

- Tree has 803 skill files, the pack 802. The one file in the tree and not in the pack is `skills/cad-viewer-skill/scripts/viewer/.gitignore`. Zero content differences.
- `npm pack` drops `.gitignore` and `.npmignore` at any depth, root included, and still applies nested ones as exclusion rules.
- Install from the checkout, then `update` from the pack with no catalog change: `updated 1`; installed copy loses `scripts/viewer/.gitignore` and `.skill-source.json` (the ticket).
- Same install, `update` again from the pack: `updated 0`. Then from the checkout: `updated 1` (verdict flips with the source).
- A real change applied from the checkout: `updated 1`, and `.skill-source.json` is gone (every re-copy deletes the stamp, whatever the source).
- `deploy/setup.sh` has no hashing of its own; it calls `init.mjs update`, `update --prune`, `add`.
- Nothing outside `init.mjs` reads the sidecar; `list installed` reads the manifest first.
- Existing manifests hold the old hash. After this change the first `update` reports a checkout-installed skill with a nested ignore file as updated once, then unchanged. That applies to `cad-viewer-skill` only.

## Dependencies

None. #756 touched the `add` router in `init.mjs`, a different region.

## Risks & Mitigation

- npm starts dropping another file class: the parity case (1.2) fails before any user sees a false verdict.
- The pack step needs `npm`: CI installs Node with npm; `npm pack --pack-destination` writes outside the repo.
- Flip-flop across sources: covered by the shared hash (1.1), not by source detection.

## Trace

LOG Plan review (2026-12-06): architecture review, inline. Major: 3.1's Done when had no pass path, because the maintainer's manifest stores the old-style hash and the first run reports `updated 1` once. Rewritten around a seeded sandbox. Minor: `test_dry_run_leaks.bats` added to the Consumer Map. All map consumers inspected; no requirements gaps.
GATE 6dadd92c tier=light lint=t typecheck=n.a build=- unit=t e2e=-
LOG Phase 2 gate escalated to full: `cmdUpdate()` has a cross-module consumer (`deploy/setup.sh` calls `update` at `:3751` and `:4034`).
LOG Phase 2 full gate, fix-on-fail 1/3: the build axis read FAIL because the gate script ran under `pipefail` and `grep -q`'s early exit closed the pipe on its writer. The tree was not at fault: `npm pack --dry-run` exits 0 and lists `skills/`, `agents/` and `installer/`. Script fixed, axis re-run ok on the same tree (the two modified files are dated 05:57 and 05:58, the first gate log 05:59). Unit: 64 files, 790 ok, 0 not ok, 0 skip.
GATE 47e7977d tier=full lint=t typecheck=n.a build=t unit=t e2e=n.a
LOG Full verification at exit: ticket exit gate (3.1), same tree as the Phase 2 gate, every axis re-run. The e2e axis is the live npx proof in 3.1's Done line.
GATE 47e7977d tier=full lint=t typecheck=n.a build=t unit=t e2e=t
LOG Code review (2026-12-06), inline, `origin/dev...feat/757`: 0 Critical, 0 Major, 2 Minor (a third private tree-walk in `init.mjs`; a nested ignore file removed upstream lingers in installed copies). Direct-caller coverage complete. No fix, so no re-gate. Capture: one decision and two runbook entries, in this commit.
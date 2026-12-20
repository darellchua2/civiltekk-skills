# Runbooks

Environment incidents and their fix, newest first. Capture rule: `civiltekk-memory-skill`.

## Counting setup.sh function output in a sandbox: never replace PATH, prepend an empty dir

Setting `PATH="/nonexistent"` to simulate missing binaries kills the outer `bash` lookup itself (`bash: command not found` — rc 0, zero output), which reads exactly like a real absence and can fake a base counterexample. Prepend a fresh empty dir instead (`PATH="$d/empty:$PATH"`, the pattern `tests/test_agent_detection_seed.bats` already uses) so shell/`mktemp`/`grep` survive while the probed binaries stay missing. Seen 2026-12-20 (feat/784 base-counterexample evidence).

## PLAN Trace gate memos are append-only — never `sed s/^GATE/`, never amend a pushed commit

Phase memos append under `## Trace` (newest last). A `sed "s/^GATE .*/…"` replacement overwrites the previous phase's memo line, and amending an already-pushed phase commit to fix it turns the next push non-fast-forward (rejected; no force-push on pipeline lanes). Restore order in the NEXT phase's atomic commit instead — the Trace is append-only across the run, so a memo landing one commit late is a deviation worth a LOG line, not a rewrite. Seen 2026-12-20 (feat/784 phases 2-3).

## `bats tests/` shows one red test on a machine that has an `opencode` binary under `/usr/bin`
Created: 2026-12-19
**Symptom:** A full local run of `bats tests/` ends 828 ok, 1 not ok: `setup_opencode_fresh_install_offers_official_installer_first` (`tests/test_v2_cli_package.bats:83`) never reaches its prompt. The same suite is green in hosted CI on the same commit (the #782 run, base `7ca5cf2b`).
**Cause:** The test scrubs `PATH` to `/usr/bin:/bin` so that the fixture sees no real `opencode` and the flavor resolves to `none`. On a machine with an `opencode` binary there (a Desktop package or a manual copy), `detect_opencode_flavor` returns `other` or `desktop` and `setup_opencode` returns before the fresh-machine branch. The test cannot pass on such a machine for any tree.
**Fix:** Nothing to change in the tree under test; classify first. Run the failing file on an untouched export of the base (`git archive origin/dev | tar -x -C <dir>`), then run the test's body with the one cause removed (a directory of symlinks to every program in `/usr/bin` except `opencode`, put on `PATH` ahead of it). An identical verdict on the base and a pass with the binary hidden mean the change is not the cause; the hosted `test` job is the verdict for that test. Write the gate memo with the count (`unit=828/829`), never `unit=t`. The lasting fix is a hermetic test (a stub directory on `PATH` instead of the system directories), which is its own change.
**Related:** `PLANS/PLAN-782.md` (Trace, the unit-axis LOG lines).

## Installer wave against app repos: the installer clobbers curated AGENTS.md and .opencode.json, and add can silently no-op
Created: 2026-12-09
**Symptom:** During the betekk/canvastekk-tracker#4466 installer wave, a civiltekk-init project `add` regenerated canvastekk-frontend-nextjs's curated AGENTS.md as a 15-line stub (caught in review on betekk/canvastekk-frontend-nextjs#4793), and a single-skill `add` gutted betekk-skills' `.opencode/opencode.json` permissions array (~95 sibling entries removed). Separately, `add <skill> --project . --force` over an existing copy printed the full "installed into ..." summary but wrote nothing (file md5s unchanged, no sidecar) on two of four reinstalls.
**Cause:** The project flow writes AGENTS.md and .opencode.json unconditionally, scoped to the current selection — last-writer-wins on the whole file. The add-over-existing skip path still prints the success summary.
**Fix (wave pattern):** before each installer call on an app repo: snapshot AGENTS.md; install `rm -rf .agents/skills/<name>` first (rm-then-add is deterministic), with `--no-deps` to preserve the repo's declared inventory; `git restore AGENTS.md` after; verify by file md5 + `.skill-source.json` stamp after EVERY add — never trust the summary. Guard-test material filed in betekk/canvastekk-tracker#4467.
**Related:** betekk/canvastekk-tracker#4467 (installer guard tests), betekk/canvastekk-tracker#4466 (the wave), betekk/canvastekk-frontend-nextjs#4793 (review round 1).

## A gate script reports FAIL on a green tree under pipefail
Created: 2026-12-06
**Symptom:** A full gate printed the tarball guard as FAIL while `npm pack --dry-run` exited 0 and listed `skills/`, `agents/` and `installer/`. The unit axis was green on the same tree.
**Cause:** The gate script ran with `set -o pipefail` and checked with `printf '%s' "$out" | grep -q " skills/"`. `grep -q` exits at its first match, so the writer got SIGPIPE, and `pipefail` reported the pipeline as failed.
**Fix:** Capture the output first and check it without a pipe: `grep -q -- " skills/" <<<"$out"`, or `grep -c`. Under `pipefail`, never pipe a large output into `grep -q`, `head` or `sed -n ...q`. Re-run only the axis that read wrong when the tree is unchanged.
**Related:** `PLANS/PLAN-753.md` hit a SIGPIPE flake in a test loop the day before. Second occurrence in this repo: promote the rule into `verification-loop-skill` the next time that skill is touched.

## Catalog site red on every dev push: the Pages environment allows a branch that no longer exists
Created: 2026-12-06
**Symptom:** Every push to `dev` ended with the Release workflow red. Tests passed and "Deploy catalog to Pages" failed before any step ran: `Branch "dev" is not allowed to deploy to github-pages due to environment protection rules`. The public site stayed at 31 October: 84 skills listed, 79 in the catalog.
**Cause:** The `github-pages` environment had a custom deployment policy naming only `main`. The catalog's default branch is `dev` and it has no `main`.
**Fix:** `gh api -X POST repos/darellchua2/civiltekk-skills/environments/github-pages/deployment-branch-policies -f name=dev -f type=branch`, then `gh run rerun <run-id> --failed`. The site listed 79 skills within a minute. Revert with `DELETE` on the policy's id.

# Runbooks

Environment incidents and their fix, newest first. Capture rule: `civiltekk-memory-skill`.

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

# Commit-message gate (pre-push validation)

Canonical contract for every automated push path: PLAN commits (worktree-pipeline 6e), phase commits (inline and delegated executors), review-fix commits, and CI red-fix commits. `plan-execution-skill`'s mode files and `worktree-pipeline-skill` carry operative copies of this gate at their push steps; this file is the definition they implement.

**Authority:** `commitlint` validates; this file defines WHEN and HOW agent pipelines validate. The project's `.commitlintrc*` / `commitlint.config.*` and `package.json` override every default here.

## The gate (run before any push of newly authored commits)

1. **Detect** whether the target repo uses commitlint: check each config pattern on its own (`ls` with two globs fails when EITHER is unmatched and would silently skip a repo that has only `commitlint.config.mjs`), or a `"commitlint"` block in `package.json`:

   ```bash
   commitlint_gate=0
   for f in commitlint.config.* .commitlintrc*; do
       if [ -f "$f" ]; then commitlint_gate=1; fi
   done
   if [ "$commitlint_gate" -eq 1 ] || grep -q '"commitlint"' package.json 2>/dev/null; then
       <run the sequence below>
   fi
   ```

2. Repo uses commitlint → validate the EXACT queued messages with the TARGET WORKTREE's own config, running from the worktree as cwd so its config, limits and presets load — strict mode, one check per commit, fail closed end to end. The range anchors at the PRE-COMMIT BASE — the tip recorded just before this phase authored its commit — never `origin/<base>`, which would revalidate already-pushed history on every later push:

   ```bash
   set -o pipefail
   # PRE_BASE was recorded before the phase commit: pre_base="$(git rev-parse HEAD)"
   range="$(git rev-list "${PRE_BASE:?PRE_BASE must be the tip recorded before the phase commit}..HEAD")" || { echo "commit-message gate: rev-list failed" >&2; exit 1; }
   [ -n "$range" ] || { echo "commit-message gate: no queued commit to validate" >&2; exit 1; }
   for c in $range; do
       git show -s --format=%B "$c" | npx --no-install commitlint --strict || { echo "commit-message gate: $c rejected" >&2; exit 1; }
   done
   ```

   The sequence is fail closed at every step: a failed range lookup aborts (an empty lookup is "nothing queued", never a pass); `pipefail` stops a failed message lookup from being masked by a later stage; and the explicit `|| exit 1` per message means an earlier rejected message can never be washed out by a later clean one — the first rejection ends the run. `PRE_BASE` must be set (the snippet aborts on an unset variable under `set -u`, and an unset anchor is a caller bug worth surfacing).

   `--strict` makes warnings fatal. Any nonzero exit — a warning, an error, or commitlint itself unresolvable — STOPS the push: fix the message (amend or reword), re-run until clean — fail closed: a configured check that cannot run is a stop-and-report, never a skipped check. Why: a wrapped body whose second line carried an issue reference triggered `footer-leading-blank` (a warning) even beside a correctly spaced footer, and the strict run exited 2 — three backend repos pushed such messages unvalidated.
3. Repo does NOT use commitlint → the message rules below still apply on every lane; commitlint's absence removes only the mechanical check, never the discipline.

## Message rules the gate enforces

- **Ticket references live only in a blank-line-separated footer** (`Refs: #123`) — never inline in the subject or body. Why: inline references are exactly what `footer-leading-blank` warns on; a blank-line-separated footer passes.
- **Never pair a closing keyword** (`Closes`, `Fixes`, `Resolves`) **with an issue reference in pipeline-authored commit prose, on any lane.** Why: GitHub copies the commit body into the squash message, so a closing prose reference can close the issue even after the PR body was corrected — the accidentally-closing squash case. Closing keywords belong to the closing lane's PR body (and the merge-time squash output composed from it), not to commits an agent authors during a run.
- **Follow the repository's own limits and presets** (subject/body length, types, scopes) — never hardcode one repository's numbers here.

## Non-goals

- Commits authored interactively outside agent pipelines are out of scope.
- Release-pipeline conventions (PR titles, squash titles, tags) belong to `semantic-release-convention-skill`; this gate only governs the pushes agent pipelines perform.

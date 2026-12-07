# Commit-message gate (pre-push validation)

Canonical contract for every automated push path: PLAN commits (worktree-pipeline 6e), phase commits (inline and delegated executors), review-fix commits, and CI red-fix commits. `plan-execution-skill`'s mode files and `worktree-pipeline-skill` carry operative copies of this gate at their push steps; this file is the definition they implement.

**Authority:** `commitlint` validates; this file defines WHEN and HOW agent pipelines validate. The project's `.commitlintrc*` / `commitlint.config.*` and `package.json` override every default here.

## The gate (run before any push of newly authored commits)

1. **Detect** whether the target repo uses commitlint: a `commitlint.config.*`, a `.commitlintrc*`, or a `"commitlint"` block in `package.json`.
2. Repo uses commitlint → validate the EXACT queued messages with the TARGET WORKTREE's own config, running from the worktree as cwd so its config, limits and presets load — strict mode, one check per commit:

   ```bash
   for c in $(git rev-list "origin/<base>..HEAD"); do
       git show -s --format=%B "$c" | npx --no-install commitlint --strict
   done
   ```

   `--strict` makes warnings fatal. Any nonzero exit — a warning, an error, or commitlint itself unresolvable — STOPS the push: fix the message (amend or reword), re-run until clean — fail closed: a configured check that cannot run is a stop-and-report, never a skipped check. Why: a wrapped body whose second line carried an issue reference triggered `footer-leading-blank` (a warning) even beside a correctly spaced footer, and the strict run exited 2 — three backend repos pushed such messages unvalidated.
3. Repo does NOT use commitlint → the message rules below still apply on every lane; commitlint's absence removes only the mechanical check, never the discipline.

## Message rules the gate enforces

- **Ticket references live only in a blank-line-separated footer** (`Refs: #123`) — never inline in the subject or body. Why: inline references are exactly what `footer-leading-blank` warns on; a blank-line-separated footer passes.
- **Never pair a closing keyword** (`Closes`, `Fixes`, `Resolves`) **with an issue reference in pipeline-authored commit prose, on any lane.** Why: GitHub copies the commit body into the squash message, so a closing prose reference can close the issue even after the PR body was corrected — the accidentally-closing squash case. Closing keywords belong to the closing lane's PR body (and the merge-time squash output composed from it), not to commits an agent authors during a run.
- **Follow the repository's own limits and presets** (subject/body length, types, scopes) — never hardcode one repository's numbers here.

## Non-goals

- Commits authored interactively outside agent pipelines are out of scope.
- Release-pipeline conventions (PR titles, squash titles, tags) belong to `semantic-release-convention-skill`; this gate only governs the pushes agent pipelines perform.

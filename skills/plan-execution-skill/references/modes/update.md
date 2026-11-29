# Mode `--update` — progress sync

> **Load rule:** invoke with `--update`. Branch-detected checkbox/progress sync only — no execution.

## Mode `--update` — progress sync

### Workflow

1. **Detect branch reference** from `git branch --show-current`: `GIT-123` (preferred), `issue-123` / `123` (legacy), `PROJECT-123` (JIRA).
2. **Find the PLAN file**: `PLANS/PLAN-GIT-{N}.md` for GitHub; `PLANS/PLAN-{ID}.md` for tracker keys (key format per `ticketing-skill`). Neither exists → graceful skip (not an error): "No PLAN file found for current branch — continuing without PLAN update."
3. **Analyze recent commits**: `git log ${BASE}..HEAD --oneline`, `git diff --name-only ${BASE}...HEAD`.
4. **Update checkboxes** — rules:
   1. Mark `[ ]` → `[x]` if the related file was modified
   2. Don't uncheck already-completed items
   3. Preserve all other content exactly
   4. **Preserve the atomic-step rationale triple verbatim** — when flipping a `**N.M**` step's checkbox, never strip or rewrite its `**Why:**` / `**Done when:**` / `**Consumers affected:**` lines. Change only `[ ]` → `[x]`.
5. **Add a progress note** for significant milestones (`## Progress Log` with date + summary + files changed).
6. **Commit — standalone only**: `git add "$PLAN_FILE" && git commit -m "docs(plan): update ${PLAN_FILE##*/} with current progress"`. Subroutine = invoked by run-plan/pipeline machinery as an internal step of a run in progress (keyed to that run context, never to a caller list) — skip this commit and sync checkboxes only; the run owns PLAN commits (`--gate` 4f folds them into the phase's atomic commit; `--soft` defers them to its single end-of-run tick commit). Every other invocation class — direct user triggers and agents' end-of-workflow syncs — is standalone and keeps the commit.

### Malformed-step flag primitive

A step using the `**N.M**` marker but missing a rationale line is **malformed** — flag it, don't fix it (the authoring source owns the fix):

```bash
grep -nE '^\- \[.\] \*\*[0-9]+\.[0-9]+\*\*' "$PLAN_FILE" | while read -r step_line; do
  step_no=$(echo "$step_line" | cut -d: -f1)
  for marker in "Why" "Done when" "Consumers affected"; do
    if ! sed -n "$((step_no+1)),$((step_no+3))p" "$PLAN_FILE" | grep -q "— \*\*$marker:\*\*"; then
      echo "WARNING: malformed step at line $step_no — missing a \"$marker\" line:"
      sed -n "${step_no}p" "$PLAN_FILE"
    fi
  done
done
```

This is the reusable primitive `worktree-pipeline-skill` §6d atomicity self-check depends on. Flag behavior: one warning per malformed step (line number + step text); never auto-rewrite or delete.

### Edge cases

- **No PLAN file** → graceful skip.
- **Non-standard checkbox format** → warn, proceed with caution.
- **Unparseable branch** → offer the most recently modified `PLANS/PLAN-*.md` (`find PLANS -name "PLAN-*.md" -mtime -1 | head -1`), confirm before using.

### Do / don't

- **Do**: update before PR creation, after milestones, after refactoring/testing; keep acceptance criteria aligned with actual work.
- **Don't**: uncheck completed items, modify plan structure, remove sections, change the issue reference.

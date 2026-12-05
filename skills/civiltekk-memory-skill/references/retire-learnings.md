# Route: retire — remove a repo's `LEARNINGS/` directory

> **Load rule:** read only when the repo still has a `LEARNINGS/` directory (trigger: retire LEARNINGS, triage learnings, remove learnings). Carries the one-pass triage, the six buckets and the deletion sweep. Every bash block requires bash (git-bash/WSL on Windows).

Goal: the whole corpus is triaged in one pass and the directory is gone.
Nothing is carried forward as a note — an entry either already lives in a
gate, becomes a dated runbook or decision entry, or is dropped. A large corpus
is never a reason to split the pass: the buckets are the same at 20 entries
and at 2,000.

## 1. List the entries by git creation date (oldest first)

```bash
git log --diff-filter=A --format='%ad' --date=short --name-only -- 'LEARNINGS/**/*.md' \
  | awk 'NF==1 && $0 ~ /^[0-9][0-9][0-9][0-9]-/ {d=$0; next} NF {print d, $0}' | sort \
  | awk '!seen[$2]++' | while read -r d f; do [ -f "$f" ] && echo "$d $f"; done
```

Each line is the entry's original creation date and path — the date a surviving
entry keeps as its `Created:` line in step 3. Untracked bodies (ignored files
that were never committed) carry no git date; list them with
`git status --ignored -- LEARNINGS` and date them by file modification time.

Then take a census of what the gates already cite, so the first bucket is a
lookup and not a guess. Entries are cited by path or by slug, and from more
places than the gate directories — cite every surface:

```bash
grep -rhoE 'LEARNINGS/[a-z-]+/[a-z0-9-]+\.md' AGENTS.md README.md skills/ agents/ .agents/ 2>/dev/null | sort -u
```

A path-only census can report nothing while gates cite entries by slug (a
"per `<slug>` recipe" aside); when the path census is empty, grep the slug of
each entry's file name across the same surfaces before concluding "uncited".

## 2. Bucket each entry (read the body once; first match wins)

| # | Bucket | Test | Action |
|---|--------|------|--------|
| 1 | gate-cited | a gate or doc cites the entry by path or slug | fold the cited fact into the gate, or drop the citation when the gate already carries it |
| 2 | restates-a-gate | a gate already states the rule | drop |
| 3 | recurring | the same correction appears in two or more entries, or was given twice | promote into the gate that owns the area (the promotion rule) |
| 4 | runbook | an environment incident with a fix (tool, CI runner, OS, service, install) | move into `docs/runbooks.md` as a dated entry |
| 5 | decision | a choice with a why that still holds | move into `docs/decisions.md` as a dated entry; one that was overturned gets `Superseded-by:` |
| 6 | stale | none of the above: routine, one-off, already superseded, or never verified | drop |

The order matters: an entry a gate cites is handled first (bucket 1), and an
entry that merely repeats a gate is never moved into a doc (bucket 2 comes
before 4 and 5).

## 3. Land the survivors first

- Gate promotions (buckets 1 and 3) land as their own commits — a gate is
  code-shaped and takes the repo's gate.
- Runbook and decision entries (buckets 4 and 5) go into the two docs with
  their **original** `Created:` date from step 1, newest first. A gate that is
  an installed catalog copy is changed at its source, never in place.

## 4. Delete

1. `git rm -r LEARNINGS/` — the bodies, `_index.md` if tracked, and the
   `.gitkeep` skeleton; then remove untracked leftovers
   (`git status --ignored -- LEARNINGS`).
2. `.gitignore`: delete the `LEARNINGS/**/*.md` ignore line and every
   `!LEARNINGS/…` negation.
3. Auto-inject: remove the learnings-autoinject plugin wherever it is installed
   (a project plugin directory, or the deployed user-level
   `~/.config/opencode/plugins/`), and unset its `LEARNINGS_AUTOINJECT_*`
   variables. Until that copy is gone, switch it off:
   `LEARNINGS_AUTOINJECT_DEFAULT=off`, or `/learnings-off` for the session.
4. `AGENTS.md`: replace the recall and capture lines with the pointer at
   `civiltekk-memory-skill` and the two docs.
5. Skills, agents and pipelines that still instruct a `LEARNINGS` write are
   fixed at their source (the skills catalog), not in the repo. In the repo,
   prove nothing that instructs a write is left:

   ```bash
   grep -rn 'LEARNINGS' --exclude-dir=node_modules --exclude-dir=.git . | grep -v '^./PLANS/\|^./CHANGELOG.md'
   ```

   History (`PLANS/`, `CHANGELOG.md`, dated records) keeps its mentions.
6. Commit: one `chore(memory): retire LEARNINGS` commit, then the repo's gate —
   guards may pin the old paths.

## Report

Entries triaged; per-bucket counts; gates edited; entries created in each doc
(with their original dates); files deleted; the residual-mention grep's hits,
each classified as history.

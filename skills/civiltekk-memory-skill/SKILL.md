---
name: civiltekk-memory-skill
description: >-
  Single source for agent memory: a lesson from a non-trivial fix goes to a
  gate skill, `docs/runbooks.md` or `docs/decisions.md` (dated, newest first,
  `Superseded-by:` on replacement), or nowhere; never a new `LEARNINGS/`
  file. Repeats promote into gates. Triggers: memory hygiene, capture
  learning, runbook entry, decision entry, promote to gate, retire LEARNINGS.
license: Apache-2.0
compatibility: opencode
category: Agent Optimization
---

# CivilTekk Memory

Where a hard-won lesson lives so that the next session finds it. Three memory
surfaces, one job each:

| Surface | Holds | Found how |
|---|---|---|
| Gate skills | what must always apply | auto-load with the task |
| `docs/runbooks.md` | environment incidents and their fix | read when the task touches that area |
| `docs/decisions.md` | decisions with a why | read when the task touches that area |

No new `LEARNINGS/` files. Authored instruction (gates, `AGENTS.md`) stays
separate from agent-written notes, and a note that recurs becomes a gate.

## When to use me

- At the end of a non-trivial fix, decision or correction — capture
- Before work in an area with past incidents or decisions — recall
- When a reviewer returns `Capture candidates:` — triage them
- When a repo still has a `LEARNINGS/` directory — retire it
  (`references/retire-learnings.md`)

## Capture — four outcomes (exactly one, first match wins)

1. **This must always apply** → edit or extend the gate skill that owns the
   area (a folding gate's checklist, a workflow's hard rule). No gate owns it
   yet → a one-line rule in the repo's `AGENTS.md`. A rule that must apply in
   every project → the user-level `AGENTS.md`.
2. **An environment incident with a fix** (tool, CI runner, OS, service,
   dependency install) → a new entry at the top of `docs/runbooks.md`.
3. **A decision with a why** ("X over Y because …") → a new entry at the top
   of `docs/decisions.md`.
4. **Routine** — the diff or the commit already says it, or it is a one-off
   with no next time → nothing.

Never captured: secrets, personal data, file contents, anything the diff
already records.

Match honestly: an incident's fix is outcome 2 on its first capture. It
reaches outcome 1 through the promotion rule, unless it is a rule every
change in that area must follow from the start.

**Installed gates are changed at their source.** A gate installed from a
skills catalog is never hand-edited: open the change in the catalog's repo and
name it from the entry's `Superseded-by:` line until the update lands.

**Committing.** The two docs and gate edits are ordinary tracked files: they
ride the commit that produced them, or a `docs(runbooks)` / `docs(decisions)`
commit when captured on their own. There is no separate capture commit and no
ignore rule to maintain.

## Entry format (both docs)

- One file per kind — `docs/runbooks.md`, `docs/decisions.md` — never a
  directory.
- Newest entry first. A new entry goes in above the previous newest; older
  entries are never reordered or rewritten. The only edit to an existing entry
  is adding its `Superseded-by:` line.
- Every entry: a `##` title, then `Created: YYYY-MM-DD`, then the body.
- An entry a newer one replaces gets `Superseded-by: <link to the newer entry
  or the gate>` under its `Created:` line, and stays in the file.
- Two branches adding to the same doc conflict at the top: keep both entries,
  newest `Created:` first.

### Runbook entry

```markdown
## CI: services do not start after the restart step
Created: 2026-12-05
**Symptom:** the deploy job's restart step exits 0 and the service is still down.
**Cause:** `systemctl restart svc-*` matches nothing when the unit name has no glob — the vacuous match exits 0.
**Fix:** restart by explicit unit name, then verify with `systemctl is-active`.
**Verify:** the job fails when the unit is missing.

## CI: services flaky after the restart step
Created: 2026-11-20
Superseded-by: [#CI: services do not start after the restart step](#ci-services-do-not-start-after-the-restart-step)
**Symptom:** intermittent downtime after a deploy. **Fix:** retry the restart up to three times.
```

### Decision entry

```markdown
## Keep generated indices untracked
Created: 2026-12-05
**Decision:** derived caches (indexes, manifests) are never committed.
**Why:** two writers appending to one tracked file is a merge hotspot, and the cache is rebuildable from the tree.
**Alternatives:** committing it (rejected — the hotspot); a lock file (rejected — no lock spans two machines).

## Append an ignore negation for every new note
Created: 2026-10-31
Superseded-by: `civiltekk-memory-skill` (capture rule — notes are not files)
**Decision:** each committed note adds its own `.gitignore` negation.
**Why:** the notes directory is ignored by default.
```

## Promotion rule

The second time a runbook or decision entry is needed — the same incident
recurs, the same decision is re-litigated, or the same correction is given
twice — promote it into the gate that owns the area and mark the entry
`Superseded-by: <gate>`. One need is an entry; two needs are a rule that must
load every time. Promotion is capture outcome 1 applied to an existing entry:
the gate carries the rule from then on, and the entry stays as the record of
when and why it became one.

## Recall

- Gates load themselves — nothing to do.
- `AGENTS.md` points at the two docs: where they are and when to read them.
  Read the entries that bear on the task when it touches an area with past
  incidents or decisions — before debugging an environment failure, before
  revisiting a design choice. No index, no manifest, no search tool.
- Reviewers read the two docs for the review topic before responding and
  return `Capture candidates:` for anything new (the contract is
  `reviewer-baseline-skill` §Mandatory Post-Review Learning Gate).

## Output

After a capture: the outcome chosen (1–4), the file edited and the entry
title — or "routine, nothing captured". After triaging reviewer candidates:
each candidate applied per outcome, and any declined with the reason.

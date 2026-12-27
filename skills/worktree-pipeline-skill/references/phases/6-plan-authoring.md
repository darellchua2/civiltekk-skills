# Phase 6 — PLAN authoring

**Load when:** Step 6 is current — after Step 5 re-validation, before
review (Step 7). **WHAT:** self-contained PLAN authoring — adopt/rename a
draft (6a), BRD/SRS draft linking (6b), PLAN generation from the canonical
template (6c), the atomicity self-check (6d), the PLAN commit + push (6e),
and the overlap hold gate (6f). All commands run **in the worktree**
(`worktrees/<KEY>`), on `feat/<KEY>`.
`$TICKET_ID` is the normalized ref (`#123` or `PROJ-123`; `<owner/name>#N`
for `tracker#N` forms — the close-keyword-safe fully-qualified form);
`$KEY` is its alphanumeric form (`123` or `PROJ-123`).

## 6a. Adopt or rename an existing PLAN draft

Before generating from scratch, check whether an existing draft should be
adopted (avoids duplicate plans, preserves git history). Canonical filename:
`PLANS/PLAN-${KEY}.md` — Step 8 invokes this exact path. Drafts named
`PLAN-GIT-<issue-number>.md` or other variants are `git mv`'d to the
canonical form on adoption.

1. **Search candidates in `PLANS/` only** (never repo root — a root
   `PLAN.md` may belong to unrelated active work):
   `ls PLANS/PLAN.md PLANS/PLAN-DRAFT-*.md PLANS/TODO-*.md 2>/dev/null`
   Also prior-iteration canonical names (`PLANS/PLAN-GIT-*.md` etc.).
2. **Already adopted?** Canonical name exists → skip to 6d.
3. **Single candidate → auto-adopt** via `git mv` (preserves history):
   `git mv "PLANS/PLAN-DRAFT-<slug>.md" "PLANS/PLAN-${KEY}.md"`.
   Before auto-adopting a generic `PLANS/PLAN.md`, verify its `**Issue:**`
   header matches this ticket; mismatch → non-candidate + warn.
4. **Multiple candidates → prompt the user** which to adopt, via the `question`
   tool with this payload shape (instantiate options from the actual drafts —
   best three matches plus the decline option, keeping within the 2-4 option
   cap; keep payloads small per deployed `AGENTS.md` §Question Tool Payloads):

   ```json
   {
     "questions": [
       {
         "question": "Multiple PLAN drafts match this ticket. Which should be adopted as PLANS/PLAN-<KEY>.md?",
         "header": "PLAN draft adoption",
         "multiple": false,
         "options": [
           {
             "label": "Adopt <draft-name>",
             "description": "git mv the draft to the canonical PLANS/PLAN-<KEY>.md form and continue with it."
           },
           {
             "label": "Keep drafts in place",
             "description": "Adopt nothing now; generate a fresh PLAN from the ticket and leave the drafts for manual cleanup."
           }
         ]
       }
     ]
   }
   ```
5. **Non-adopted candidates → left in place with a warning** (user cleans up).
6. **No candidate / no `PLANS/` dir** → `mkdir -p PLANS`, continue to 6b.

> Note: 6a searches relative to the worktree cwd — drafts must be
> **committed to `<base>`** to be adoptable here; uncommitted main-worktree
> drafts are invisible by design.

## 6b. BRD/SRS draft linking

Document-ladder order: **BRD first, then SRS**. For each:

```bash
ls docs/brd/BRD-draft-*.md 2>/dev/null   # then docs/srs/SRS-draft-*.md
```

If drafts found, ask the user (via `question` — harness binding, §Portability contract: OpenCode `question` · Claude Code `AskUserQuestion` · Other/none — plain-reply ask, skip linking if unanswered) whether to link one, using this
payload shape (instantiate `<BRD|SRS>`, `<key>`, and the draft name per ladder
order):

```json
{
  "questions": [
    {
      "question": "Found <BRD|SRS> draft(s). Link one to this ticket's PLAN?",
      "header": "Draft linking",
      "multiple": false,
      "options": [
        {
          "label": "Link <draft-name>",
          "description": "Rename the draft to the <BRD|SRS>-<key> form, repoint its **PLAN**: header, and record the path for 6c header injection."
        },
        {
          "label": "Skip — no link",
          "description": "Leave drafts in place; continue with an empty doc path (backward-compatible)."
        }
      ]
    }
  ]
}
```

On link:
- Rename: `git mv docs/brd/BRD-draft-{slug}.md docs/brd/BRD-{key}.md`
  (plain `mv` + `git add` if untracked); same for SRS.
- Update the doc header `**PLAN**:` placeholder to `PLANS/PLAN-{key}.md`.
- Record `BRD_PATH` / `SRS_PATH` for header injection in 6c.
- Declined/absent → empty path (skip — backward-compatible).

## 6c. Generate the PLAN

Write `PLANS/PLAN-${KEY}.md` using this template:

```markdown
# PLAN: <title>

**Branch**: feat/<KEY>
**Issue**: <ticket URL>          ← + `**BRD**: <path>` / `**SRS**: <path>` lines when linked
**Base**: <base>

## Acceptance Criteria
- [ ] <checkable criteria from the ticket>

## Dependency & Consumer Map

_Before writing steps, list each touched file/module and who consumes it. Use `codegraph_explore` (its call paths list consumers) or `tofu graph` + grep (IaC)._

| Node (file/module) | Depends on (must precede) | Consumers (who depends on this) | Change risk |
|---------------------|---------------------------|---------------------------------|-------------|
| `path/to/file`      | —                         | caller-A, module-B              | low/med/high |

## Implementation Phases

_Every step MUST be atomic and carry rationale. Reject any step missing a "Why"._

### Canonical step format
- [ ] **N.M** <single atomic action — verb + target + outcome>
    — **Why:** <what this unblocks / why it must precede others>
    — **Done when:** <objective, checkable completion signal>
    — **Consumers affected:** <who depends on this; none if N/A>

### Phase 1: <name>
- [ ] **1.1** <atomic action> (per canonical format)
…

## Technical Notes
<from ticket>

## Dependencies
<external dependencies / blocked-by tickets>

## Risks & Mitigation
<risks + mitigations>
```

**Step authoring rules** (enforced by 6d):
- **Atomic**: one reversible concern per step; two concerns → split.
- **Rationale mandatory**: every step has **Why**; a step without it is malformed.
- **Completion signal**: objective **Done when**, never subjective "done".
- **Consumers explicit**: blast radius visible to reviewers; "none" if isolated.
- **Checks that can fail**: a step that adds or changes a test or guard
  names a **Done when** check that fails on the unmodified tree; the
  execution evidence shows that failure before the step makes it pass. A
  check that already passes before the edit proves nothing.
- **Derived guards carry their fixture**: a guard that derives its input
  (parses a list or var block, scans files) ships a
  committed negative fixture showing it reports a violation — a manual
  proof recorded in the PLAN is not regression coverage.
- **Acceptance greps are referenced, not quoted**: a PLAN cites where a
  check's grep pattern lives (the ticket's AC line, the repo's lint rule)
  and states the intent; it never spells the raw pattern out. Why: a PLAN
  that quotes the pattern verbatim makes a no-exclusion run of that very
  grep fail on the PLAN itself (three repos in the 2026-12-05/06 run).

## 6d. Atomicity self-check (commit gate)

1. Read the PLAN back from disk.
2. For every `- [ ] **N.M**` / `- [x] **N.M**` step, confirm the three
   rationale lines follow it: `— **Why:**`, `— **Done when:**`,
   `— **Consumers affected:**`.
3. **Any step missing any field → do NOT commit.** Surface malformed steps
   (line number + text), fix, re-check. Gate must pass with zero malformed
   steps.
4. Also verify: Dependency & Consumer Map section exists; phase ordering
   matches the map's constraints; every Acceptance Criterion is addressed
   by ≥1 implementation step (catches silently forgotten requirements at
   authoring time — belt for thin-map tickets that select zero reviewers);
   every test/guard step's **Done when** fails on the unmodified tree, and
   every derived guard step names its committed negative fixture.
5. **Citations are read, not recalled**: every count and `file:line`
   citation in the PLAN was derived from the worktree at authoring time
   (`rg -c` for counts, `grep -n` for line numbers) — never copied from
   another PLAN or recalled from memory (why: two recalled citations in
   one PLAN — a `Superseded-by` count and line numbers from a sibling
   PLAN — survived authoring and were caught only by review, engine
   #1923). The same derivation duty covers the gate's own claims: run
   every sweep grep and derive its allowed-hit list from the post-edit
   tree before writing the done-when, and verify every cited issue number
   resolves in its named repo. After a roster or table-row removal, re-read
   the surrounding paragraph as a reader and sweep count words and
   positional referents ("three", "first two", "both") with the same rigor
   as the removed name — a name-keyed grep passes while stale ordinals
   remain. Phrase pins in wrapped markdown pin a single-line fragment, or
   normalize newlines (`tr '\n' ' ' < file | tr -s ' ' | grep -qiF …`)
   before grepping.
6. **No step writes to `LEARNINGS/`**: memory captures go to
   `docs/decisions.md`, `docs/runbooks.md`, or a gate skill — legacy
   LEARNINGS entries are read-only (repo memory policy, AGENTS.md §Project
   Memory); a step targeting `LEARNINGS/` is malformed.
7. **Deleting a pinned artifact re-points every pin in the same step**: when
   a PLAN removes a config artifact a guard greps, the same step re-points
   the guard at the surviving single source and its Done-when asserts the
   pin's survival — plus an absence guard that fails on the pre-edit tree;
   a dropped test can never fail (third occurrence of the pattern: #656's
   -v2 keys, #774's command template).
8. **Conditional decision rules are executed, not asserted**: every "if X
   keeps Y green" branch a PLAN cites is decided by running the one sweep
   that decides it, at authoring time — before any budget depending on the
   branch is finalized (the #774 citations-read-not-recalled duty applied
   to decision rules; PLAN-808's portability branch reds on an xvfb match
   and forces the fallback — discovered at review, decidable at authoring).
9. **The Consumer Map sweeps for the skill name, not just pin phrases**:
   grep `<skill-name>` across `skills/`, `agents/`, `deploy/`,
   `installer/`, and split the hits into pin-consumers (phrase pins —
   re-point when content moves) and pointer-consumers (`Step N` / `§X.Y`
   anchors — no re-point; step numbers and sub-headings are a frozen
   cross-skill interface, so the map records the pointer class explicitly).
   Phrase greps alone miss ~15 pointer-only sites (PLAN-808 review, #808).

## 6e. Commit and push the PLAN

Stage only paths that exist, and fail loudly when the PLAN itself did not
stage — `git add A B C` rejects the whole pathspec list when any path is
missing, and `2>/dev/null` hid that failure: nothing was staged, the commit
failed, and the PLAN was never pushed (ifc-service-app #888):

```bash
set -e -o pipefail   # one failed check stops the chain — no silent partial staging
plan="PLANS/PLAN-${KEY}.md"
if [ -e "$plan" ]; then git add -- "$plan"; fi
if [ -d docs/brd ]; then git add -- docs/brd/; fi
if [ -d docs/srs ]; then git add -- docs/srs/; fi
if git diff --cached --quiet -- "$plan"; then
    echo "ERROR: $plan was not staged - refusing to commit without the PLAN" >&2
    exit 1
fi
git commit -m "docs(plan): add PLAN-${KEY}.md" -m "Refs: ${TICKET_ID}"
# Commit-message gate (§Commit-message gate): validate the exact queued
# message before the push — strict, the worktree's own config; any nonzero
# exit (warning, error, commitlint unresolvable) stops here, fail closed.
# Detection checks each config pattern on its own: a repo with only
# commitlint.config.mjs arms the gate even though .commitlintrc* is absent.
commitlint_gate=0
for f in commitlint.config.* .commitlintrc*; do
    if [ -f "$f" ]; then commitlint_gate=1; fi
done
if [ "$commitlint_gate" -eq 1 ] || grep -q '"commitlint"' package.json 2>/dev/null; then
    git show -s --format=%B HEAD | npx --no-install commitlint --strict
fi
git push -u origin "feat/${KEY}"
```

`/run-plan` commits implementation phases, not an untracked PLAN — an
untracked PLAN file would be lost on worktree removal, which is why this
step pushes it. The commit message passes the §Commit-message gate before
the push — the check runs inside the snippet above, before `git push` —
and the reference rides a blank-line-separated footer (the second `-m`
paragraph is exactly that), leaving the staging guards above untouched.

> Skipped by design in pipeline context: initial ticket progress comment
> (execution follows immediately; ticket updates flow through Step 5
> re-validation and pr-workflow) and the branch-workflow setup signal
> (pipeline runs assume an established repo; run `/create-ticket` standalone
> if you want that signal).

## 6f. Overlap hold gate (between 6e and Step 7)

Use `../session-awareness.md` for a report-only neighbour check.

**Early leg (advisory)**: while any earlier in-run ticket still has an open
PR, intersect that PR's branch diff with THIS ticket's PLAN **Dependency &
Consumer Map touch-set** (materialize the map's first-column file paths,
normalize, `sort` — `comm -12` needs sorted input; the map 6d just
validated — at this boundary the branch diff contains only the PLAN commit,
so a `comm -12` on branch diffs would be vacuous here). Non-empty
intersection → **hold** ticket N: keep the worktree, report held, and
auto-resume when that PR's merge notification arrives — rebase `feat/<KEY>`
onto the updated base (push `--force-with-lease` after the rebase; conflicts
per the rebase-conflict rule, `../rebase-conflict-rule.md`) and
continue at Step 7, re-running the **full** gate iff the rebase touched
implementation commits (at this boundary the tree is PLAN-only — Step 8's
exit gate re-gates the real tree). Advisory default: an empty or missing
Consumer Map skips the early leg — worst case is a late hold at the 10a
authoritative check, never a wrong merge.

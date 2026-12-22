# Deployment sequencing — candidates, approvals, backports, recovery

> **Load rule:** read when choosing which release candidate reaches which
> target, when approving deployments per target, when cutting a maintenance
> backport, or when recovering from a partially deployed release. Carries the
> sequencing contract; branch/tag conventions stay in
> `references/release-pipeline.md`, and every repo-specific value is resolved
> from local policy (§8), never from this file.

This reference is **opt-in**: nothing here activates by itself. It applies
when a release is about to move between targets (an integration line, a
pinned staging line, a production line, a maintenance line — the names come
from local policy). It complements, and never changes, the commit/PR/tag
conventions this skill already defines.

## 1. Observed state vs. release selection

Separate two things that are easy to blur:

| | What it is | Where it comes from |
|---|---|---|
| **Release selection** (desired) | which candidate the operator decided should run on a target | the release decision: chosen commit, its version, its approval record |
| **Observed state** (actual) | what the target reports it is running, and whether its prerequisites hold | probes against the target itself |

Rules:

1. **Probe the target before and after every step.** Read the deployed
   version from the target's own output — its version endpoint, build
   manifest, or startup banner, whatever the app already exposes — plus the
   prerequisites the step depends on (schema/migration state, configuration
   presence, contract peers).
2. **Never infer observed state from a tag, a green parent CI run, or another
   target's state.** A tag names an intent; a green run names a build result;
   neither says what a target is executing right now. A parent pipeline going
   green does not mean the child deployment finished, and a target that was
   correct yesterday is not evidence for today.
3. **The plan is the delta.** Selection minus observation decides what the
   sequence must do. When they already match, the step is a no-op — record it
   and move on; when they disagree unexpectedly, stop and reconcile before
   deploying anything.

## 2. Immutable candidate evidence

A candidate is identified by evidence that cannot change after the fact:

- the **commit SHA** it was built from, and
- the **artifact digest or checksum** produced by that build.

Rules:

1. **Pin the evidence at build time** and carry the identical pair through
   every target of the sequence. A rebuild between targets is a new candidate
   — it re-enters the sequence from the start, including approvals already
   spent (which local policy may or may not waive; resolve there).
2. **A mutable tag alone is a label, not evidence.** Tags move; digests and
   SHAs do not. If local policy names releases by tag, record the tag *and*
   the digest it pointed at when approved.
3. **Record one evidence row per deployment**: candidate evidence, target,
   who approved, when it started and finished, and the evidence previously
   deployed on that target (the rollback anchor). If a target's probe reports
   different evidence than the row claims, stop — the row is wrong or the
   target is lying, and both are stop conditions.

## 3. Target-specific approval

Approval binds to the **target**, not to the candidate:

1. An approval spent on one target does not authorize another. Who may
   approve which target, and what evidence they need, is local policy — the
   sequence requires the row to exist before the step runs, and does not
   invent one.
2. Re-approval is required when the scope changes after approval: a different
   candidate, a widened deployment scope, or a recovery plan that differs from
   the approved plan.
3. A green CI run is build evidence, not approval. It never substitutes for
   the target's approval row, and it never reserves the target (see §6).

## 4. Minimum compatible scope

Deploy the smallest set that stays compatible — the fix's **closure**, not a
habit-width blast:

1. Start with the changed component, then add only what must move with it:
   schema changes before the code that needs them; contract peers (producer
   and consumer of a changed interface) together; clients after the servers
   they call.
2. Compatibility direction decides the order, not convenience: at every
   moment of the sequence, each running component must tolerate the interface
   and schema state actually deployed around it.
3. If two components *could* move separately but nothing breaks when they do,
   they move separately. Doubt about a *must*-pair is resolved from the
   dependency direction (who reads whose contract), never from deployment
   habit — and if the direction cannot be determined, treat the pair as
   coupled for that release and record why.

## 5. Maintenance backports — one fix, two lines

The same fix often must exist on the active development line and on a
maintenance line for already-released users. Treat them as **two independent
candidates**:

| | Active-line candidate | Maintenance-line candidate |
|---|---|---|
| Source | the fix merged to the active line | the same change carried over (cherry-pick or equivalent) onto the maintenance line |
| Testing | run on the active line's dependencies | **re-run on the maintenance line's own dependencies** — being tested upstream is context, not evidence |
| Version | next active-line version | next maintenance-line version, numbered per local policy |
| Approval | per its own targets | per its own targets, independently |

Rules:

1. **Separate session handoff.** The session that shipped the active-line
   candidate hands off to a fresh session for the maintenance line. The
   handoff notes carry the change and its rationale, the evidence rows, and
   the open questions — never the active line's go-decision, which is not
   transferable.
2. The backport session **starts from observed state on the maintenance
   line**: it re-checks prerequisites there (the maintenance line may lack
   dependencies the active-line fix assumed) and re-derives the minimum scope
   for that line; both lines rarely have identical closures.
3. Either line may ship without the other, and either may be abandoned
   without blocking its twin — the pairing is by content, not by fate.

## 6. Concurrency

1. **One candidate in flight per target.** Two candidates racing one target
   make at least one evidence row false. The serialization mechanism is local
   policy (pipeline queue, deploy lock, human ordering); when the house has
   none, hold a human-ordered sequence and say so in the evidence rows.
2. **A green parent run reserves nothing.** While a target is in flight,
   another candidate waits, regardless of how green its pipeline is.
3. **Re-probe after any concurrent interference.** If anything else touched a
   target between the plan and the step (an emergency fix, another team's
   release), the observed-state probe re-runs and the delta is re-derived
   before proceeding.

## 7. Partial recovery

A deployment that stops midway (some steps done, some not) is a decision
point, not a resume point:

1. **Stop means stop writing.** The failed sequence issues no further
   writes. Before probing for recovery or authorizing one, account for every
   writer the sequence set in motion: drain the writers already running, or
   formally stop them, and record which happened. A child the parent queued
   before the stop may still complete afterwards — its outcome is captured
   into the evidence rows, not cancelled by the stop. Only then capture
   observed state on every target already touched.
2. **Decide fresh.** The pre-deployment approval authorized the planned
   sequence; it did not pre-authorize the recovery. Roll forward or roll back
   is a new decision made with observed state in hand, and it gets its own
   approval per §3.
3. **Roll back only against a known anchor.** The evidence row's
   previously-deployed field names exactly what to restore. When a writer's
   resulting state or that anchor is unknown or unverifiable, hold the
   rollback — do not flip back blind. Rebuild-and-redeploy and roll-forward
   are separately approved options in that situation (per rule 2 and §3),
   never the automatic response to a missing anchor.
4. **Complete or revert exactly the steps that ran.** Never re-run the whole
   deployment blindly: identify which steps completed from the targets' own
   probes, then finish or undo those and nothing else. Data steps are often
   forward-only — their recovery plan is written before the data step runs,
   not improvised after.
5. **After any partial, trust nothing carried over.** The next attempt
   re-probes everything and re-derives the delta from scratch.

## 8. Resolve from local policy before executing

This file deliberately fixes none of the values below. Before running any
sequence, fill this checklist from the repo's own policy; a question with no
answer stops the sequence.

| Question | Resolve from |
|---|---|
| Branch and line names (integration, pre-production, production, maintenance) | repo policy / house release docs |
| Version and package numbering per line | repo policy (tag formats: `references/release-pipeline.md`) |
| Approval owner and evidence per target | repo policy / change-management process |
| Deployment commands and tooling per target | repo policy / deployment docs |
| Prerequisite checks per target (schema state, configuration, contract peers) | the app's own documentation |
| Serialization mechanism (queue, lock, or human ordering) | repo policy |
| Maintenance lines in support, and their windows | repo support policy |

The plan skeletons below use placeholders only — `<target-1>`,
`<target-2>`, `<final-target>`, `<evidence>`, `<version-probe>` — so they
read the same in any repository; what the targets are, how many there are,
and their order all resolve from the checklist above.

## 9. Plan skeletons

### 9.1 Single-repo application

1. Select the candidate: choose the commit, build once, record `<evidence>`
   (SHA + artifact digest).
2. Probe each target's observed state and prerequisites; write the delta
   against the selection.
3. For each target in the order local policy defines — `<target-1>`,
   `<target-2>`, … `<final-target>` — obtain that target's approval; deploy
   the **same** `<evidence>`; probe `<version-probe>` and prerequisites on
   the target; append the evidence row. What the targets are, how many
   there are, and their order all resolve from the §8 checklist; this
   skeleton imposes no layout of its own.
4. Any probe mismatch → stop; §7 governs from there.
5. Close the sequence: every target's observed state equals the selection, or
   the deviation is recorded with its own decision.

### 9.2 Multi-repo release with a data step

1. Select one candidate per repo, each with its own `<evidence>`; the data
   step (schema or data migration) is its own candidate with its own row.
2. Order the steps so no running component ever reads a state it does not
   understand: widen first (schema changes that old and new code both
   tolerate), then code repos in the direction the dependency map gives
   (contract owner before its dependents), then the data migration once both
   code generations tolerate it, then narrow last (drop backward
   compatibility only when nothing old remains deployed).
3. Per step: target-specific approval, deploy, probe, evidence row — the data
   step additionally records its forward-only/rollback note **before** it
   runs.
4. A failure anywhere stops the sequence at that step; §7 applies with the
   evidence rows as the recovery map.
5. Close the sequence as in 9.1, per repo.

## Prior art

- [Next.js support policy](https://nextjs.org/support-policy) — version lines and what users on older lines can expect
- [Kubernetes patch release and cherry-pick policy](https://kubernetes.io/releases/patch-releases/#cherry-picks) — maintenance-line backports as independent, reviewed candidates

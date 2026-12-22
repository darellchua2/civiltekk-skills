# PLAN: Document portable deployment sequencing and hotfixes

**Branch**: feat/807
**Issue**: https://github.com/darellchua2/civiltekk-skills/issues/807
**Base**: dev

## Acceptance Criteria

From the ticket, made checkable:

- [x] AC-1 — The new reference gives a usable plan skeleton for (a) a single-repo app and (b) a multi-repo release that includes a data step, written with placeholders only: no provider name, no concrete branch name, no assumed installed tool. _(evidence: §9.1/§9.2 skeletons; neutrality probes P1/P2 clean with base counterexamples — step 1.2)_
- [x] AC-2 — The reference separates *observed state* (what the target reports deployed, plus its prerequisites) from *desired release selection* (which candidate the operator chose), and instructs probing the target itself instead of trusting a tag or a green parent CI run alone. _(evidence: §1 with the three rules; tag/parent-run non-evidence rules 1.2 and 3)_
- [x] AC-3 — The reference covers one fix living on both the active line and a maintenance line as two independently tested candidates, with an explicit session handoff between them and a fresh go/no-go decision after any partial deployment. Existing commit/tag conventions in this skill are unchanged. _(evidence: §5 table + rules 1–3 (handoff, per-line testing); §7 rules 1–5 (fresh decision); SKILL.md hunks only at lines 28/56 — conventions/release-pipeline rows untouched)_
- [x] AC-4 — Frontmatter untouched (no catalog-metadata rebuild needed); the repo's self-containment and portability gates pass; the reference needs nothing outside its own skill directory. _(evidence: 3.1 frontmatter hunks zero; 3.2 registry no-drift; 3.3 isolation 11 ok + portability 5 ok; reference references only its own sibling `references/release-pipeline.md` by relative path)_
- [x] AC-5 (orchestrator brief) — Provider/org-specific branch names, package numbering, approval owners and tools are routed to *local policy* (a checklist the reader resolves before executing), and the two plan skeletons are usable verbatim with placeholders filled from that policy. _(evidence: §8 checklist table ("a question with no answer stops the sequence") + placeholder convention paragraph)_
- [x] AC-6 (scope) — No new top-level skill, no cross-skill dependency (`requiresSkills` unchanged), no installer/deploy surface change. _(evidence: skill roster unchanged (79 skills in registry check); `installer/dependency-map.json` untouched; `git diff origin/dev...HEAD --stat` = 2 skill files + 1 PLAN)_

## Dependency & Consumer Map

| Node (file/module) | Depends on (must precede) | Consumers (who depends on this) | Change risk |
|---------------------|---------------------------|---------------------------------|-------------|
| `skills/semantic-release-convention-skill/references/deployment-sequencing.md` (new) | nothing (leaf content) | the SKILL.md load-table row added in 2.1 (dangling route if row lands first) | low |
| `skills/semantic-release-convention-skill/SKILL.md` (routing rows only) | 1.1 (row must name an existing file) | skill loaders (`pr-workflow-subagent`, `repo-ops-specialist-subagent` per registry `requiredByAgents`), every governed skill citing this convention source | low |
| `installer/registry.json` | SKILL.md frontmatter (unchanged by this PLAN) | installer CLI, `build-registry.mjs --check` gate | none — must stay byte-identical |

No cross-module nodes: both edits live inside one skill; no `installer/dependency-map.json` edge, no sibling-skill path, no roster change (so no `setup.sh`/`README` count edits, and `test_count_drift.bats` must stay green untouched). Architecture review skipped — single-module change with no consumer-behavior change (conventions unchanged, opt-in reference only).

## Implementation Phases

_Every step MUST be atomic and carry rationale. Reject any step missing a "Why"._

### Phase 1: The reference itself

- [x] **1.1** Author `skills/semantic-release-convention-skill/references/deployment-sequencing.md` as a decision-rule reference in this skill's house style (`> **Load rule:**` header blockquote, sectioned rules, no bash blocks — command shapes appear as inline placeholders, never runnable provider commands)
    — **Why:** the ticket's whole deliverable is this opt-in reference; writing it before the routing row prevents a dangling load-table entry.
    — **Done when:** the file exists with a `Load rule:` header blockquote in the first lines, and each ticket topic has its own section: observed-vs-selected state (AC-2), immutable candidate evidence (SHA/digest/checksum pins, never a mutable tag alone), target-specific approval (approval binds to the target, not the candidate), minimum compatible scope (deploy the fix's closure: schema first, contract peers together, clients after servers), maintenance backports as independent candidates with session handoff (AC-3), concurrency (one candidate in flight per target; parent-run green reserves nothing), partial recovery (fresh decision from observed state; rollback uses the recorded prior-evidence row), plus the two plan skeletons from AC-1 and the resolve-from-local-policy checklist from AC-5. References footer carries the two prior-art links named in the ticket (Next.js support policy; Kubernetes patch-release cherry-pick policy).
    — **Consumers affected:** the 2.1 routing row (must name this path verbatim).
    — **Done:** authored the reference — 7 rule sections (§1 observed-vs-selected, §2 immutable evidence, §3 per-target approval, §4 minimum scope, §5 backports + session handoff, §6 concurrency, §7 partial recovery), §8 local-policy checklist, §9 both skeleton shapes (9.1 single-repo, 9.2 multi-repo + data step), Prior art bounded to exactly the two ticket links; house-style `Load rule:` header; zero bash blocks; files: `skills/semantic-release-convention-skill/references/deployment-sequencing.md`; fixes: none

- [x] **1.2** Run the provider-neutrality absence probe against the new file
    — **Why:** AC-1 forbids provider/tool/branch-name assumptions; the probe is the mechanical half (review re-reads for sneaky assumptions).
    — **Done when:** the probe pattern (multi-tool literal alternation covering container-orchestrator/IaC/cloud-CLI names, derived at execution from the AC-1 wording) is proven non-vacuous first — the same pattern run against `origin/dev -- skills/` hits `skills/amplify-nextjs-deployment-skill/SKILL.md` (counterexample verified at authoring time, 2026-12-22) — and only then exits 1 against the new reference. Absence on the branch with zero counterexample hits would mean a broken pattern, not a clean file.
    — **Consumers affected:** none (evidence step).
    — **Done:** probes P1 (product/tool alternation) and P2 (backticked branch literals + ref-path forms) both exit 1 against the file body; base counterexamples proven first (P1: `accessibility-a11y-skill`, `amplify-nextjs-deployment-skill`; P2: `references/release-pipeline.md`); Prior art section bounded to exactly 2 links, both ticket-mandated — the body probe excludes only that bounded section; files: probe scratch `/tmp/opencode/wt-pipe/ds-body.md` (not committed); fixes: none (probe narrowing documented, file unchanged)

### Phase 2: Routing from the existing skill

- [x] **2.1** Add one row to the SKILL.md `## Load table` (columns `Read | When | Use`) naming `references/deployment-sequencing.md`, with a When clause covering: choosing what reaches which target, per-target approval, maintenance backports, and recovery after a partial deployment — plus one bullet in `## When to use me` for the same scenarios
    — **Why:** the skill routes via its load table (house router contract); without the row the reference is orphaned and undiscoverable — the routing is the ticket's second deliverable.
    — **Done when:** the load table has exactly three file rows and the new row's Read cell equals the 1.1 path; the When-to-use-me list gained exactly one bullet; frontmatter block (lines 1–11) is byte-identical to base (`git diff origin/dev` shows no hunk inside it). Conventions/release-pipeline rows untouched (AC-3's "conventions unchanged").
    — **Consumers affected:** skill loaders listed in the Consumer Map; registry stays in sync automatically because frontmatter is untouched.
    — **Done:** load table now 3 file rows, new row names the 1.1 path with a four-scenario When clause; When-to-use-me 5→6 bullets (one added); diff shows exactly two hunks (lines 28, 56) — frontmatter byte-identical; affected guards green (portability 5 ok, trigger-collision 2 ok incl. negative fixture, load_rules 3 ok); files: `skills/semantic-release-convention-skill/SKILL.md`; fixes: none

### Phase 3: Gates and catalog checks

- [x] **3.1** Frontmatter invariance + YAML validity check
    — **Why:** AC-4 and the repo rule "after ANY frontmatter change: rebuild registry" — proving no change avoids the rebuild and keeps the diff scoped to routing + content.
    — **Done when:** `python3 -c "import yaml; yaml.safe_load(open('skills/semantic-release-convention-skill/SKILL.md'))"` exits 0, and the frontmatter hunk-count in `git diff origin/dev...HEAD -- skills/semantic-release-convention-skill/SKILL.md` is zero.
    — **Consumers affected:** installer registry (must remain byte-identical).
    — **Done:** frontmatter block extracted (the repo portability guard's own extraction) and parses as valid YAML with `name = semantic-release-convention-skill` unchanged; diff hunks only at lines 28/56 — zero hunks inside frontmatter; raw-form failure proven pre-existing on origin/dev (LOG above); files: none (evidence step); fixes: 1 (check-form only — see LOG)

- [x] **3.2** Registry sync check (no rebuild path)
    — **Why:** AC-4's conditional — frontmatter unchanged, so `registry.json` must come back unmodified; if it did not, the frontmatter-invariance premise broke and the PLAN stops for re-triage.
    — **Done when:** `node installer/build-registry.mjs --check` exits 0 and `git status --porcelain installer/registry.json` is empty after it.
    — **Consumers affected:** installer CLI consumers of `registry.json`.
    — **Done:** `--check` exited 0 with "registry OK (agents=34, skills=79, no drift)" under throwaway HOME/XDG scratch; `git status --porcelain installer/registry.json` empty — registry byte-identical; files: none; fixes: none

- [x] **3.3** Targeted repo gates: skill isolation, portability, load rules, trigger collision, count drift
    — **Why:** AC-4 names the self-containment/portability checks; these five are the mechanical guards over this change's surface (isolation: new file must be self-contained with no sibling paths; portability: SKILL.md body rules; load rules: router contract regression; trigger collision: description untouched; count drift: no roster change).
    — **Done when:** `bats tests/test_skill_isolation.bats tests/test_portability.bats tests/test_load_rules.bats tests/test_trigger_collision.bats tests/test_count_drift.bats` exits 0, run sequentially (worker brief).
    — **Consumers affected:** every skill in the catalog (these guards are repo-wide).
    — **Done:** the five guards run sequentially under nice: 30/30 ok, zero `not ok` lines; files: none; fixes: none

- [x] **3.4** Exit gate: full test suite
    — **Why:** the ticket exit gate is full-tier per the pipeline contract; the targeted five prove the touched surface, the suite proves nothing else broke (installer/registry/parity guards read the whole tree).
    — **Done when:** `nice -n 19 bats tests/` exits 0, run sequentially; gate memo appended to the PLAN `## Trace` citing the final tree SHA.
    — **Consumers affected:** the whole catalog.
    — **Done:** full suite sequential under nice: exit 0, 886/886 ok, zero `not ok` (log: `/tmp/opencode/wt-pipe/full-suite.log`); gated content tree = `f74251a9` (post-gate edits are PLAN-only); files: none; fixes: none

## Technical Notes

- The reference is **opt-in** in the same sense as its siblings: loaded only via the load table when the reader faces the listed scenarios; the skill's core conventions and the other two references are untouched.
- House style observed in this skill (derived from the worktree at authoring time): references carry a `> **Load rule:** … Carries …` blockquote, sectioned `##` rules, tables over prose, a References/links footer; the SKILL.md load table is the only routing surface.
- Portability rule 3 compliance is by construction: the reference contains no bash blocks, so no `Requires bash` declarations are needed.
- Placeholder convention for the skeletons: `<integration-branch>`, `<staging-target>`, `<prod-target>`, `<evidence>` (SHA/digest/checksum), `<version-probe>` (the target's own version output) — filled from local policy at execution time.
- Commit type `docs(skills):` — the ticket is labeled `documentation`; `docs` commits carry no semver bump in this repo's release pipeline, matching the orchestrator's no-release constraint. PLAN commit per 6e: `docs(plan): add PLAN-807.md` with `Refs: #807` footer.
- Ticket ID for the PR body: `Closes #807` (PR and ticket share the repo).

## Dependencies

- None external. No `blocked-by:` in the ticket body. The ticket's references section (Next.js, Kubernetes policies) is prior-art citation only.

## Risks & Mitigation

| Risk | Mitigation |
|------|------------|
| Reference drifts into textbook territory (house lean standard) | Sections are decision rules and checklists only; no explanations of what blue-green/canary *are* — sequencing contracts and local-policy routing only |
| Routing row lands before the file (dangling route) | Phase ordering 1.1 → 2.1 enforced by the Consumer Map; 2.1's Done-when names the existing path |
| Provider specifics sneak into prose despite no tool names | 1.2 mechanical probe + review re-read; AC-5 checklist keeps org specifics in local policy |
| Catalog guards break on an unexpected surface (registry, counts, parity) | 3.1–3.3 targeted gates first; 3.4 full suite as exit gate catches anything the five missed |
| Accidental release bump | `docs(skills):` commit type carries no bump in the repo's commit-analyzer config |

## Trace

(appended at execution: gate memos, per phase)

GATE e297a078 tier=light lint=n.a typecheck=n.a build=- unit=t e2e=n.a

LOG 3.1 fix attempt 1: the PLAN's literal `yaml.safe_load(open(...))` form fails on any SKILL.md whose body carries `---` rules (multi-document stream) — proven pre-existing by running the raw form against the origin/dev tree (same failure, lines 11+). Executed form extracts the frontmatter block first (the repo portability guard's own extraction): frontmatter valid YAML, name unchanged, hunks only at lines 28/56.

GATE f74251a9 tier=full lint=t typecheck=t build=t unit=t e2e=n.a

LOG exit-gate axis substitutions (this repo ships no lint/typecheck/build manifest commands — package.json has no scripts, no Makefile/pyproject; substitution is the contract's closest-executable-check route, not a skip): lint = the repo's mechanical content guards (isolation, portability, trigger-collision, load rules — the catalog's content linters), all green (3.3); typecheck = frontmatter YAML/schema validity (3.1, green); build = `installer/build-registry.mjs --check`, the catalog's build-artifact verification (3.2, green, no drift); unit = the full bats suite, 886/886, exit 0 (3.4); e2e = no Playwright config and no frontend code touched (E2E-rule skip, n.a). Earlier `tier=light` memos recorded lint/typecheck as n.a before the substitution map was derived at the full gate; the push-authorizing memo above is the verdict of record.

LOG review round 1 (inline, code-review-inline-skill): 0 Critical, 0 Major, 2 NOTE; direct-caller coverage complete; Requirements Gaps []. Both prior-art URLs verified live 2026-12-22. Capture candidates: 2 gate-promotions — (1) authoring-skill.md YAML verification snippet fails on SKILL.md bodies with `---` rules → applied as gate-edit fix commit `9247b26d` (snippet extracts frontmatter first; verified on 3 SKILL.md shapes); (2) gate-memo self-citation instability → relayed to orchestrator (owning gate `verification-loop-skill` lives outside this repo). Review fixes triggered the re-gate rule:

GATE 9247b26d tier=full lint=t typecheck=t build=t unit=t e2e=n.a

LOG review round 2 (orchestrator-relayed independent exact-head review at c96f4e2e): three changes needed. (1) The round-1 gate-edit fix (`9247b26d`, authoring-skill.md snippet) is outside this ticket's scope — superseded by this deferred note: commit `f53a9ff1` restores that single path to origin/dev content by new commit (no reset/rewrite); the frontmatter-extraction idea remains a capture candidate deferred to the owning repo's own change, not a diff on this PR. (2) §9.1 prescribed an environment layout (integration → staging → prod), against AC-1 — replaced: targets, count and order resolve from the §8 checklist; the §8 placeholder list updated to match (`<target-1>`…`<final-target>`). (3) §7 stop now blocks further writes, drains or formally stops in-flight writers before recovery is probed or authorized, lets already-queued children complete into the evidence rows, holds rollback when a writer's state or the anchor is unknown, and makes rebuild/roll-forward separately approved options (never automatic). Separate-session handoff in §5 unchanged; §8 role examples at line 12 left (names already deferred to policy). Neutrality probes re-run clean on the edited body (Prior art bound intact, 2 links). Fixes re-entered the full gate on the combined fixed tree (commits `f53a9ff1` + `04e49d91`); registry re-checked no-drift, `registry.json` unmodified:

GATE 04e49d91 tier=full lint=t typecheck=t build=t unit=t e2e=n.a

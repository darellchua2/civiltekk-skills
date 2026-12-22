# Decisions

Decisions with a why, newest first. Capture rule: `civiltekk-memory-skill`.

## A ticket's proposed solution yields to its AC when §-anchors are at risk
Created: 2026-12-22
**Context:** Ticket #809's proposed solution told the executor to move ticketing-skill's remaining inline mechanics into `references/`. PLAN-809's re-validation found the overage was 238 chars and the §Lifecycle ops are §-anchor-consumed (worktree-pipeline phases 2-5/10 plus four skills), so moving them dangles anchors to save one reworded sentence.
**Decision:** Trim-only met the ≤12000 AC with byte-identical headings; the proposed-solution detail is advisory, the Acceptance Criteria govern. Recorded so the precedent is grep-able: PLAN-809 §3.1 Why, applied and verified by the Step-9 review.
**Consequences:** Executors may deviate from a proposed solution's HOW when the AC is met and the deviation protects a frozen interface, citing the AC as authority in the PLAN. The §-anchor consumer map (§6d item 9) is what makes the risk visible before the deviation.
**Supersedes:** none.

## Sweep tests/ for grep pins before any prose trim, not just before section moves
Created: 2026-12-22
**Context:** Second consecutive routerize with a consumer-sweep miss (#808 dropped an unpinned section; #809's sweep missed `tests/test_issue_template_byte_identity.bats:21-36`, which pins 10 prose label substrings in ticketing-skill's Field-spec block). Heading freezes protect §-anchors but not prose pins; the 2026-12-22 section-inventory rule covers the content side, not the consumer side.
**Decision:** The routerize/trim sweep adds `grep -rn "SKILL.md" tests/` (and the agents/ §-anchor grep already in §6d item 9) for the target skill; every hit is classified pin-vs-pointer and frozen or re-pointed before prose edits. Applied in #809: the 10 labels became frozen prose in PLAN-809 §3.1.
**Consequences:** Prose trims can no longer red a form-identity suite after the fact. Promotion home: `civiltekk-skills-assistant/references/generalize.md` detector 6, together with the heading-pin rule below — both promotion conditions are now met (second proof: the #809 sweep, Step-9-verified); promotion lands with the next generalize.md touch, tracked in PR #810's follow-up notes.
**Supersedes:** none.

## Routerization compressions need a section-inventory diff, not just phrase pins
Created: 2026-12-22
**Context:** The worktree-pipeline-skill routerize (#808) dropped the monolith's Guarantees section while its commit body, the PLAN's ticked AC and the 22-phrase pin sweep all claimed it router-resident. Phrase pins protect pinned content only, so an unpinned section vanished while the suite stayed green; Step-9 review caught it and the section was restored same-run with one pin per restored bullet.
**Decision:** Before any routerize/compress pass, diff the old body's `^##` headings against their new homes and pin every surviving resident section with at least one grep. Applied to the #809 sweep's routerizations; the sweep's Step-9 verification (2026-12-22) is the second proof — promotion into `civiltekk-skills-assistant/references/generalize.md` detector 6 is pending its next touch (tracked with the prose-trim sweep entry above).
**Consequences:** Router-resident claims are grep-verifiable, so a compression pass cannot green-wash a dropped section. The review's two sibling lessons were promoted into the owning gate directly (`references/phases/6-plan-authoring.md` §6d items 8-9: decision rules executed at authoring time; pointer-only consumer sweep with frozen step numbers).
**Supersedes:** none.

## The pipeline command's agent pin retires with the command; the preview keeps the plan pin
Created: 2026-12-09
**Context:** The `/run-worktree-pipeline` command pinned `agent: "build"` because a mutating pipeline invoked from Plan mode blocks at its first mutating step (legacy LEARNINGS entry `commands-pin-agent-per-execution-mode.md`, 2026-09-28). Epic betekk/canvastekk-tracker#4462 unifies invocation on the `worktree-pipeline-skill` trigger and deletes the command (darellchua2/civiltekk-skills#774).
**Decision:** The pipeline-command half of the pin rule retires with the command; `/worktree-pipeline-preview` keeps its `agent: "plan"` pin (read-only surface). Natural-language invocation now reaches the skill from any mode — accepted: a Plan-mode run stops at the first mutating step.
**Consequences:** No command-key guard exists for the pipeline entry point; the trigger-resolution check in the unification installer wave (betekk/canvastekk-tracker#4466) is the verification. The legacy LEARNINGS file is superseded-in-part and left unedited.
**Supersedes:** (in part) `LEARNINGS/decisions/commands-pin-agent-per-execution-mode.md` — legacy file left unedited.

## update hashes and copies only what an npx tree can hold
Created: 2026-12-06
**Context:** `npm pack` never ships `.gitignore` or `.npmignore`, at any depth, so the npx copy of the catalog is thinner than a checkout. `cad-viewer-skill` holds the only nested one. `update` hashed its whole source tree and mirrored it over the installed copy. The documented npx `update` therefore reported an unchanged skill as changed, deleted the skill's ignore file and its `.skill-source.json`, and the verdict flipped with the source. Every re-copy deleted the stamp, from a checkout too (#757).
**Decision:** A skill's content hash skips the two never-packed names (`NPM_NEVER_PACKS`), and a re-copy keeps the stamp and those files when its source supplies none. The source kind is never detected: one content, one hash, whichever tree it is read from. `tests/test_update_npm_tarball.bats` packs the repo and fails first if npm ever drops another file class.
**Consequences:** A skill that holds a nested ignore file reports `updated 1` once after this change, because existing manifests store the old hash, then stays unchanged. The stamp is carried as written at `add`, so its `files` list can lag after an update; nothing reads that list. A nested ignore file removed upstream lingers in installed copies; it is inert there. A new never-packed name goes into `NPM_NEVER_PACKS` and the parity case in the same commit.
**Supersedes:** none.

## Lean profile closure has two layers
Created: 2026-12-06
**Context:** The lean profile is deny-all-first: a skill it omits is refused even when a skill it allows needs it, so shipped allow rules alone do not make a workflow runnable.
**Decision:** Closure has two layers. Lean is closed under `requiresSkills` (the closure guard in `tests/skill_profiles.bats`), and skills a lean skill names without an edge, such as the soft route `architecture-review-skill` for `worktree-pipeline-skill`, are pinned by name in their family's contract test (`tests/test_v2_pipeline_contract.bats`).
**Consequences:** An edge whose target is outside lean fails the closure guard: add the target to lean and its count literals in the same commit. A soft route dropped from lean fails the family pin. Follow-ups go to #736: the named-load audit, and the `responsive-audit-inline-skill` → `playwright-responsive-audit-skill` and `civiltekk-pr-workflow-skill` → `semantic-release-convention-skill` citations. Ref #752.
**Supersedes:** none.

## Handoff pairs are derived from the guard's var block
Created: 2026-12-06
**Context:** Both guards (the isolation scan and the map==guard pin) enumerated the `HANDOFF<n>` pairs by hand, so a pair could be declared but unwired, and the two resolved a malformed var block differently.
**Decision:** Both guards derive every `HANDOFF<n>` pair from the var block of `tests/test_skill_isolation.bats` with the same strict rules, carried as one byte-identical parser block: one owner per pair, one pair per owner; a duplicated number, a half-defined pair, an OWNER naming ≠1 skill, a shared owner or a non-strict `HANDOFF` line fails the guard. Positional argv enumeration and multi-owner pairs are retired.
**Consequences:** A new handoff is a new numbered pair plus its map entry in the same commit. A malformed var block fails both guards with its reason.
**Supersedes:** `LEARNINGS/anti-patterns/handoff-renumber-positional-contract.md` and the multi-owner recommendation in `LEARNINGS/decisions/preset-closure-over-new-requireskills-handoffs.md` (legacy files, left unedited).
**Residual:** The per-family tests grep a pair by number (`tests/test_code_review_inline_skill.bats`, `tests/test_requirements_inline_skill.bats`), so pairs are appended, never renumbered.

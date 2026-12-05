# Decisions

Decisions with a why, newest first. Capture rule: `civiltekk-memory-skill`.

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

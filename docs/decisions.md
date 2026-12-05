# Decisions

Decisions with a why, newest first. Capture rule: `civiltekk-memory-skill`.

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

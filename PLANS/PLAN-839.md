# PLAN: Document project-scoped CivilTekk skill refreshes

**Branch**: feat/839
**Issue**: https://github.com/darellchua2/civiltekk-skills/issues/839
**Base**: dev

## Acceptance Criteria
- [ ] The maintain route identifies `update`/`update --prune` as user-scope and provides a reproducible project dry run and verification procedure.
- [ ] Project guidance covers local edits, retired names and replacements, and protects project instructions, provider settings, and other catalogs’ entries.
- [ ] A fixture or isolated checkout proves the documented project dry run selects the intended project, changes no files, and leaves the user scope alone.

## Dependency & Consumer Map

| File | Depends on | Consumers | Risk |
|---|---|---|---|
| `skills/civiltekk-skills-assistant/references/routes/catalog/maintain.md` | `installer/init.mjs` | Catalog maintainers | Wrong scope |
| `tests/test_init_add_multi.bats` | Project `add` | CI | Fixture drift |

## Implementation Phases

### Phase 1: Project refresh
- [ ] **1.1** Document scope and exact-tag preview, apply and review.
    — **Why:** `update` reads the user manifest and preview skips ref resolution.
    — **Done when:** the example runs from a clean release checkout and the route covers the first two criteria.
    — **Consumers affected:** catalog maintainers.
- [ ] **1.2** Exercise project preview with a dependency and isolated home.
    — **Why:** a successful exit alone cannot establish destination or absence of writes.
    — **Done when:** JSON identifies the project and selection, both trees compare equal, and apply changes project content.
    — **Consumers affected:** installer CI.

## Risks & Mitigation

Use temporary fixtures only. Compare skill contents to the tag because a sidecar alone cannot detect stale files.

# PLAN: One-skill project setup and catalog advisor

**Branch**: feat/803
**Issue**: https://github.com/darellchua2/civiltekk-skills/issues/803
**Base**: dev

## Acceptance Criteria

- [ ] The Quick Start installs exactly one project-local skill and no custom subagents. The README links to exact skill IDs for direct installs.
- [ ] The assistant recommends zero to three skills with reasons. Usage history is project-scoped and opt-in.
- [ ] The optional ranking worker returns candidates only. Unavailable workers, timeouts, or invalid results fall back inline.
- [ ] Recommendations write nothing. Installing requires approval of a preview that shows dependencies and destination, and preserves existing project configuration.
- [ ] Verify the released bootstrap and discovery flow in OpenCode v2, Pi, and Antigravity.

## Dependency & Consumer Map

| Node (file/module) | Depends on (must precede) | Consumers (who depends on this) | Change risk |
|---|---|---|---|
| `skills/civiltekk-skills-assistant/scripts/rank-skills.mjs` | Confirmed Pi and Antigravity headless CLI flags | Catalog find route, packaged standalone skill | High: provider and subprocess boundary |
| `tests/test_skill_advisor.bats` | Worker contract and existing project install entry point | Release PR test job | Medium: verify the same files users install |
| `skills/civiltekk-skills-assistant/SKILL.md` and `references/routes/catalog{.md,/find.md}` | Existing catalog and install route; optional ranker | Existing explicit catalog, MCP and maintenance routes; new project recommendation callers | Medium: trigger precedence and write consent |
| `installer/registry.json` | Assistant frontmatter | CLI catalog, catalog site, release registry guard | Low: regenerated data |
| `README.md` | Verified bootstrap and routes | New users, direct installs, full-deploy and preset users | Medium: old anchors and exact IDs |

## Implementation Phases

### Phase 1: Ranking worker

- [ ] **1.1** Implement the optional one-shot CLI ranker inside the assistant skill.
    — **Why:** Pi and Antigravity can return a short list without inheriting the main session or gaining installer authority.
    — **Done when:** A configured Pi or Antigravity command can rank only supplied IDs; malformed, unavailable, or timed-out workers return a clear inline-fallback signal.
    — **Consumers affected:** The assistant's recommendation route and isolated npx skill installs.
- [ ] **1.2** Exercise the worker contract and the standalone project bootstrap with executable tests.
    — **Why:** Guard output validation, subprocess permissions, and files that must ship inside the one installed skill.
    — **Done when:** `bats tests/test_skill_advisor.bats` passes, with failure before the change demonstrated by a missing worker and with fake CLI timeout, unlisted ID, and valid-output cases.
    — **Consumers affected:** Release test job and consumers of the packaged assistant.

### Phase 2: Discovery and documentation

- [ ] **2.1** Route project recommendations through the existing catalog find and install flows.
    — **Why:** One installed assistant must support both answer-only discovery and approved project additions without breaking its other routes.
    — **Done when:** Recommendation and explicit install routes are distinct, project history is opt-in, no-match is valid, the existing install dry-run supplies authoritative scope and dependencies, and the registry guard passes after regeneration.
    — **Consumers affected:** Skill loader, catalog CLI and site, existing assistant callers.
- [ ] **2.2** Lead README readers to one project-local assistant and a direct-install catalog.
    — **Why:** First-time readers should not have to choose a global setup path to discover useful skills.
    — **Done when:** The first Quick Start previews a single project skill; every current skill is findable by exact ID and source link; preset and full deploy instructions remain reachable.
    — **Consumers affected:** New users, existing deploy users and direct installers.
- [ ] **2.3** Verify the package and harness discovery.
    — **Why:** A source checkout can work while the installed skill, project scope, or a harness's native lookup fails.
    — **Done when:** The full repo gate passes; fresh-project preview/copy evidence covers the released one-skill bootstrap and verifies the release candidate files and discovery entry points for OpenCode v2, Pi, and Antigravity, with unavailable runtime evidence called out explicitly.
    — **Consumers affected:** Release and cross-harness consumers.

## Technical Notes

The parent selects a shortlist from repo metadata and reads bodies only to resolve ambiguity. It validates candidates and owns the existing dry-run/confirm/write boundary. Do not send transcripts, credentials, or raw repo files to a ranking worker. History, when explicitly requested, is scoped to the current project and counts per distinct session; absence of evidence is not popularity. A CLI worker takes explicitly selected model and summarized input, runs from a scratch directory rather than the project, and falls back without changing providers.

## Dependencies

- Existing `--list skills`, `add --project`, stable release routing and installed skill discovery.
- Optional: an approved, configured fast model and supported local CLI. Neither is a bootstrap dependency.
- A new public release is a separate maintainer action under the repo's release workflow.

## Risks & Mitigation

- Extra install scope: exercise real installer preview and copy with a scratch workspace and HOME; keep existing config protection and permission diagnostics.
- Child access or external model drift: disable tools where supported, enforce Antigravity deny settings, isolate the working directory, bound execution and reject unknown results. If unavailable, use inline ranking.
- Existing deployment and authoring callers: preserve commands, option scope and routes, and run existing registry, isolation and installer guards.

## Trace

LOG Baseline: existing project bootstrap previews one assistant; the ranking worker and its contract tests are absent on origin/dev.

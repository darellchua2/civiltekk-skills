# PLAN: Design tokens, app architecture and test-scope guides

**Branch**: feat/743
**Issue**: https://github.com/darellchua2/civiltekk-skills/issues/743
**Base**: dev

## Acceptance Criteria
- [x] `design-token-system-skill` passes the frontmatter contract (`name` = directory, `license: Apache-2.0`) and `tests/test_skill_isolation.bats`
- [x] Contrast helper ships with a unit check (white on black = 21:1; a colour on itself = 1:1; alpha compositing case)
- [x] `civiltekk-nextjs-skill` gains the `app-architecture` route; existing routes unchanged; routes table and description updated
- [x] `civiltekk-test-generation-skill` gains the scope section; existing content unchanged
- [x] No organisation-specific names, paths or links in the content added to any of the three skills (staged-diff grep on added lines is empty)
- [x] `node installer/build-registry.mjs` regenerated (CI drift guard green); `npx … list` shows the new skill
- [ ] Release tagged (`VERSION`, `CHANGELOG.md`); `list` shows the new version — owner act after merge, see §Dependencies

## Dependency & Consumer Map

| Node (file/module) | Depends on (must precede) | Consumers (who depends on this) | Change risk |
|---------------------|---------------------------|---------------------------------|-------------|
| `skills/design-token-system-skill/scripts/oklch-contrast.ts` (new) | — | `scripts/oklch-contrast.test.ts`, `templates/theme-contrast.test.ts` (import the helper) | medium (colour maths; pinned by the unit check) |
| `skills/design-token-system-skill/{SKILL.md,templates/*}` (new) | helper (1.1) | `installer/registry.json`, `deploy/opencode.json` allow rule, `deploy/skill-profiles.json` lean entry, README catalog row, bats guard | low (additive) |
| `skills/civiltekk-nextjs-skill/SKILL.md` (description, route table) | — | `installer/registry.json` (folded description; CI drift guard), `agents/nextjs-specialist-subagent.md`, `installer/presets/pack-frontend.json` | low (additive route; the four existing route files byte-identical) |
| `skills/civiltekk-nextjs-skill/{references/app-architecture.md,templates/*}` (new) | SKILL.md side-file row (2.3) | readers of route `app-architecture` | low |
| `skills/civiltekk-test-generation-skill/references/nextjs.md` | — | `agents/testing-subagent.md` (loads the skill) | low (pure insertion) |
| `installer/registry.json` (regenerated) | every frontmatter change | `installer/init.mjs` (`--list`, resolver, TUI), README category counts, `node installer/build-registry.mjs --check` (CI) | medium if stale — regenerated in the same commit as each frontmatter change |
| `deploy/opencode.json` + `deploy/skill-profiles.json` + `tests/skill_profiles.bats` | new skill dir on disk | `deploy/setup.sh` skill-profile application, `tests/skill_profiles.bats` (lean count literal, lean ⊆ allows) | medium — allow rule and literal bump ride the same commit as the skill |
| `README.md` (six count literals, two category rows) | disk counts, lean array length | `tests/test_count_drift.bats`, `tests/test_markitdown_skill.bats` | low |

Cross-module nodes exist (registry → installer + CI guard; allowlist/profile →
setup.sh + bats), so the Step 7 architecture review is selected. A `.tsx`
template also trips the frontend signal, so the UI/UX checklist runs on the
template code (most axes are N/A for docs).

## Implementation Phases

### Phase 1: `design-token-system-skill`
- [x] **1.1** Write `skills/design-token-system-skill/scripts/oklch-contrast.ts` — zero-dependency helper: OKLCH → sRGB (gamut flag + clamp), CSS colour parser (hex, `rgb()`, `hsl()`, `oklch()`), gamma-space alpha compositing, WCAG 2.2 relative luminance (0.04045 threshold), unrounded contrast ratio and floor check, plus a two-argument CLI for spot-checking a pair
    — **Why:** every other file in the skill imports this seam, so it must exist and be correct first
    — **Done when:** the module imports under Node's native type stripping with no dependencies, `node oklch-contrast.ts '#fff' '#000'` prints `21.00`, and 1.2 passes against it
    — **Consumers affected:** 1.2, 1.3
    — **Done:** helper written: OKLCH → sRGB (published reference pairs reproduce), parser for hex / rgb / hsl / oklch (legacy comma and slash alpha), gamma-space compositing, WCAG 2.2 luminance at the 0.04045 threshold, unrounded floors, order-independent CLI; files: skills/design-token-system-skill/scripts/oklch-contrast.ts; fixes: none
- [x] **1.2** Write `skills/design-token-system-skill/scripts/oklch-contrast.test.ts` (`node:test` + `node:assert/strict`) pinning white on black = 21:1, a colour on itself = 1:1, black at 50 % over white ≈ 3.98:1 (gamma-space compositing), published OKLCH → sRGB reference pairs (white, black, sRGB red), out-of-gamut clamping, and the unrounded floor check (4.499 fails a 4.5 floor)
    — **Why:** the ticket's "contrast helper ships with a unit check" criterion; CI reaches it through 1.7
    — **Done when:** `node --test skills/design-token-system-skill/scripts/` exits 0
    — **Consumers affected:** bats guard (1.7)
    — **Done:** 11 `node:test` cases green — 21:1, 1:1, 50 % black over white 3.98:1, published OKLCH pairs, out-of-gamut clamp, every notation, fail-closed list, unrounded floors; files: skills/design-token-system-skill/scripts/oklch-contrast.test.ts; fixes: the new parser test exposed legacy `rgba(r, g, b, a)` alpha, accepted since
- [x] **1.3** Write `skills/design-token-system-skill/templates/theme-contrast.test.ts` — Vitest template (node environment) that reads the theme blocks (`:root`, `.dark`) of a globals stylesheet, resolves `var()` chains, and checks a pair table (tone roles × floors) for every theme, failing closed on unresolved values
    — **Why:** replaces per-component contrast tests with one token-level test (the skill's enforcement half)
    — **Done when:** a scratch project with a fixture stylesheet passes on compliant tokens and fails naming the offending pair when one token drops below its floor
    — **Consumers affected:** consuming projects (template)
    — **Done:** verified on Vitest 5.1 in a scratch project: 74 contrast cases plus two project probes green; a failing fixture reports exactly the offending pair with its ratio; a missing file, a `var()` cycle and `color-mix()` all fail closed; files: skills/design-token-system-skill/templates/theme-contrast.test.ts; fixes: scratch run caught two defects — theme blocks now inherit the base block, and the block selector is read after preceding at-rules
- [x] **1.4** Write `skills/design-token-system-skill/templates/eslint-theme-rules.mjs` — flat-config fragment (factory) with three local rules: no hex colours, no arbitrary `text-[Npx]` / `z-[N]`, no `dark:` outside an allow-list; line directives disable with a reason
    — **Why:** lint is the second enforcement half; it bans the escapes the token model forbids
    — **Done when:** ESLint 9 on a fixture reports each banned pattern, passes token-based code, and honours the allow-list
    — **Consumers affected:** consuming projects (template)
    — **Done:** verified on ESLint 9.39 with typescript-eslint and the default parser: 8 expected reports, base layer, allow-list and disable directive honoured; files: skills/design-token-system-skill/templates/eslint-theme-rules.mjs; fixes: header moved to line comments (a `**/` glob closed the doc block) and template literals are matched across their chunks
- [x] **1.5** Write `skills/design-token-system-skill/SKILL.md` — frontmatter (`name` = directory, `license: Apache-2.0`, `category: Framework-Specific`), token tiers, tones × five roles × floors, one-hue rule, `cva` as the single variant source, text / z-index / radius / shadow / motion scales, side-files table, audit → adopt → guard workflow, audit commands (bash blocks carry the portability note), boundaries
    — **Why:** the method and model that route the three code files; must obey the lean standard and the portability + isolation contracts
    — **Done when:** the maintainer validation pass is clean (YAML parses, name = directory), `tests/test_portability.bats` and `tests/test_skill_isolation.bats` pass, and the description is ≤ 1024 chars
    — **Consumers affected:** registry (1.6), primary session (lean profile)
    — **Done:** 163 lines, description 326 chars / 49 words, category Framework-Specific; isolation and portability bats green; skeleton values re-checked against their own floors (6.65:1, 11.76:1); files: skills/design-token-system-skill/SKILL.md; fixes: none
- [x] **1.6** Register the skill on the catalog's five surfaces — run `node installer/build-registry.mjs`; add the `deploy/opencode.json` allow rule; add the `deploy/skill-profiles.json` lean entry and bump both `tests/skill_profiles.bats` literals (the key-count assertion and the applied-allows assertion) 50 → 51; update README (six count literals 79 → 80, primary-visible 50 → 51, Framework-Specific row 4 → 5)
    — **Why:** AGENTS.md sync rules and the CI drift guards; a lean entry without the allow rule fails `skill_profiles.bats`
    — **Done when:** `node installer/build-registry.mjs --check` exits 0 and the count + profile bats files pass
    — **Consumers affected:** installer `--list`, setup.sh profile application, README readers
    — **Done:** registry rebuilt (80 skills), allow rule, lean entry with both `skill_profiles.bats` literals 50 → 51, README six literals 79 → 80, primary-visible 50 → 51, Framework-Specific row 4 → 5; the pre-existing Code Quality row count (9, ten skills listed) corrected to 10 so the table sums to 80; files: installer/registry.json, deploy/opencode.json, deploy/skill-profiles.json, tests/skill_profiles.bats, README.md; fixes: none
- [x] **1.7** Add `tests/test_design_token_system_skill.bats` — frontmatter contract (name = directory, `license: Apache-2.0`), required sections, side files present, unit check through `node --test` (skipped when the local Node lacks type stripping)
    — **Why:** makes the ticket's frontmatter and unit-check criteria mechanical in CI (repo pattern: one bats file per skill)
    — **Done when:** `bats tests/test_design_token_system_skill.bats` passes
    — **Consumers affected:** bats suite
    — **Done:** 9/9 green — frontmatter contract read through the registry, required sections, five tone roles and both floors, side files, the helper's unit check through `node --test`, lint template `node --check` plus its rule ids, the template's fail-closed markers, the portability note on every bash block, lean entry plus allow rule; files: tests/test_design_token_system_skill.bats; fixes: none

### Phase 2: `app-architecture` route
- [x] **2.1** Write `skills/civiltekk-nextjs-skill/references/app-architecture.md` — responsibilities table, valid `"use client"` reasons, standard page → container shape, server actions as the API layer, `server-only`, state ladder, levels and import direction, folder-purpose template, rule of two, reuse-first decision tree, move protocol, dependency ladder and review rule
    — **Why:** the route's values file is the ticket's second deliverable
    — **Done when:** every API named matches the current Next.js 16.5 docs (params / searchParams as Promises, `useActionState`, `revalidatePath` / `refresh`, `proxy`, `server-only`) and the staged diff's added lines pass the public-content grep
    — **Consumers affected:** 2.2, 2.3
    — **Done:** `references/app-architecture.md` (178 lines): what runs where, valid `"use client"` reasons, the page → container split, server actions as the API layer, `server-only`, state ladder, levels, folder-purpose template, rule of two, reuse-first tree, move protocol, dependency ladder + review rule; every Next.js claim matched to the 16.5 docs fetched today; files: skills/civiltekk-nextjs-skill/references/app-architecture.md; fixes: none
- [x] **2.2** Write `skills/civiltekk-nextjs-skill/templates/page.tsx` and `templates/dependencies.md` — the page skeleton the route references and the per-dependency record
    — **Why:** one worked example for the non-obvious page → container split, and the record shape the review rule needs
    — **Done when:** `templates/page.tsx` passes `tsc --noEmit` in a scratch project with `next` resolvable, and the added lines pass the public-content grep
    — **Consumers affected:** route `app-architecture` readers
    — **Done:** `templates/page.tsx` passes `tsc --strict --noEmit` with Next 16.4 and React 19.3 types resolvable; negative controls confirm an un-awaited `searchParams` and an un-narrowed action result fail to type-check; `templates/dependencies.md` carries the record and review shape; files: skills/civiltekk-nextjs-skill/templates/page.tsx, skills/civiltekk-nextjs-skill/templates/dependencies.md; fixes: `searchParams` value narrowed to a string and the result narrowed through its discriminant, both caught by the scratch type-check
- [x] **2.3** Update `skills/civiltekk-nextjs-skill/SKILL.md` — description (five routes, `app-architecture` clause, boundary), route detection (explicit + inferred triggers), side-files row, routes-table row, boundaries bullet; regenerate `installer/registry.json`; extend the README Framework-Specific row purpose
    — **Why:** the route is unreachable without the description and routes table, and the registry must move with the description (CI drift guard)
    — **Done when:** the four existing route reference files are byte-identical to `origin/dev`, `node installer/build-registry.mjs --check` exits 0, and the description is ≤ 1024 chars
    — **Consumers affected:** `installer/registry.json`, `agents/nextjs-specialist-subagent.md`, `installer/presets/pack-frontend.json`
    — **Done:** description names five routes (960 chars); route detection gains explicit and inferred `app-architecture` triggers; side-files row, routes-table row, boundaries bullet and a version-check rule added; registry regenerated; README row purpose extended; the four existing route files are byte-identical to `origin/dev`; files: skills/civiltekk-nextjs-skill/SKILL.md, installer/registry.json, README.md; fixes: none

### Phase 3: test-scope section
- [x] **3.1** Insert a "Scope" section into `skills/civiltekk-test-generation-skill/references/nextjs.md` before `## Scenario coverage checklist` — scope table (appearance → none; behaviour → unit by role / text; flows → e2e; screen-size behaviour → cross-viewport e2e; theme readability → the one contrast test), rule of thumb, keep-list, banned assertions with the ESLint snippet, Vitest `projects` split, cross-viewport rule
    — **Why:** the ticket's third deliverable; a pure insertion keeps the existing content unchanged
    — **Done when:** `git diff origin/dev...feat/743 -- <file>` contains added lines only, the ESLint snippet flags each banned assertion on a fixture, and the Vitest `projects` snippet runs one `.ts` file in node and one `.tsx` file in jsdom
    — **Consumers affected:** `agents/testing-subagent.md`
    — **Done:** the Scope section sits before `## Scenario coverage checklist` as a pure insertion (55 added lines, 0 removed or changed in the rest of the file): scope table, rule of thumb, keep-list, banned assertions, ESLint snippet, Vitest `projects` split, cross-viewport rule, the one contrast test; snippet checks on real toolchains — ESLint 9.39 + typescript-eslint reports exactly the 7 planted violations and stays silent on the keep-list file and on role/text queries; Vitest 5.1 runs a `.ts` file in node and a `.tsx` file in jsdom, with the per-file `// @vitest-environment jsdom` opt-in working; files: skills/civiltekk-test-generation-skill/references/nextjs.md; fixes: a two-part `className` selector that silently matched nothing was replaced with the simple property selector

### Phase 4: verification gate
- [x] **4.1** Run the public-content grep on every staged diff before each commit and on the full branch diff's added lines
    — **Why:** the repo is public; org, product and house-prefix names must not enter it
    — **Done when:** the grep over added lines returns nothing for every commit
    — **Consumers affected:** PR review (Step 9), guardrails report
    — **Done:** the literal guard ran on every staged diff before each commit and over the branch's added lines: no match in any skill file (1,226 added lines under `skills/` and `tests/`); the only two matches on added lines are the PLAN's mandatory `**Issue**` ticket URL and the README "Current count" paragraph whose four org-catalog mentions already exist on `origin/dev` (changed there: `79 → 80` and the `#743` suffix); files: none (verification); fixes: none
- [x] **4.2** Run the full gate — maintainer validation pass, registry `--check`, `node --test` unit check, the full bats suite with CI's wiring compared against the pristine-`dev` baseline, and the template scratch checks from 1.3 / 1.4 / 2.2 / 3.1 — then append the `tier=full` memo to `## Trace`
    — **Why:** Step 10a cites this memo as the green-gate evidence for the pushed SHA
    — **Done when:** zero new bats failures versus the baseline, every scratch check passes, and the memo line is in `## Trace`
    — **Consumers affected:** PR creation (Step 10a gate citation)
    — **Done:** exit gate `GATE e71be85 tier=full` — registry `--check`, `node --check`, `jq`, tarball guard and CI's bats loop 765 ok / 0 not ok over 62 files (baseline on `dev`: 756 / 0 over 61); `node --test` 12/12; `tsc --strict` clean; template scratch checks all pass; files: none (verification); fixes: none
- [x] **4.3** Pre-condition the release — confirm the PR title is a `feat` Conventional Commit subject (it becomes the squash commit, and `.releaserc.json` derives no version bump from `docs` / `chore` / `test` subjects) and put the post-merge dispatch command in the PR body
    — **Why:** the release half of the last criterion is an owner-run `workflow_dispatch`; this PR can only make sure the release will carry the work and say how to trigger it
    — **Done when:** the PR title starts with `feat(` and the PR body names `gh workflow run release.yml -R <repo> --ref dev -f create_release=true` as the remaining step
    — **Consumers affected:** release job (post-merge, owner-triggered)
    — **Done:** PR title fixed as `feat(skills): design tokens, app architecture and test-scope guides` (a `feat` subject, so the squash commit yields a version bump that carries the work); the staged PR body names the post-merge dispatch command; files: none (PR metadata); fixes: none

## Technical Notes
- **Decisions taken at plan review (headless — documented defaults, surfaced in the PR body).** (1) The new skill joins the lean profile: it triggers by natural language, no specialist agent loads it, and its sibling design skills are primary-visible; cost is one more description per lean session and two test literals. (2) The "no organisation-specific names" criterion is scoped to content this PR adds; the scaffold route's pre-existing house-prefix naming is a separate de-specification concern, left untouched because the ticket also requires existing routes unchanged. (3) The new skill is not added to any installer preset and the Next.js specialist agent gains no architecture mode in this PR — both widen the blast radius beyond the ticket and are follow-ups. (4) `templates/page.tsx` names its chrome slots (breadcrumb, title, description, notice, actions, toolbar) as props of a generic page-shell host that consuming apps replace with their own page-chrome host.
- **Release is not part of this PR.** `VERSION`, `CHANGELOG.md` and the tag are produced by the `Release` workflow's semantic-release job, which runs only on a manual `workflow_dispatch` with `create_release=true` ("merging to dev does NOT release", per the workflow's own comment). `dev` already carries a month of unreleased work including four `feat!` commits, so the next release is a major bump and an owner decision. Verify after dispatch with the installer's `list` command (it prints the released version).
- **Docs checked 2026-12-04** (every API the new content states): Next.js 16.5.0 — server/client components, `page.js` (`params` / `searchParams` are Promises), mutating data (`useActionState`, `revalidatePath`, `refresh`, sequential dispatch, authorize inside every server function), `proxy.js` (`middleware` deprecated since v16), `server-only`; Tailwind CSS 4.3 — `@theme inline`, `@custom-variant dark`, CSS-variable shorthand `z-(--z-…)`; Vitest 5.1.2 — `test.projects` (the `workspace` option is deprecated), `node` default environment, `// @vitest-environment` control comment; WCAG 2.2 — SC 1.4.3 / 1.4.6 / 1.4.11, relative luminance threshold 0.04045 (updated May 2021), thresholds compared unrounded.
- **Description wording.** The shared nextjs description changes only to add the route count, the `app-architecture` clause and a boundary; its scaffold clause stays verbatim. The guard's `tekk[A-Z]` matches component names (`Tekk` followed by a letter), so a hyphenated house-prefix phrase is neither a match nor something this PR rewords — the scaffold route's own reference file documents that convention and is untouched. Whether that pre-existing naming should be de-specified is a separate concern, not this ticket's.
- The `.ts` helper relies on Node's native type stripping (Node 22.18+ / 24); CI runs Node 24, and the bats guard skips with a message where stripping is unavailable.
- Commits: `docs(plan)` → `feat(design-token-system)` (skill + five registration surfaces) → `test(design-token-system)` → `feat(nextjs)` (route + registry + README row) → `feat(test-generation)` → trailing `chore(learnings)` if anything is captured.

## Dependencies
None blocking. The release half of the last criterion depends on an owner-run `workflow_dispatch` after merge (see Technical Notes).

## Risks & Mitigation
- Open PR #738 (`feat/732`, currently `CONFLICTING`) rewrites the same nextjs description → whichever lands second needs a rebase; noted as a follow-up, no hold.
- ESLint / Vitest snippets in templates could drift from the consumer's versions → both are executed against real installs in scratch projects before the gate, and the reference states the minimum versions.
- A new skill dir changes six README literals and the lean count → all updated in the same commit (1.6) and pinned by `test_count_drift.bats` / `skill_profiles.bats`.

## Trace

GATE 09da6e1 tier=full lint=t(registry --check; node --check on CI's three .mjs and eslint-theme-rules.mjs; maintainer validation pass clean over 80 skills) typecheck=t(tsc --strict on the skill's two .ts files) build=t(npm pack --dry-run tarball guard — CI's build-equivalent; the repo has no build step) unit=t(full bats suite 756 ok / 0 not ok over 61 files; node --test 11/11) e2e=n.a
LOG full-gate escalation 09da6e1: Phase 1 touched deploy config (deploy/opencode.json, deploy/skill-profiles.json) and installer/registry.json — critical-area anchors
GATE 2a0a159 tier=full lint=t(registry --check; node --check on CI's three .mjs and eslint-theme-rules.mjs) typecheck=t(tsc --strict --noEmit on templates/page.tsx with Next 16.4 and React 19.3 types, scratch project; on the skill's two .ts files) build=t(npm pack --dry-run tarball guard — CI's build-equivalent; the repo has no build step) unit=t(full bats suite 765 ok / 0 not ok over 62 files, incl. the new guard 9/9; node --test 11/11) e2e=n.a
LOG full-gate escalation 2a0a159: Phase 2 rewrote a skill description, so installer/registry.json (a cross-module node: installer --list, README category counts, CI drift guard) changed
LOG pre-review fix (contrast CLI): a `--floor` flag with a missing or non-numeric value silently disabled the floor check — now a usage error (exit 2); the unit check grew from 11 to 12 cases by covering the CLI's exit codes
LOG review fix (nextjs SKILL.md): the boundary note's "four routes" now reads "four original routes" — the count went stale when the fifth route was added
LOG review fix (app-architecture.md): dropped an alternative feature-folder name and reworded three example phrases carried over from the source brief
LOG code review (Step 9): 0 Critical, 0 Major, 3 Minor accepted as-is (mixed const/function style in the contrast helper; `parseColor` spans three parse branches; `templates/page.tsx` import order) — each is a style nit in template code and would cost a full re-gate for no behaviour change. Direct callers of every changed symbol inspected: `installer/registry.json` (installer `--list`, README category counts, CI drift guard); `deploy/opencode.json` and `deploy/skill-profiles.json` (`apply-skill-profile`, bats); the nextjs `SKILL.md` (`nextjs-specialist-subagent`, the frontend preset, `dependency-map` — none enumerates routes); `references/nextjs.md` (`testing-subagent`). PLAN atomicity not checked here (architecture review, Step 7). LEARNINGS: 3 entries written
LOG ui/ux review (Step 9, source only): no visual target exists in this change — the page template was reviewed at markup level (status is never carried by tone alone; text roles and contrast floors are stated); screenshot-based axes not evaluated
GATE e71be85 tier=full lint=t(registry --check; node --check on CI's three .mjs and eslint-theme-rules.mjs; maintainer validation pass clean over 80 skills) typecheck=t(tsc --strict on the skill's two .ts files; on templates/page.tsx with Next 16.4 and React 19.3 types) build=t(npm pack --dry-run tarball guard — CI's build-equivalent; the repo has no build step) unit=t(full bats suite 765 ok / 0 not ok over 62 files; node --test 12/12) e2e=n.a
LOG docs-only commit (LEARNINGS + negations): light gate green — tarball guard ok; test_v2_cli_package 6/6, test_ships_plugins 14/14, test_skills_only_parity 4/4, test_skill_isolation 4/4; code unchanged since GATE e71be85
RESIDUE: 1 criterion left unchecked by design — the release (`VERSION`, `CHANGELOG.md`, tag) is an owner-run `workflow_dispatch` after merge; see Technical Notes

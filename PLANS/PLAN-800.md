# PLAN: A project install into a shared repo stops denying the repo's own skills

**Branch**: feat/800
**Issue**: https://github.com/darellchua2/civiltekk-skills/issues/800
**Base**: dev

## Acceptance Criteria
- [x] Installing into a repo that already has its own skills or a root `opencode.json` leaves every skill and subagent the repo already allows usable (bats test: root config allows `x-folding`, `add <other> --project .`, then global → root → `.opencode` rules evaluated last-match-wins still allow `x-folding`)
- [x] A clean-slate install (empty repo) keeps today's isolation: `skill * deny` first and `subagent * deny` first for build (existing `tests/init.bats` and `tests/skill_profiles.bats` pass unchanged)
- [x] The generated config no longer carries `instructions: ["AGENTS.md"]`; a previously generated `["AGENTS.md"]` entry is dropped on regeneration, any other `instructions` value is kept
- [x] Re-running in a shared repo removes a deny-all the installer wrote earlier (the 2026-12-20 config in betekk/canvastekk-frontend-nextjs heals on its next refresh)
- [ ] Release tagged through semantic-release; consumers pick it up through the installer

## Dependency & Consumer Map

| Node (file/module) | Depends on (must precede) | Consumers (who depends on this) | Change risk |
|---------------------|---------------------------|---------------------------------|-------------|
| `tests/init.bats` (new tests) | — | `release.yml` bats job | low |
| `installer/init.mjs` install flow: compute `sharedProject` before the skill copy loop (around line 720) | the new tests (written first, red) | `generateOpenencodeJson` | med |
| `installer/init.mjs` `generateOpenencodeJson` (around line 813) + `mergePermissions` | `sharedProject` | every project install / `add --project`; `tests/init.bats:94` and `:152` (deny-all-first pins, clean slate); `tests/skill_profiles.bats` (works on a scratch config, not this function: unaffected) | med |
| `README.md` civiltekk-init paragraph (line ~99, "clean-slate isolation") | the behaviour change | readers | low |

## Implementation Phases

### Phase 1: Guard first (red)
- [x] **1.1** Add three tests to `tests/init.bats`: (a) "shared repo: root opencode.json allows survive a project add": write `$TMP_PROJ/opencode.json` with `permissions: [{skill,*,deny},{skill,x-folding,allow},{subagent,code-review-subagent,allow}]` and `$TMP_PROJ/.agents/skills/x-folding/SKILL.md` (minimal frontmatter), run `$INIT --project "$TMP_PROJ" --preset review --yes`, then evaluate root `permissions` followed by `.opencode/opencode.json` `permissions` with last-match-wins (same evaluator for `agents.build.permissions`) and assert `x-folding` is allowed for `skill` and `code-review-subagent` for `subagent`; (b) "shared repo: generated config carries no deny-all": same setup, assert no `{skill,*,deny}` in `.opencode/opencode.json` `permissions` and no `{subagent,*,deny}` in `agents.build.permissions`; (c) "generated config carries no instructions": clean `$TMP_PROJ`, preset review, assert `instructions` key absent
    — **Why:** the bug is invisible in normal use (`.opencode/` is gitignored); the pin is the only thing that stops it coming back
    — **Done when:** `bats tests/init.bats` fails (a), (b) and (c) on this tree and every pre-existing test passes
    — **Consumers affected:** `release.yml` bats job
    — **Done:** added `eval_permission` (last-match-wins evaluator per Technical Notes: fnmatch, root-then-`.opencode` lists, subagent via `agents.build.permissions`), `write_shared_fixture`, and tests (a)/(b)/(c); (c) also asserts the clean slate prints no shared-repo note (2.1 Done-when); files: `tests/init.bats`; fixes: none
- [x] **1.2** Add test (d) "shared repo: re-run heals an earlier deny-all": write a `.opencode/opencode.json` + `.opencode/.opencode-init.manifest.json` as the old installer would (run the install on a clean `$TMP_PROJ` first, then add the root `opencode.json` and the foreign `.agents/skills/x-folding`), re-run the same install, assert (a)'s evaluation passes and `instructions` is absent
    — **Why:** existing consumers only heal if regeneration strips what the installer wrote before; a merge that keeps old entries as the base would keep the deny-all
    — **Done when:** (d) fails on this tree
    — **Consumers affected:** none
    — **Done:** test (d) written — run 1 on the clean slate pins the deny-all precondition, fixture added, run 2 asserts the (a) evaluation passes and `instructions` is absent; files: `tests/init.bats`; fixes: none

### Phase 2: Allow-only rules in a shared repo
- [x] **2.1** In the install flow, before the skill copy loop, compute `sharedProject = existsSync(<project>/opencode.json) || existsSync(<project>/opencode.jsonc) || <project>/<projectSkillsDir> holds a skill directory that is neither in this selection nor in the previous manifest's skills`; pass it to `generateOpenencodeJson` and, when true, print `note: existing project config/skills detected — generated rules are allow-only, no deny-all (#800)` to stderr
    — **Why:** isolation is only safe on a clean slate; in a repo with its own config or skills, `.opencode/` loads last and its deny-all overrides the repo's allows
    — **Done when:** the note prints in test (a)'s setup and not in a clean `$TMP_PROJ`
    — **Consumers affected:** project installs (stderr only)
    — **Done:** `sharedProject` computed in `writeInstall` before the copy loop (root `opencode.json`/`opencode.jsonc`, or a `SKILL.md` dir under `projectSkillsDir` outside sel.skills ∪ prevManifest.skills; ocProject-gated); note printed to stderr and flag passed to `generateOpenencodeJson`; verified by tests (a) note-present and (c) note-absent; files: `installer/init.mjs`; fixes: none
- [x] **2.2** In `generateOpenencodeJson`, when `sharedProject`: emit no `{skill,*,deny}` and no `{subagent,*,deny}`; before `mergePermissions`, drop exactly those two triples from the existing config's `permissions` and from the existing `agents.build.permissions` (they are installer-written: regeneration only runs when the manifest owns the file or `--force`). Remove `instructions` from the generated object; on merge keep `existing.instructions` unless it deep-equals `["AGENTS.md"]`, in which case drop the key
    — **Why:** allows for what was installed are enough on top of the repo's own rules; the `instructions` entry duplicates the AGENTS.md OpenCode loads on its own
    — **Done when:** `bats tests/init.bats` passes all tests, old and new
    — **Consumers affected:** every project install; clean-slate output differs only by the missing `instructions` key
    — **Done:** signature `(sel, project, existing, sharedProject)`; deny-all heads emitted only on a clean slate; merge strips exactly `{skill,*,deny}`/`{subagent,*,deny}` from existing `permissions` and `agents.build.permissions` when shared (user-authored denies keep); `instructions` removed from the generated object, merged config keeps `existing.instructions` unless deep-equals `["AGENTS.md"]`; files: `installer/init.mjs`; fixes: none

### Phase 3: Docs
- [x] **3.1** In `README.md`, extend the civiltekk-init sentence: clean-slate isolation applies to an empty repo; in a repo with its own `opencode.json` or skills, the generated rules are allow-only (#800)
    — **Why:** the README promises "clean-slate isolation" unconditionally
    — **Done when:** `grep -n '#800' README.md` shows the sentence; the bats suite still passes (README count guards)
    — **Consumers affected:** readers
    — **Done:** README §3 sentence extended (line 99): deny-all-first on an empty repo, allow-only when the repo has its own `opencode.json` or skills, `#800` inline; files: `README.md`; fixes: none

## Technical Notes
- Root cause and repro: issue #800; seen in betekk/canvastekk-frontend-nextjs on 2026-12-20 (41 project skills refused).
- Evaluator for the tests: walk rule lists in order (root `permissions`, then `.opencode` `permissions`; for subagents root `agents.build.permissions` if any, then `.opencode` `agents.build.permissions`), match with `fnmatch`, last match wins, default `allow`.
- Full gate (release.yml parity): `node installer/build-registry.mjs --check`; `node --check installer/init.mjs installer/source.mjs installer/build-site.mjs`; `jq . package.json deploy/opencode.json`; `PATH=$PWD/tests/lib/bats-core/bin:$PATH bats tests/` (≈ 4 minutes).
- #799 (open in parallel) edits `deploy/opencode.json`, skills and registry, not `installer/init.mjs` or `tests/init.bats`; rebase onto whichever merges first.
- Release: a `fix:` commit yields a patch release on merge to `dev`.

## Dependencies
None (independent of #799).

## Risks & Mitigation
- A clean-slate install loses isolation → the shared check only fires on a root config or a foreign skill dir; the clean-slate pins in `tests/init.bats` stay unchanged.
- Stripping rules the user wrote → only the two exact deny-all triples are removed, and only from a file the installer owns.

## Trace

LOG Phase 1 red run (expected, tests-first): light gate `bats tests/init.bats tests/skill_profiles.bats` → 58 ok / 4 not ok, all four the new #800 tests — 12 (a) shared-repo note missing, 13 (b) `skill deny-all leaked: [{skill,*,deny}, …]`, 14 (c) `instructions key … got ["AGENTS.md"]`, 15 (d) re-run note missing (deny-all not healed); pre-existing pins 11 ("v2-shaped … deny-all first") and 22 ("--permit seeds deny-all-first") plus all of `skill_profiles.bats` green; `node --check installer/init.mjs` and `node installer/build-registry.mjs --check` green; bats exit 1.
GATE e1a46b14 tier=light lint=n.a typecheck=n.a build=t unit=t e2e=n.a
GATE b9a65cf6 tier=full lint=n.a typecheck=t build=t unit=t e2e=n.a — full exit gate on the Phase 3 tree: build-registry --check green, `node --check` on init/source/build-site green, `jq . package.json deploy/opencode.json` green, `bats tests/` 859 ok / 0 not ok (exit 0).
LOG Acceptance criteria ticked on evidence: AC1 = test (a) green; AC2 = pins `tests/init.bats` 11 + 22 and all of `tests/skill_profiles.bats` green unchanged (light 62/62, full 859/859); AC3 = tests (c)+(d) green, merge keeps any `instructions` value other than the exact `["AGENTS.md"]` seed; AC4 = test (d) green (re-run strips the installer-written deny-all + instructions). AC5 (semantic-release tag) stays open — the patch release tags on merge to `dev` (Technical Notes), outside this worktree run.
- 2026-12-21 Step 9 review fix (orchestrator): removed the unreachable strip of `agents.build.permissions` (build is regenerated whole from the allow-only `oc.agents.build`), 9 lines. Replay of the 2026-12-20 incident on a scratch copy of betekk/canvastekk-frontend-nextjs (root opencode.json, 41 skill dirs, the backed-up generated `.opencode/opencode.json` and manifest re-pointed at the scratch path): `add worktree-pipeline-skill --no-deps` printed the #800 note and left 0 skill deny-all, 0 build subagent deny-all, no instructions; global → root → .opencode evaluation: 41/41 project skills loadable (before: 1/41).
GATE (review fix) tier=full lint=n.a typecheck=n.a build=t unit=t e2e=n.a — registry --check OK; node --check clean; jq ok; bats tests/ 859/859.


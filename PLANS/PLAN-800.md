# PLAN: A project install into a shared repo stops denying the repo's own skills

**Branch**: feat/800
**Issue**: https://github.com/darellchua2/civiltekk-skills/issues/800
**Base**: dev

## Acceptance Criteria
- [ ] Installing into a repo that already has its own skills or a root `opencode.json` leaves every skill and subagent the repo already allows usable (bats test: root config allows `x-folding`, `add <other> --project .`, then global → root → `.opencode` rules evaluated last-match-wins still allow `x-folding`)
- [ ] A clean-slate install (empty repo) keeps today's isolation: `skill * deny` first and `subagent * deny` first for build (existing `tests/init.bats` and `tests/skill_profiles.bats` pass unchanged)
- [ ] The generated config no longer carries `instructions: ["AGENTS.md"]`; a previously generated `["AGENTS.md"]` entry is dropped on regeneration, any other `instructions` value is kept
- [ ] Re-running in a shared repo removes a deny-all the installer wrote earlier (the 2026-12-20 config in betekk/canvastekk-frontend-nextjs heals on its next refresh)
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
- [ ] **1.1** Add three tests to `tests/init.bats`: (a) "shared repo: root opencode.json allows survive a project add": write `$TMP_PROJ/opencode.json` with `permissions: [{skill,*,deny},{skill,x-folding,allow},{subagent,code-review-subagent,allow}]` and `$TMP_PROJ/.agents/skills/x-folding/SKILL.md` (minimal frontmatter), run `$INIT --project "$TMP_PROJ" --preset review --yes`, then evaluate root `permissions` followed by `.opencode/opencode.json` `permissions` with last-match-wins (same evaluator for `agents.build.permissions`) and assert `x-folding` is allowed for `skill` and `code-review-subagent` for `subagent`; (b) "shared repo: generated config carries no deny-all": same setup, assert no `{skill,*,deny}` in `.opencode/opencode.json` `permissions` and no `{subagent,*,deny}` in `agents.build.permissions`; (c) "generated config carries no instructions": clean `$TMP_PROJ`, preset review, assert `instructions` key absent
    — **Why:** the bug is invisible in normal use (`.opencode/` is gitignored); the pin is the only thing that stops it coming back
    — **Done when:** `bats tests/init.bats` fails (a), (b) and (c) on this tree and every pre-existing test passes
    — **Consumers affected:** `release.yml` bats job
- [ ] **1.2** Add test (d) "shared repo: re-run heals an earlier deny-all": write a `.opencode/opencode.json` + `.opencode/.opencode-init.manifest.json` as the old installer would (run the install on a clean `$TMP_PROJ` first, then add the root `opencode.json` and the foreign `.agents/skills/x-folding`), re-run the same install, assert (a)'s evaluation passes and `instructions` is absent
    — **Why:** existing consumers only heal if regeneration strips what the installer wrote before; a merge that keeps old entries as the base would keep the deny-all
    — **Done when:** (d) fails on this tree
    — **Consumers affected:** none

### Phase 2: Allow-only rules in a shared repo
- [ ] **2.1** In the install flow, before the skill copy loop, compute `sharedProject = existsSync(<project>/opencode.json) || existsSync(<project>/opencode.jsonc) || <project>/<projectSkillsDir> holds a skill directory that is neither in this selection nor in the previous manifest's skills`; pass it to `generateOpenencodeJson` and, when true, print `note: existing project config/skills detected — generated rules are allow-only, no deny-all (#800)` to stderr
    — **Why:** isolation is only safe on a clean slate; in a repo with its own config or skills, `.opencode/` loads last and its deny-all overrides the repo's allows
    — **Done when:** the note prints in test (a)'s setup and not in a clean `$TMP_PROJ`
    — **Consumers affected:** project installs (stderr only)
- [ ] **2.2** In `generateOpenencodeJson`, when `sharedProject`: emit no `{skill,*,deny}` and no `{subagent,*,deny}`; before `mergePermissions`, drop exactly those two triples from the existing config's `permissions` and from the existing `agents.build.permissions` (they are installer-written: regeneration only runs when the manifest owns the file or `--force`). Remove `instructions` from the generated object; on merge keep `existing.instructions` unless it deep-equals `["AGENTS.md"]`, in which case drop the key
    — **Why:** allows for what was installed are enough on top of the repo's own rules; the `instructions` entry duplicates the AGENTS.md OpenCode loads on its own
    — **Done when:** `bats tests/init.bats` passes all tests, old and new
    — **Consumers affected:** every project install; clean-slate output differs only by the missing `instructions` key

### Phase 3: Docs
- [ ] **3.1** In `README.md`, extend the civiltekk-init sentence: clean-slate isolation applies to an empty repo; in a repo with its own `opencode.json` or skills, the generated rules are allow-only (#800)
    — **Why:** the README promises "clean-slate isolation" unconditionally
    — **Done when:** `grep -n '#800' README.md` shows the sentence; the bats suite still passes (README count guards)
    — **Consumers affected:** readers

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

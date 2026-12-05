# Route: retire — remove or rename a catalog skill

> **Load rule:** read when a catalog skill is retired, removed, renamed, merged into another skill, or deprecated (trigger: retire skill, remove skill, rename skill, merge skills, deprecate skill). Carries the ordered sweep, its proof greps and the report. A rename is this route with a successor; a merge runs the sweep once per old name.

A retired name is a **roster change**: every surface that names the skill
moves in the same change, or something points at a directory that no longer
exists. Run the steps in order; each one states what it must leave true.
Every bash block in this file requires bash (git-bash/WSL on Windows).

## 0. Decide the successor

| Case | Successor | What happens to references |
|------|-----------|-----------------------------|
| Rename | exactly one new skill directory | every reference re-points to the new name |
| Merge | one host directory (several old names) | references re-point to the host, or to the route inside it that now carries the behavior |
| Retire | none | references are deleted, or replaced by a pointer to the replacement the ticket names |

No successor and no named replacement → the skill's users have nowhere to go.
Stop and ask before sweeping.

## 1. Move the tree

Requires bash (git-bash/WSL on Windows).

```bash
git mv skills/<old-name> skills/<new-name>   # a merge moves the files the host absorbs
```

Then make the moved tree true to its new home:

- `name:` in the frontmatter equals the directory name.
- Moved files' **self-references** re-point — handles, `@` / `/` invocations,
  AGENTS.md wire-up text, script header comments, "this skill" prose. They go
  stale silently, and no guard catches them.
- Files the host does not absorb are deleted, and their provenance lines are
  carried into the host.

## 2. Reference sweep

Find every reference to the old name — long and short forms — with a
bracketing character class instead of a bare substring, so a longer
legitimate name that merely contains it does not false-hit (POSIX `grep -E`;
`-P` is absent from BSD grep):

```bash
grep -rnE '(^|[^A-Za-z-])<old-name-without-its-skill-suffix>(-skill)?($|[^A-Za-z-])' \
  --exclude-dir=node_modules --exclude-dir=.git . | grep -v '^./PLANS/\|^./LEARNINGS/\|^./CHANGELOG.md'
```

Fix every hit outside history. The surfaces, in sweep order:

| Surface | What moves |
|---------|-------------|
| `skills/*/SKILL.md` and `skills/*/references/**` | prose pointers, boundaries ("not me → X"), Integration and References tables |
| `agents/*.md` | frontmatter `action: skill` allow resources, Skills lists, delegation lines |
| `agents/overlays/*.md` | per-harness fragments that name the skill |
| `deploy/opencode.json` | `action: skill` allow rules; command templates that name the skill |
| `deploy/skill-profiles.json` | lean keys — every key must match a skill directory |
| `deploy/.AGENTS.md` | the user-level pointer text that deploys to `~/.config/opencode/AGENTS.md` |
| `installer/presets/*.json`, `installer/dependency-map.json` | preset members (keep the lists sorted), handoff edges |
| `plugins/**` | README and header comments that cite the skill |
| `README.md` | the category-table row, the Installation and preset tables, the "Current count (history: …)" notices |
| `AGENTS.md`, `MIGRATION.md`, `CONTRIBUTING.md`, `docs/**` | repo-root docs teach the spelling — sweep them explicitly, never by directory scoping |
| `tests/**`, `tests/fixtures/**` | pins on the old path: re-point them, or delete them as stale |
| `installer/registry.json` | generated — never edited; the grep lists it, step 3 regenerates it |

Rules:

- **History is never rewritten.** `CHANGELOG.md`, `PLANS/`, dated records and
  the README "Current count" *removed-name* notices keep the old name. Extend
  the notice ("X was consolidated into Y in #N — use `add Y`"); do not clean it.
- **Deployed-artifact names are not references.** Manifest file names, config
  keys, env vars, slash commands and paths users already have on disk stay: a
  sweep is for identifiers and prose, never for data an install persists.
- **Migration narratives stay verbatim** where they document the old name itself.
- **Consumer repos are not swept here.** Their installed copies are deploy
  artifacts (step 4); their own source references are their own tickets.

## 3. Registry and counts

Roster surfaces are re-derived from disk, never hand-edited:

```bash
node installer/build-registry.mjs --check                 # no drift — regenerate with the same command minus --check
find skills -maxdepth 2 -name SKILL.md | wc -l            # the skill total every README count literal must state
node -e "console.log(require('./deploy/skill-profiles.json').lean.length)"   # the primary-visible total
```

Then restate the totals everywhere they are pinned: the README count literals
and category table (the per-row counts must sum to the total) and the count
literals in `tests/**` (the lean-count pins). `deploy/setup.sh` and
`deploy/setup.ps1` count dynamically — verify them, never edit a literal into
them. A broader documentation sync after the sweep is
`civiltekk-documentation-sync-skill`'s job.

## 4. Installed copies

Installed copies are deploy artifacts — remove and add them through the
installer, never by hand. `remove` works from the install manifest at any
time; `add` and `prune` need a source that already lists the new name (the
release that carries the change, or `--ref dev`):

```bash
npx github:darellchua2/civiltekk-opencode-claude-skills remove <old-name>
npx github:darellchua2/civiltekk-opencode-claude-skills add <new-name> --dry-run   # show the resolved set, then add with consent
npx github:darellchua2/civiltekk-opencode-claude-skills prune --dry-run            # reports what it would remove; drop --dry-run to apply
```

Record the same commands in `MIGRATION.md`, dry-run first. Project-scope
installs are removed through the preset flow with `--prune`, never
`remove --project`.

## 5. Guards

```bash
node installer/build-registry.mjs --check
bats tests/test_skill_isolation.bats tests/test_portability.bats tests/test_count_drift.bats   # then the full suite
```

A moved route file must not put a sibling-skill path inside a fenced block of
a `SKILL.md` (the isolation guard). A new `SKILL.md` carries the
capability-binding rows and the bash note (the portability guard).

## 6. Release

A removed or renamed `add` name is a breaking change: the commit is `feat!`
with a `BREAKING CHANGE:` footer naming the old and the new `add` names.

## Report

Old name(s) and successor; per-surface sweep counts; registry and count totals
before → after; the proof grep's residual hits, each classified as history;
installed copies removed and added (the dry-run output); guards green; the
release-note line.

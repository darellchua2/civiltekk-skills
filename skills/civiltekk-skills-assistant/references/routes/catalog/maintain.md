# Route: maintain — inventory, update, prune, remove

Confirm the destination first. Use `add --project <dir>` for committed
project copies. `update` and `update --prune` operate on the user install
even when launched inside a project. Requires bash (git-bash/WSL on Windows).

## Inventory ("what's installed?")

```bash
ls .agents/skills/                       # project scope (opencode target)
cat .opencode/.opencode-init.manifest.json  # project installer records
ls ~/.config/opencode/skills/            # user scope (opencode target)
cat ~/.config/opencode/.skill-manifest.json   # user-scope system of record (all targets)
```

Per-target user dirs: `~/.claude/skills`, `~/.agents/skills`,
`~/.kimi-code/skills`, `~/.kilo/skills`, `~/.zcode/skills`. Report per target
what exists; the manifest tracks what the installer owns.

## Update the user install only

`update` reads `USER_MANIFEST` (`~/.config/opencode/.skill-manifest.json`).
Neither the working directory nor `--project` redirects it. Preview first:

```bash
npx github:darellchua2/civiltekk-skills update --dry-run
```

With user consent, repeat without `--dry-run`. This re-copies changed
entries for everything the manifest tracks (content-hash
compared — unchanged entries report as such). `update --prune` also removes
manifest-tracked entries whose names left the registry. Review `registryRemoved`
in `update --prune --dry-run` and confirm deletions separately. `update --no-deps`
skips the plugin refresh. A pre-manifest install reports adoption steps —
follow the installer's message, never hand-migrate.

## Refresh selected project skills (OpenCode)

1. Start in a clean project worktree. Check the manifest and each skill's
   `.skill-source.json` against its previous source, including committed
   edits and legacy `.opencode/skills/` copies. Stop for local changes:
   preserve them and resolve them upstream first. Owned files can be
   overwritten without a conflict. Select only confirmed CivilTekk names;
   leave other catalogs and unknown origins alone. For a retired name,
   check release notes and the tagged registry, confirm any replacement
   with the user and preview the revised list. Report unresolved names.
   `add` rejects `--prune`; handle removals separately (below).
2. Run both steps in the same shell from the **same clean Git checkout of
   the approved tag**. Stop on any error. Verify the tag and clean status
   before previewing.
   `add --dry-run` reads the running tree and skips `--ref` resolution;
   `--ref` alone cannot pin the preview. Example from the project root
   (replace the tag and names as agreed; use a fresh sibling directory):

```bash
project=$(pwd -P)
tag=v23.0.0
names=(architecture-review-skill)
git clone --depth 1 --branch "$tag" https://github.com/darellchua2/civiltekk-skills.git ../civiltekk-release
cd ../civiltekk-release
git describe --tags --exact-match HEAD
git status --short
node installer/init.mjs add "${names[@]}" --project "$project" --target opencode --dry-run
```

3. Stop if `project` differs from the intended absolute path. Show
   `skills` including prerequisites (`reviewer-baseline-skill`
   here), `agents`, `mcps`, any `plugins`, `warnings` and `conflicts`.
   Check every destination for ownership and edits, including dependencies.
   Resolve conflicts before applying;
   never force a refresh. Get approval for the entire selection.

```bash
node installer/init.mjs add "${names[@]}" --project "$project" --target opencode
git -C "$project" status --short --untracked-files=all
git -C "$project" diff
diff -ru -x .skill-source.json skills/architecture-review-skill "$project/.agents/skills/architecture-review-skill"
```

4. Check stderr for skipped writes. Repeat the source comparison for **each**
   resolved skill, including dependencies. Verify sidecar source/ref against
   the tag and inspect the actual changed files; timestamps alone prove
   nothing. If a specific fix is expected, confirm it appears in the tagged
   source and the installed file. Report stale extras, mismatches and unchanged content.
   Review new and ignored files too: the preview can omit config conflicts.
   Check `AGENTS.md`, root `opencode.json(c)`, `.opencode/` (manifest,
   `opencode.json`, `models.json`, provider overrides, agents and plugins)
   and other catalogs against the baseline. Discard unintended generated
   changes in the isolated worktree before staging only approved changes.
   Leave global instructions, settings and installs untouched.

## Remove

```bash
npx github:darellchua2/civiltekk-opencode-claude-skills remove <name...>
```

User-scope removal, cleans all installed targets for that entry; required
skills the entry pulled are left alone (they may serve other entries —
remove them explicitly if truly unwanted). Several names ride one command
(space or comma separated); every name is validated before anything is
deleted, and an unknown name among several exits non-zero with nothing
removed. The dry run prints `requiredBy` warnings from `resolveSelection`
closures — warn-only, never a block. The reserved name `missing` clears
records whose files are gone at every recorded target; `--list removable`
prints the picker inventory as JSON. For a guided flow, `setup.sh
--uninstall` (or `--uninstall a,b --yes`) adds a verified full backup and a
default-no confirm before the same removal. Plugin companions go with their
plugin only when no remaining skill or plugin needs them; user-editable
`.config.json` companions are always left in place. Project-scope removal is
not a `remove --project` flag: it rides the preset flow with `--prune` (the
installer errors with that guidance; relay it, don't improvise).

## Honest state

Report outcomes as they are: `updated` / `unchanged` / `missing` /
`registryRemoved` per entry. A failed update stays failed in the report —
never mask it as clean, and never hand-patch an installed copy to force a
green result. Fix at source, then repeat the preview and apply for the
original scope.

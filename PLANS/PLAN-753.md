# PLAN: Installer fast path only when the running tree is the tag

**Branch**: feat/753
**Issue**: https://github.com/darellchua2/civiltekk-skills/issues/753
**Base**: dev

## Acceptance Criteria

- [ ] A routed `add` (npx tree without `.git`, or explicit `--ref`) installs from the running tree only when that tree is a clean git checkout whose `HEAD` is the resolved tag's commit; otherwise it clones the tag.
- [ ] An npx-style tree (no `.git`) whose `VERSION` equals the latest tag clones the tag, so `.skill-source.json` `ref` matches the installed content.
- [ ] `--source`, `--dry-run`, and maintainer checkouts without `--ref` keep their current behaviour.
- [ ] A bats test covers: packed tree with an unreleased edit clones; clean tag checkout with `--ref <tag>` installs in place; the same checkout with an edited skill clones. Existing installer suites pass.

## Dependency & Consumer Map

| Node (file/module) | Depends on (must precede) | Consumers (who depends on this) | Change risk |
|---------------------|---------------------------|---------------------------------|-------------|
| `installer/init.mjs` `main()` version router (~L1806-1840) | `git ls-remote` on `package.json` repository URL; release tags | every `npx github:darellchua2/civiltekk-opencode-claude-skills add`; `--ref` installs; `stampMissingRef` post-stamp path | med: routing change; the clone path is existing, tested code |
| `tests/test_installer_versions.bats` | `init.mjs` change; network for tag clones | gate | low |

## Implementation Phases

### Phase 1: Route by commit, not by VERSION

- [ ] **1.1** In `init.mjs`, add `remoteTagCommit(url, tag)` (ls-remote `refs/tags/<tag>` + peeled `^{}`) and `treeIsTag(url, tag)` (REPO is its own git toplevel by realpath, `git status --porcelain -- skills agents VERSION` empty, `HEAD` == tag commit), and take the fast path only when `wanted === v${local} && treeIsTag(url, wanted)`.
    — **Why:** `VERSION` equals the latest tag on every `dev` commit after a release, so it cannot identify the content.
    — **Done when:** a no-`.git` tree prints `fetching <tag>` and installs the tag's files; a clean tag checkout with `--ref <tag>` installs without fetching.
    — **Consumers affected:** npx `add` (now always one shallow clone); `--ref` installs.
- [ ] **1.2** Make the clone quiet (`-c advice.detachedHead=false`) and say why it fetched when `VERSION` matched (`…, not a clean checkout of the tag`).
    — **Why:** every npx install now takes the clone path; git's detached-HEAD advice is noise.
    — **Done when:** a live npx-style add prints one `fetching` line and no advice block.
    — **Consumers affected:** npx users (output only).
- [ ] **1.3** Add bats cases to `tests/test_installer_versions.bats` for the three AC scenarios, each comparing the installed `SKILL.md` with the tag's and checking the sidecar `ref`.
    — **Why:** the bug was a silent mislabel; a regression must fail loudly.
    — **Done when:** the cases pass on the fix and the packed-tree case fails against the base `init.mjs`.
    — **Consumers affected:** gate only.

### Phase 2: Verification

- [ ] **2.1** Run the installer suites on the final tree.
    — **Why:** routing is shared by add, update and stamping flows.
    — **Done when:** `bats tests/test_installer_versions.bats tests/init.bats tests/test_requires_skills.bats tests/test_bin_symlink_main_guard.bats` pass and a live add from a packed copy of the branch stamps the latest tag with 0 diff against it.
    — **Consumers affected:** none (verification).

## Technical Notes

- `agents/` is included in the dirty check because the installer also installs agents from the tree.
- Out of scope (noted on the ticket): `npx …#vX.Y.Z add` without `--ref` resolves the latest tag, so `#vX.Y.Z` does not pin; maintainer checkouts without `--ref` stamp `v<VERSION>` for their own tree by design (#667 comment).

## Dependencies

None. #752 touches deploy/test/dependency-map files, not `installer/init.mjs`.

## Risks & Mitigation

- Annotated vs lightweight tags: read the peeled `^{}` line when present.
- Offline installs: tag resolution already needed the network.

## Trace

LOG Full verification at exit: installer routing logic changes.

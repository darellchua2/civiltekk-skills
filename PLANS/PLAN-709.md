# PLAN: Remove Atlassian MCP server from project opencode.json (root + deploy template)

**Branch**: feat/709
**Issue**: https://github.com/darellchua2/civiltekk-skills/issues/709
**Base**: dev

## Acceptance Criteria
- [x] `atlassian` no longer appears in `opencode.json` or `deploy/opencode.json`
- [x] Both files parse as valid JSON; all other servers/providers/permissions untouched
- [x] User-level `~/.config/opencode/opencode.json` is NOT modified
- [x] Follow-up noted for `deploy/setup.sh:4989` help text (docs pass — out of scope here)

## Dependency & Consumer Map

| Node (file/module) | Depends on (must precede) | Consumers (who depends on this) | Change risk |
|---------------------|---------------------------|---------------------------------|-------------|
| `opencode.json` (root) | — | OpenCode session bootstrap (external runtime; no in-repo consumers) | low |
| `deploy/opencode.json` → `mcp.servers.atlassian` | — | **`deploy/setup.sh`** (copies this template verbatim to `~/.config/opencode/`; prints MCP auth help text at line 4989), README MCP listings (drift risk, docs pass) | medium — cross-module consumer in-repo |
| `deploy/opencode.json` → `permissions[].atlassian*` rule | server entry must go first (or together) | OpenCode permission engine (rule becomes dead once the server is gone) | low |
| `tests/test_mcp_count_consistency.bats` | 1.2/1.1 (assertions read the configs) | CI gate — count/listing consistency enforced here, not in prose | high (was asserted-as-docs at authoring; corrected by arch review) |
| `README.md` MCP section (count 10, opt-in list, enablement example) | 1.2 (count derives from config) | CI gate via `mcp_count_opencode_json_is_consistent_across_docs` | high (same correction) |

## Implementation Phases

### Phase 1: Config cleanup
- [x] **1.1** Remove the `mcp` key (containing only `servers.atlassian`) from the root `opencode.json`, preserving `providers` and `permissions`
    — **Why:** atlassian is the root file's sole MCP server; collapsing the parent key avoids empty-object residue.
    — **Done when:** `grep -ci atlassian opencode.json` returns 0 and `providers`/`permissions` survive.
    — **Consumers affected:** OpenCode session bootstrap no longer starts the atlassian server (intended outcome of #709).
    — **Done:** root `mcp` key removed (sole server); providers/permissions intact; files: opencode.json; fixes: none
- [x] **1.2** Remove only the `mcp.servers.atlassian` entry from `deploy/opencode.json`, preserving the other nine servers (`codegraph`, `zai-web-reader`, `zai-web-search`, `next-devtools`, `markitdown`, `docling`, `chrome-devtools`, `playwright`, `nanobanana`)
    — **Why:** the deploy template's atlassian entry is `disabled: true` dead weight; the sibling servers are load-bearing for the deployed estate and must not move.
    — **Done when:** parsed JSON has 9 `mcp.servers` keys, none named `atlassian`, and all other top-level deploy keys are byte-identical.
    — **Consumers affected:** future `./deploy/setup.sh` runs stop writing the atlassian server into `~/.config/opencode/opencode.json` (existing user-level files keep whatever they have).
    — **Done:** deploy `mcp.servers.atlassian` removed; 9 sibling servers verified post-parse; files: deploy/opencode.json; fixes: none
- [x] **1.3** Remove the dead `"action": "atlassian*"` permission rule from `deploy/opencode.json`
    — **Why:** the rule references a server that 1.2 just removed; keeping it would ship a permission rule for a nonexistent server.
    — **Done when:** `grep -c 'atlassian' deploy/opencode.json` returns 0 and the adjacent `codegraph*`/`markitdown*`/`docling*` rules are untouched.
    — **Consumers affected:** OpenCode permission engine loses a rule that could no longer match anything.
    — **Done:** dead `atlassian*` rule removed; 86 remaining rules intact; files: deploy/opencode.json; fixes: none
- [x] **1.4** Replace the two atlassian bats assertions with removed-server assertions and update the file's atlassian commentary
    — **Why:** `mcp_count_atlassian_is_opt_in` and `mcp_count_root_atlassian_is_disabled_by_default` KeyError once the entries are gone; the file's own alpha-vantage precedent shows the removal-assertion pattern.
    — **Done when:** `bats tests/test_mcp_count_consistency.bats` is green with the new absence assertions in place.
    — **Consumers affected:** CI consistency gate keeps enforcing the estate after the removal.
    — **Done:** two absence assertions replace the opt-in ones (alpha-vantage precedent); consistency file 8/8 green; files: tests/test_mcp_count_consistency.bats; fixes: none
- [x] **1.5** Update the README MCP section: count 10→9, opt-in list drops atlassian (7→6), enablement example swaps to the markitdown full entry
    — **Why:** `mcp_count_opencode_json_is_consistent_across_docs` asserts README's "ships N" == computed config count; the list/example would teach a removed server.
    — **Done when:** README contains "ships 9 MCP server entries", no atlassian in the opt-in list, and the example uses markitdown.
    — **Consumers affected:** readers of the deploy docs; CI count gate.
    — **Done:** README ships-9 + 6-item opt-in list + markitdown example, 0 atlassian refs; files: README.md; fixes: none

### Phase 2: Verification & gate
- [x] **2.1** Validate both files parse and the diff touches only the two JSON files' atlassian blocks
    — **Why:** covers ACs 1–3: JSON validity, zero atlassian references, and proof no file outside the worktree (incl. user-level config) was touched.
    — **Done when:** `node -e "JSON.parse(...)"` exits 0 for both files, `grep -ri atlassian opencode.json deploy/opencode.json` is empty, and `git diff origin/dev --name-only` lists only `opencode.json` + `deploy/opencode.json` + `PLANS/`.
    — **Consumers affected:** none beyond Phase 1.
    — **Done:** both files parse, grep-atlassian 0/0, diff names only the two JSON files + PLANS/; files: none changed; fixes: none
- [x] **2.2** Run the exit gate (tier=full) and append its memo to `## Trace

LOG gate-scope: opencode.json/deploy-opencode.json are config-file critical-area anchors -> exit gate runs tier=full at step 2.2 on the identical implementation tree; phase evidence records then.
LOG discovery: no lint/typecheck/build/unit targets for JSON config in repo manifests; lint axis substituted with node JSON.parse on both files (closest executable check).`
    — **Why:** the pipeline's ticket exit gate is full-tier; Step 10a's PR body must cite the green memo line for the pushed SHA.
    — **Done when:** a `GATE <short-sha> tier=full` line exists in `## Trace

LOG gate-scope: opencode.json/deploy-opencode.json are config-file critical-area anchors -> exit gate runs tier=full at step 2.2 on the identical implementation tree; phase evidence records then.
LOG discovery: no lint/typecheck/build/unit targets for JSON config in repo manifests; lint axis substituted with node JSON.parse on both files (closest executable check).` for the implementation commit.
    — **Consumers affected:** Step 10a PR creation (cites the memo).
    — **Done:** exit gate green; memo appended below; files: PLANS/PLAN-709.md; fixes: none

## Technical Notes
Ticket #709: root file carries atlassian (mcp-remote form, sole server); deploy template carries it `disabled: true` beside nine active servers plus a dead `atlassian*` permission rule. Out of scope per the ticket: `deploy/setup.sh:4989` auth help text and README MCP listings (follow-up docs pass). Related: #699 (disable unused MCP servers by default).

## Dependencies
None — independent of the sibling cleanup tickets.

## Risks & Mitigation
- Nine sibling servers clobbered in the deploy template → 1.2's Done-when asserts the 9-key server set post-parse.
- Permission-rule damage → 1.3's Done-when asserts adjacent rules untouched.
- setup.sh drift (counts/help text) → acknowledged follow-up (AC 4); not a gate for this PR.

## Trace

LOG gate-scope: opencode.json/deploy-opencode.json are config-file critical-area anchors -> exit gate runs tier=full at step 2.2 on the identical implementation tree; phase evidence records then.
LOG discovery: no lint/typecheck/build/unit targets for JSON config in repo manifests; lint axis substituted with node JSON.parse on both files (closest executable check).

GATE 29478d97 tier=full lint=t typecheck=n.a build=- unit=- e2e=n.a

LOG arch-review (Step 7): Critical x3 — consistency gates keyed on atlassian (2 bats KeyErrors + README count 10 vs 9). Mode R relay round 1/2: user chose "Expand to keep CI green". Steps 1.4/1.5 added; setup.sh:4989 auth line stays in the docs pass (no gate asserts it).

LOG discovery-correction: unit runner = bats over tests/*.bats (not manifest-declared); full suite run post-expansion: 750 ok / 0 not ok, exit 0 (TAP at run artifact).

GATE 990d9443 tier=full lint=t typecheck=n.a build=- unit=t e2e=n.a

LOG rebase (10a): origin/dev moved (#715/#717) -> .gitignore negation conflict resolved (both lines kept), force-with-lease push 4ceddbd8; full gate re-run on rebased tree.

GATE 13a706e1 tier=full lint=t typecheck=n.a build=- unit=t e2e=n.a

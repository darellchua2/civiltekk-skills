---
name: civiltekk-skills-assistant
description: >-
  Recommends project skills; previews installs and manages catalog entries and
  MCP servers. Author, generalize, retire or audit entries. Not for org
  manifests (betekk-skills-assistant) or deploy-doc counts
  (civiltekk-documentation-sync-skill). Triggers: recommend project skills,
  find a skill, install skill, create skill, author agent, audit skills, de-specify skill.
license: Apache-2.0
compatibility: opencode
metadata:
  harness: "opencode"
  protocol: autoresearch-opt-in
category: OpenCode Meta
---

# CivilTekk Skills Assistant

One router for every job on the civiltekk catalog — its skills, subagents and
MCP servers — and on the `skills/` and `agents/` trees of a repo that
maintains them. Identify the task, run only the matched route's file, and
follow it.

Provenance: the install routes under `references/routes/` consolidate the two
former install assistants (#691); the catalog route's find / install /
maintain files predate that (#657 lineage in the route files).

## What I do

- Route any catalog job to exactly one route file (first match wins)
- Install, enable, update and remove skills, subagents and MCP servers behind a consent spine — never auto-install
- Author and edit skills and agents per the frontmatter contract
- Generalize a skill beyond its origin once its rule proves true in a second repo
- Retire or rename a catalog skill with a complete reference sweep, registry rebuild and re-derived counts
- Audit existing entries: frontmatter validity, bloat, redundancy, subagent suitability, duplication, token cost, citation drift

## When to use me

- "Install skill X", "add a subagent", "enable an MCP server", "what's installed", "update my skills", "remove skill X"
- "What skills fit this project?", "find a skill for X" — recommend without installing
- Creating or editing a skill, a `SKILL.md`, an agent or a subagent
- Generalizing or de-specifying a skill, or splitting an oversized body into a router
- Retiring, removing, renaming or deprecating a catalog skill
- Auditing all skills for consistency, overlap, bloat or token cost

## Route decision tree (first match wins)

1. Per-repo manifest or sync of org skills (a committed `.agents/*-skills.json` with pins)? → **not me** — `betekk-skills-assistant`
2. A standalone docs-and-counts sync after a skill-list change that is already made? → **not me** — `civiltekk-documentation-sync-skill` (the `retire` route re-derives counts as part of its own sweep)
3. Installing, enabling, updating or removing a catalog entry (skill, subagent, MCP server)? → **install** — read `references/routes/catalog.md` or `references/routes/mcp.md` per their Load-when lines
4. Authoring a new skill or agent, or editing one? → **create** — read `references/creation.md` + the variant side file it names
5. De-specifying, generalizing or splitting a skill beyond its origin? → **generalize** — read `references/generalize.md`
6. Retiring, removing, renaming or deprecating a skill? → **retire** — read `references/retire.md`
7. Finding a skill, browsing the catalog or recommending skills for a project? → **find** — read `references/routes/catalog.md` and follow its `find` route.
8. Anything else about existing skills (validate, scan, overlap, cost)? → **audit** — read `references/audit.md` and run its passes

## Side files (load rules)

| Read | When | Use |
|------|------|-----|
| `references/routes/catalog.md` | find or manage catalog entries | Catalog front door: the `find` / `install` / `maintain` sub-routes and the shared invariants |
| `references/routes/catalog/find.md`, `catalog/install.md`, `catalog/maintain.md` | the one sub-route `catalog.md` selects — never all three | Search and ranking; describe → dry-run → add → verify; inventory, `update`, `remove` |
| `references/routes/mcp.md` | route `install`, MCP servers | Inventory, precheck, enable (global pack or per-project entry), verify |
| `references/retire.md` | route `retire` | Successor decision, ordered sweep, registry rebuild, re-derived counts, installed-copy removal, proof greps |
| `references/creation.md` | route `create` | Artifact detection (agent vs skill) and the variant values file it loads |
| `references/authoring-skill.md`, `references/authoring-agent.md` | the variant `creation.md` selects | Skill frontmatter contract and lean standard; agent frontmatter, permissions and body structure |
| `references/generalize.md` | route `generalize` | The 9-detector decision tree, the second-repo evidence bar, the verification gate |
| `references/audit.md` | route `audit` | Validation, bloat, redundancy, subagent suitability, duplication matrix, token cost, citation drift, the audit report |

Route files open with their own **Load when / Skip when** lines. Never
preload every side file: exactly one route file enters context, plus the one
detail file a route table names.

## Consent spine (install routes)

- Dry-run before every write; show the resolved set (entry + transitive
  requirements) before the real add/enable.
- Global (user-scope) changes require consent; project scope is the default.
- `--no-deps` only on an explicit user ask — never proactively.
- Verify after applying (`opencode mcp list` / installer listing); report
  exact errors verbatim — no blind retries, no invented flags.
- Never hand-edit installed copies or global config — fix at the source repo,
  then `update`; the deploy script owns global config.

## Capability bindings

Interactive selection prompts.
- OpenCode: `question` tool (one question, 2–4 options, multiple allowed)
- Claude Code: `AskUserQuestion`
- Other/none: number the options in a plain reply and wait for the pick

Requires bash (git-bash/WSL on Windows) for the install, enable, verify and
retire steps; the inventory is plain Node.

## Hard rules

- Never advise enabling an MCP whose endpoints are not verifiable from the
  vendor's own docs (the Autodesk precedent, #554).
- Full-stack setup requests are a pointer, not an install: route to the deploy
  surface (`civiltekk-setup`); only the catalog route installs skills.
- Each route file owns its detail; this router never restates it.
- After any frontmatter change: `node installer/build-registry.mjs`, and
  commit the regenerated `registry.json` — never hand-edit it.
- Never invent frontmatter keys — unknown keys are silently ignored; emit
  only the keys the variant file lists.

## Gates

- Zero-preload: only the matched route file (+ the one detail file its table
  names) enters context.
- One ask per run when the route is ambiguous; a headless run never installs
  without an explicit ask.
- Report shape complete: the install routes report what changed, where
  (scope), verification output, skipped items and why; `retire` and `audit`
  report per their own file.
- After a route that changes the roster (create, retire, rename): registry
  rebuilt, counts re-derived, guards green.

## Iteration Protocol (opt-in)

**DO NOT execute any of the following unless `AUTORESEARCH_PROTOCOL=1` is set in your environment.** When unset, this skill behaves exactly as documented in all sections above; the Iteration Protocol block is descriptive only.

When `AUTORESEARCH_PROTOCOL=1`:

### Auto-detection
If invoked on an iterative task, prompt ONCE per session: "This looks iterative. Enable autoresearch protocol? (y/n)". Cache answer for session.

### Skill-specific patterns

Run the Citation drift audit pass in `references/audit.md`, unchanged. **Stuck detection:** 3 consecutive audits with same finding → escalate severity — see `autoresearch-skill/references/stuck-detection.md`.

### Citations
- `autoresearch-skill/references/evaluator-contract.md`
- `autoresearch-skill/references/stuck-detection.md`

### Imperative gating
When `AUTORESEARCH_PROTOCOL` is unset, this section is descriptive only. Default behavior is documented in all sections above.

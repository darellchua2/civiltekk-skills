# CivilTekk OpenCode & Claude Skills

A personal software-development skills collection — the agents, skills, and pipeline tooling I use daily — shared so you can take **a single skill** or adopt **the whole stack**.

- **77 ready-to-load skills + 33 specialist subagents**, natively targeting **OpenCode v2**
- **Same skills install to other harnesses**: Claude Code, Kimi Code, Kilo Code, and the cross-tool `~/.agents/` standard (Agent Skills open format)
- A **robust application-development pipeline**: ticket → PLAN → gated execution → review → merged PR, driven by a handful of slash commands

> **v2.0.0 upgrade?** See [`MIGRATION.md`](./MIGRATION.md) for breaking changes (stale agent cleanup, zip backup format, new `--rollback` / `--no-zip-backup` flags) and rollback instructions.

## Quick Start

From your project root, install one skill for OpenCode v2, Pi, or Antigravity:

```bash
npx github:darellchua2/civiltekk-opencode-claude-skills add civiltekk-skills-assistant --project .
```

Open a new session and ask: **“Which CivilTekk skills fit this project?”** The assistant reads the project and suggests up to three skills. It previews the dependencies and project destination before asking you to approve any additional install. Add `--dry-run` to preview the bootstrap itself.

[Browse skills by exact install ID](#skill-catalog) if you already know what you need. Presets and the full user-level deployment are in [Advanced installation](#installation).

## Daily-driver commands

These two commands carry most of my day-to-day flow. **Slash commands ship with every config deploy, but each needs its skill or subagent installed** (`--all`, `--select` or `npx … add <name>`). A single-skill `npx add` without a deploy gives you the skill, invoked by natural language, not the command.

| Command | What it does |
|---------|--------------|
| `/create-ticket` | Structured GitHub issue or JIRA ticket — platform detection, intake validation, labels. Ticket only: no branch, no PLAN, no execution. |
| `/run-plan` | Fully-automated per-phase PLAN execution with a tiered verification gate (scoped lint + typecheck + affected tests per phase; full gate on anchors and at exit), per-step traceability → commit → push; inline by default (subagent workers on explicit request). |

`/create-ticket` composes with the `worktree-pipeline-skill`: the command makes the ticket, then (say "run the worktree pipeline for #NNN") it goes to a merged PR.

**One execution flavor — inline by default**: `/run-plan` and the `worktree-pipeline-skill` execute fully in-session — zero subagents end to end (plan review — architecture via the `architecture-review-skill` decision tree —, execution via `plan-execution-skill --inline`, code review via `code-review-inline-skill`, and the PR route via the `civiltekk-pr-workflow-skill` create route all run in-session; the only deployed agent definitions still loaded as checklists are the Step 7 uiux reviewer and the requirements relay). Subagent orchestration (`plan-execution-skill` --gate workers) is an explicit opt-in on OpenCode — request it and, if its deps are missing, the run proceeds inline with a note. Plan-mode sessions get read-only `/worktree-pipeline-preview` — the same pipeline walked in preview mode (no worktree, no commits, no pushes, no PRs, no file writes); real execution runs from Build.

## Installation

Advanced options: install an exact catalog entry, select a project preset, or deploy the full stack.

| You want… | Route |
|-----------|-------|
| One skill/agent, no clone | `npx github:… add <name>` — the shadcn model (§1) |
| The whole stack, guided | `civiltekk-setup` — the TUI wizard: mode → provider → MCP packs → skills-and-subagents → skill profile → review → install (§2) |
| The whole stack, scripted/CI | `civiltekk-setup --quick --yes --all` (§2) |
| A curated set per project | `civiltekk-init --project . --preset <p>` (§3) |

### 1. Take one skill (or agent) — the shadcn model

Pick an exact ID from the [skill catalog](#skill-catalog). No clone needed; `npx` copies the skill into the requested scope. See [issue #304](https://github.com/darellchua2/civiltekk-opencode-claude-skills/issues/304).

```bash
npx github:darellchua2/civiltekk-opencode-claude-skills add <skill-id> --project .  # one project skill
npx github:darellchua2/civiltekk-opencode-claude-skills add <a>,<b>                 # several names at once
npx github:darellchua2/civiltekk-opencode-claude-skills add tdd-subagent             # agent + its required skills
npx github:darellchua2/civiltekk-opencode-claude-skills                              # bare = interactive TUI catalog
npx github:darellchua2/civiltekk-opencode-claude-skills remove code-principles-skill
```

`add` takes several names — space or comma separated (`add a b c`, `add a,b,c`) — and installs them all in one pass with their dependencies and one manifest update. All-or-nothing: if any name is unknown, nothing is installed and every unknown name is listed. (#831)

**Versioning & rollback** — `add` installs from the **latest release tag** by default, never an untagged moving tree: it clones that tag unless the running tree is a clean checkout of the tag commit, so a skill that exists only on `dev` needs `--ref dev`. Every installed skill dir carries a `.skill-source.json` provenance stamp (`source`, `ref`, `version`, `installedAt`, `files`), and `list installed` shows what you have vs. the latest release:

```bash
npx github:darellchua2/civiltekk-opencode-claude-skills add <skill>                 # latest vX.Y.Z release
npx github:darellchua2/civiltekk-opencode-claude-skills#v12.18.0 add <skill>        # pinned — rollback = older tag
npx github:darellchua2/civiltekk-opencode-claude-skills --ref dev add <skill>      # unreleased dev tree
npx github:darellchua2/civiltekk-opencode-claude-skills list installed              # installed vs latest + update marker
```

Upgrade = re-run `add` (idempotent overwrite); downgrade = same with an older `#vX.Y.Z`. Installs carry an exact ref even when the fetched release's own installer predates stamping — the current installer post-stamps provenance after the tagged install. (`--source .` installs from a local checkout for maintainers; in any git checkout of this repo `add` always installs that working tree — the latest-tag routing applies to npx installs, which have no `.git`.)

**Other harnesses** — skills follow the [Agent Skills](https://agentskills.io) open standard; `--target` controls the destination:

| Target | Destination | Notes |
|--------|-------------|-------|
| `opencode` (default) | `~/.config/opencode/{skills,agents}/` | Full opencode compat (model injection, strict-allowlist detection) |
| `auto` | all detected harness config roots | Probes `~/.config/opencode`, `~/.agents`, `~/.claude`, `~/.kimi-code`, `~/.config/kilo`, `~/.zcode`, `~/.copilot` — installs to every hit (`add` only; none found → error); `--dry-run` emits one aggregated JSON doc |
| `claude` | `~/.claude/skills/` · agents `~/.claude/agents/` | Skills verbatim (`model:` stripped); agents get additive `tools:`/`disallowedTools:` translation |
| `agents` | `~/.agents/{skills,agents}/` | Cross-tool shared dir — skills read by Kimi Code and pi, agents Kimi-only (pi has no agents concept); verbatim copies |
| `kimi` | `~/.kimi-code/{skills,agents}/` (user) · `.kimi-code/` (project) | Kimi Code native dirs; additive frontmatter translation |
| `kilo` | `~/.config/kilo/agent/` + `~/.kilo/skills/` (user) · `.kilo/` (project) | Kilo Code native dirs; additive `permission:`-map translation |
| `zcode` | `~/.zcode/{skills,agents}/` (user only) | ZCode dirs; additive `tools:`/`disallowedTools:` translation with ZCode deviations (subagent rules dropped — nesting ban; `tools:` omitted for skill-allow agents — exhaustive allowlists; `steps:`→`maxTurns:`). Project installs use the opencode target (Beta is user-level) |
| `copilot` | agents `~/.copilot/agents/` (user) · `.claude/agents/` (project) · skills `.github/skills/` (project) | Claude-format translation (same as `claude`); project dirs are the per-content-type documented VS Code workspace locations |
| `both` | opencode + Claude Code paths | Agents install to opencode only |

For the default target, `--project` uses `./.opencode/` for OpenCode configuration, agents and manifests. Skills go to `./.agents/skills/`, discovered by OpenCode v2, Pi and Antigravity. An OpenCode global copy with the same ID can take precedence; use a project `skills` source or remove the duplicate through its installer if you want the local copy to win. `--no-deps` skips declared skill prerequisites.

The catalog is also consumable via the ecosystem CLI: `npx skills add darellchua2/civiltekk-opencode-claude-skills` (skills only — project default, `-g` for global; no dependency resolution or agent installs). This installer mirrors its ergonomics: `-g`, `-y`, `-p`, `rm`, `list`, and `--target auto` all work; two divergences are deliberate — user scope is the default (not project), and installs are per-target copies (not symlinks) because targets apply model/permission translations.

### 2. Full deploy — config by default, the stack with `--all`

A deploy copies the config (`opencode.json` + `AGENTS.md`) and plugins to `~/.config/opencode/` and installs four PATH commands (`civiltekk-setup` to re-run the deploy from anywhere, `civiltekk-init` for project-scoped installs; `opencode-setup`/`opencode-init` remain as compat symlinks for existing scripts). **Skills and subagents install on request (#815):** a default, `--quick` or `--skills-only` run installs none — add `--all` for the full catalog, `--select` to pick items, or `npx … add <name>` for one. A re-run refreshes what is installed and never restores items deleted outside the installer; plugins and config still deploy by default, which keeps secret masking on.

```bash
civiltekk-setup                    # interactive — menu: 0 guided TUI wizard, or multi-pick: one base (1-3) + add-ons (5, 6, 8), e.g. 2,6 or 2,8 or 3,5,6
civiltekk-setup --quick --yes --all   # non-interactive: config + the full skill/subagent catalog, skip dependency checks
civiltekk-setup --from-plan plan.json   # execute a wizard-emitted install plan headlessly
# Windows: powershell -ExecutionPolicy Bypass -File .\deploy\setup.ps1 -Quick -Yes -All
# Windows cmd: deploy\setup.cmd -Quick -Yes -All   (forwards to setup.ps1)
# No clone? npx -p github:darellchua2/civiltekk-opencode-claude-skills civiltekk-setup --quick --yes --all
```

The **guided TUI wizard** (menu option 0, or `deploy/tui.mjs install-wizard`) walks mode → provider → MCP packs → skills-and-subagents (none · choose items · full catalog — none is the default) → skill profile with an OpenCode-style review screen showing the exact actions before anything runs (including each pack's runtime install command); it emits an `install-plan.json` that `--from-plan` executes — the wizard only collects decisions, setup.sh's plan executor is the single execution owner. The provider step defaults to **Keep my current models** (a fresh install gets the defaults): accepting it changes no model, and picking a preset is an explicit choice that does — #823. The classic multi-pick menu stays as the `--no-tui` fallback (#673): one base mode (1 quick / 2 config only / 3 full) plus any add-ons (5 PeonPing, 6 per-item picker, 8 full catalog) — `2,6` or `2,8` or `3,5,6`; `4` (CLI update) runs standalone; 6 and 8 together are rejected. The same combos are first-class flags: `--skills-only --select`, `--quick --all`, `--quick --peonping`. Pack installs need a working Python (`python3`/`python`/`py` — the Windows Store `python3` alias stub is detected and skipped over); setup prints a runtime-context banner (OS, invocation route, node/python versions) before it acts.

**Install policy (#729):** setup never fights an existing opencode — it classifies the binary (`standalone | npm | brew | other`) and reports the owning update path. Fresh machines get the official installer (`curl -fsSL https://opencode.ai/v2/install | bash`), which is node-version-independent and immune to nvm churn; npm stays as a fallback. `--install-desktop` adds OpenCode Desktop with an OS-gated command (Linux `.deb`/`.rpm` — no AppImage; macOS `.dmg`; Windows `.exe` download + instruction; WSL prints the Windows URL), and `--doctor` prints a print-only inventory of every opencode on the machine (nvm trees included) with exact cleanup commands.

Provider swap (Z.AI default): `./deploy/setup.sh --provider anthropic|openai|openrouter|zai` — agent models are tier-based and provider-agnostic (details in the collapsed reference below). Full flag table: `./deploy/setup.sh --help`, or the [collapsed reference](#full-setup-reference) at the end.

**Multi-agent detection (#573):** the deploy also probes which coding agents are installed (opencode, pi, codex, claude, kimi, kilo) and prints a found/missing table. With pi or codex present and a Z.AI key captured, it seeds a `zai` provider into `~/.pi/agent/models.json` (`apiKey` via `$ZAI_API_KEY` interpolation — key never stored) and `~/.codex/config.toml` (`env_key`; opt-in via `codex --profile zai`). The captured key itself is stored in opencode's own credential store via `opencode auth import` (#830) — auth.json alone is only read while opencode creates its database, so on machines where opencode has already run it never took effect; the store command keeps writing auth.json as the bootstrap for first runs and older opencode versions, repairs machines the bug bit from their auth.json, and never touches a credential the user added or selected (it prints the switch command instead). It then restarts the opencode background service so `{env:}` MCP substitution picks up the key — the fix for "the bashrc export never reached the MCP servers". The restart is TTY-gated (#767): interactive runs restart and announce it first; headless runs (tests, CI, agent-driven setup) print `opencode service restart` as a manual step instead of ever interrupting a live session. `OPENCODE_SETUP_RESTART=always|never` overrides the TTY detection — `always` only for deliberate automation that accepts interrupting live opencode sessions.

### 3. Per-project subset — presets

Not every project needs 33 agents + 77 skills. `civiltekk-init` installs a curated preset into `./.opencode/` (clean-slate isolation: deny-all-first on an empty repo; in a repo with its own `opencode.json` or skills the generated rules are allow-only, so the repo's own allows survive, #800; additive over a global deploy — it warns):

```bash
civiltekk-init --list categories                              # introspect (JSON)
civiltekk-init --expand review                                # preview the resolved set
civiltekk-init --project . --preset review --yes              # install
npx github:darellchua2/civiltekk-opencode-claude-skills --project . --preset review --yes   # no prior deploy needed
```

| Preset | Use for |
|--------|---------|
| `core` | Minimal baseline (explorer + civiltekk-git-commits, civiltekk-memory, codegraph) |
| `review` | Code quality gates (code/architecture/language reviewers + 21 skills) |
| `frontend` | Web frontend (Next.js/React/a11y + uiux-reviewer, responsive-audit) |
| `backend` | Server / devops-lite (Python/DB/API/security + language-reviewer) |
| `docs` | Document generation (documentation + coverage + office docs) |
| `devops` | Git / infra / release (repo-ops + opentofu-explorer) |
| `business` | BD / founder workflows (discovery → requirements → technical-design) |
| `research` | Autonomous loops (autoresearch ml/code/research; ml needs GPU) |
| `inline-workers` | Inline delegation family — `plan-execution-skill --inline` + the testing/linting/documentation/responsive-audit/code-review/requirements inline skills, the `architecture-review-skill` decision-tree reviewer, the `requirements-inline-skill` detection-gate delegate, and their knowledge-skill closure; companion to the inline-default `/run-plan` and the `worktree-pipeline-skill` |
| `cad` | CAD / robotics / hardware (cad-specialist + router skill + 5 capability siblings) |

## Directory structure

```
civiltekk-opencode-claude-skills/
├── skills/                      # 77 skill directories (source of truth)
├── agents/                      # 33 subagent .md files (source of truth)
├── plugins/                     # Local OpenCode plugins (vibeguard, ponytail, learnings, auto-continue, question-repair, location-keepalive, laya-guard)
│   └── vibeguard.config.json    # Secret-masking regex patterns
├── deploy/                      # User-space deployment (setup.sh = bins: civiltekk-setup (+opencode-setup compat); opencode.json = config source of truth)
├── installer/                   # npx installer (init.mjs = bin: opencode-skill; registry, tiers, presets)
├── tests/                       # bats test suite (guards counts, isolation, portability)
├── PLANS/                       # Execution plans per ticket (git-committed history)
├── LEARNINGS/                   # Legacy per-fix notes (this repo's own; no new entries — see civiltekk-memory-skill)
├── CHANGELOG.md                 # Release history (semantic-release generated)
├── CONTRIBUTING.md              # Contribution guide (skill/agent authoring)
├── MIGRATION.md                 # v1.x → v2.0 migration guide
└── THIRD_PARTY_LICENSES.md      # Vendored-skill attributions (MIT/Apache-2.0)
```

`skills/` and `agents/` are the single source of truth — edit there, then redeploy. Never edit deployed `~/.config/opencode/` copies. Every skill directory is fully self-contained (the `npx add` copy model — enforced by `tests/test_skill_isolation.bats`).

## Support & reporting issues

Both issue forms enforce a search-first attestation and structured fields — a complete report gets fixed faster:

- **[🐞 Bug report](https://github.com/darellchua2/civiltekk-opencode-claude-skills/issues/new?template=bug_report.yml)** — unexpected behavior or a broken feature
- **[🚀 Feature request](https://github.com/darellchua2/civiltekk-opencode-claude-skills/issues/new?template=feature_request.yml)** — new capability or enhancement

Blank issues are disabled; pick a template. Include your environment (OS, Node, opencode version, install method) for bugs.

Want to contribute a skill or agent? See [`CONTRIBUTING.md`](./CONTRIBUTING.md).

## Prerequisites

- **Node.js v20+** and npm (for the installer CLI, model resolver, and MCP servers — opencode itself installs node-independent via the official installer; setup checks Node and prints platform install hints, no nvm needed). The `--select` picker dashboard wants node ≥ 26.4 — below it the picker falls back to linear prompts; every other flow runs on 20+.
- An API key for your provider (Z.AI default; Anthropic/OpenAI/OpenRouter via `--provider`)
- **GitHub CLI** (`gh`) — recommended for ticket/PR flows (`gh auth login`)
- **ripgrep** (`rg`) — recommended, faster search; falls back to `grep`

---

# Deep reference

Everything below is detail you rarely need at first install — expanded on demand.

<details>
<summary><strong>Model resolution (v2.0) — tier-based, provider-agnostic</strong></summary>

Agent models are **tier-based and provider-agnostic**. Source agent files contain no hardcoded model — each agent is categorized into a tier (`reasoning` / `fast` / `docs` / `vision` / `long-context`) in `installer/agent-tiers.json`, and the concrete model is resolved at deploy time:

```bash
./deploy/setup.sh --provider anthropic      # or: openai, openrouter, zai (default)
./deploy/setup.sh --mix                     # mix providers per tier
./deploy/setup.sh --models-only             # re-resolve models only
```

Override precedence (highest first):

| File | Scope |
|------|-------|
| `<project>/.opencode/agent-overrides.json` | per-agent pin, project-local |
| `~/.config/opencode/agent-overrides.json` | per-agent pin, global |
| `<project>/.opencode/models.json` | tier map, project-local |
| `~/.config/opencode/models.json` | tier map, global (written by `--provider`) |
| `installer/models.default.json` | Z.AI defaults |

**Any model works — yours are kept (#823).** Setup validates no models and keeps no list: OpenCode and the provider decide what is valid, and a mistyped or retired model fails when the agent is first used instead of during setup. Each config slot (top-level `model`, `agents.explore.model`, `agents.general.model`) resolves as: an explicit choice for that slot (project map, `--provider`/`--mix` preset, your `models.json`) > the value already in your `opencode.json` > the repo default. A re-run without model options changes no model; a fresh install gets the defaults and no top-level `model`. Models may be a string or an object (`{providerID, model, variant}`) — either passes through untouched.

> **Vision tier (Z.AI):** `image-analyzer-subagent` + `error-resolver-subagent` + `uiux-reviewer-subagent` + `zai-media-subagent` run on `zai-coding-plan/glm-5.3-flash` (native multimodal — image/video/pdf input, 1M ctx). When native perception is unavailable, they fall back to the inline recipe embedded in `image-analyzer-subagent`, calling the same model via direct API. Requires `opencode auth login` (Z.AI) or `ZAI_API_KEY`.

| Tier | Use for |
|------|---------|
| `reasoning` | Correctness-critical: reviewers, repo-ops, tdd, migration, pptx, technical-design, discovery, requirements |
| `fast` | Exploratory/low-impact: explorer, testing, nextjs/cad/office specialists, document creators, pr-workflow, startup agents |
| `docs` | documentation, coverage |
| `long-context` | Large-context research/code loops: autoresearch-ml/code/research |
| `vision` | Native multimodal: image-analyzer, error-resolver, uiux-reviewer, zai-media |

See `AGENTS.md` § Subagent Model Tiering for the full table.
</details>

<details>
<summary><strong>MCP servers, provider packs, and skill profiles</strong></summary>

The configuration ships 9 MCP server entries. **3 are enabled by default:**

| Server | Type | Purpose |
|--------|------|---------|
| `codegraph` | local (npx) | Pre-indexed code knowledge graph |
| `zai-web-reader` | remote | Web page content extraction |
| `zai-web-search` | remote | Web search with cited results |

The remaining 6 ship `disabled: true` and are opt-in: `next-devtools` (Next.js DevTools), `markitdown` (document-to-Markdown, plugins off), `docling` (layout-aware extraction, ~3-4 GB), `chrome-devtools` (live Chrome automation, telemetry pre-disabled), `playwright` (logged-in web automation via accessibility snapshots), `nanobanana` (Google Nano Banana image generation; `GEMINI_API_KEY`). The last three are also available as provider packs (below).

To enable one for a single project, add it to the project's `opencode.json` as a **full entry** (v2 replaces `mcp.servers.<name>` atomically — a bare `{"disabled": false}` stub is inert):

```json
{ "mcp": { "servers": { "markitdown": { "type": "local", "command": ["markitdown-mcp"], "environment": { "MARKITDOWN_ENABLE_PLUGINS": "false" }, "disabled": false } } } }
```

Globally: set `"disabled": false` in `~/.config/opencode/opencode.json`, or use a provider pack. The `civiltekk-skills-assistant` (route `mcp`) is the guided front door: it inventories your servers, prechecks keys/browsers, and walks global `--enable-pack` or per-project enablement (the FULL server entry into the project's `opencode.json` — OpenCode's built-in `opencode` skill and https://opencode.ai/docs/ own the config merge semantics).

**Provider packs** — one flag flips a logical group ON at deploy time (packs are JSON partials in `deploy/packs/`):

| Pack | Servers enabled | Requires |
|------|----------------|----------|
| `markitdown` | markitdown | Python server (auto-installed by setup.sh) — needs a working `python3`/`python`/`py` on PATH (the Windows Store `python3` alias is detected and skipped over), and `%APPDATA%\Python\PythonXY\Scripts` on PATH for the console script |
| `docling` | docling | Python + `docling-mcp[local]` (~3-4 GB) — same PATH needs as markitdown |
| `nextjs` | next-devtools | A running Next.js dev server |
| `chrome-devtools` | chrome-devtools | Chrome stable (telemetry + CrUX pre-disabled) |
| `playwright` | playwright | npx (self-installs on first spawn) — logged-in web work via accessibility snapshots |
| `nanobanana` | nanobanana | `GEMINI_API_KEY` env var — Google Nano Banana image generation (4K, multi-reference editing) |

> **Troubleshooting:** `--enable-pack` fails with "no full definition" when the deployed config predates the pack — re-run `setup.sh` and answer **y** to the overwrite prompt (or re-copy `deploy/opencode.json`), then re-run the enable. Applies to `--dry-run` previews too.

> **Autodesk MCP policy (official-only):** no Autodesk MCP pack ships. The former pack pointed at `mcp.autodesk.com` endpoints that do not resolve. Autodesk MCP may only be re-admitted once an **official** Autodesk MCP server's connection details are verifiable from Autodesk's own documentation — the archived `autodesk-platform-services/aps-mcp-server-nodejs` sample (clone-based, archived 2026-05) does not qualify. Until then, use the Autodesk Platform Services REST APIs via the router's `aps` route (`cad-specialist-skill`).

```bash
./deploy/setup.sh --enable-pack markitdown,docling   # multiple packs, comma-separated
```

Default state of every pack is **OFF**. Design history: [issue #268](https://github.com/darellchua2/civiltekk-opencode-claude-skills/issues/268).

**Skill profiles** — deploy-time primary visibility (#333). Every allowed skill's `description` loads into the primary session at startup (~90 tokens each). Default deploy is **lean** (51 primary-visible skills + deny-all); subagents are profile-immune and all 77 catalog skills install on request — the ones on disk are the ones you installed (`--all`, `--select`, or `npx add`; a default deploy installs none, #815):

```bash
./deploy/setup.sh                     # default: lean
./deploy/setup.sh --skill-profile full  # shipped allowlist verbatim
./deploy/setup.ps1 -SkillProfile full   # Windows parity
```

> **Interim workaround (#481):** the 4 reviewer agents' 23-skill union is temporarily primary-visible in lean because opencode v2.0.11 ignores agent-frontmatter `skill` allows in child sessions ([upstream anomalyco/opencode#50149](https://github.com/anomalyco/opencode/issues/50149)). This note is the deferral record.

#### Installed a skill the primary session can't see?

Lean deploys carry a **skill deny-all-first allowlist**: every installed skill stays on disk, but the primary session can only invoke a skill that has an explicit allow rule. A freshly `npx … add`-ed skill is therefore on disk yet invisible to the primary session — subagents are profile-immune and keep full access.

Per-skill fix (the shipped file stays the source of truth):

```json
{ "action": "skill", "resource": "<skill-name>", "effect": "allow" }
```

Add that rule to `deploy/opencode.json`'s `permissions` array, then re-run `./deploy/setup.sh` and **accept the config copy** when prompted — stale allow rules are reconciled only on an accepted copy (declining keeps your existing config untouched). The wholesale alternative: `./deploy/setup.sh --skill-profile full` ships the allowlist verbatim.

Adding a skill **to this repo** touches five surfaces, not one — the deeper checklist lives in [`LEARNINGS/patterns/command-referenced-skills-need-deploy-allowlist-entries.md`](LEARNINGS/patterns/command-referenced-skills-need-deploy-allowlist-entries.md) and [`LEARNINGS/conventions/add-skill-deploy-checklist.md`](LEARNINGS/conventions/add-skill-deploy-checklist.md).

**Notes:**
- `filesystem` MCP is **permanently removed** — built-in `read`/`write`/`edit`/`glob`/`grep`/`bash` cover it; a filesystem MCP caused tool-selection ambiguity.
- Opt-in servers ship **telemetry pre-disabled**: chrome-devtools (`--no-usage-statistics`, `--no-performance-crux`, `--redact-network-headers`, update-check off) and next-devtools (`NEXT_TELEMETRY_DISABLED=1`). The enabled `zai-*` servers send data by design (that is their function); `codegraph` is purely local.
- `markitdown` runs the official PyPI server pinned `==0.0.1a7` with `MARKITDOWN_ENABLE_PLUGINS=false` — cloud extras present-but-dormant; residual: audio input uploads to Google Speech, YouTube URLs contact YouTube. Local file conversions make no network calls.
- `docling` is pinned to local conversion (`DOCLING_CONVERSION_MODE=local`).
- Every `npx -y <pkg>` first run hits the npm registry to download — not telemetry, but it is a phone-home; pre-install globally to avoid.
</details>

<details>
<summary><strong>Plugins — vibeguard, ponytail, learnings auto-inject, auto-continue, question repair, location keepalive, laya-guard</strong></summary>

Seven local plugins ship in `plugins/` — zero runtime npm dependencies, air-gap safe, active on OpenCode v2.

**Vibeguard (secret masking).** Masks `.env` secrets in provider-bound traffic via regex patterns (`vibeguard.config.json`); the LLM provider never sees plaintext values, tools receive real values at execution time. Verify with `OPENCODE_VIBEGUARD_DEBUG=1 opencode` (replace-counts > 0). Per-project keywords: uncommitted `./vibeguard.config.json` at project root (first config wins — re-include the global patterns). Residual risks (documented honestly): `/share` exports plaintext (never share sessions that processed secrets); no fail-closed if config is missing; session DB stores plaintext locally; MCP structured (non-string) output bypasses redaction. Prefer `$ENV_VAR` references over inline literals in everything you generate.

**Ponytail (minimal-code enforcement).** [Ponytail](https://github.com/DietrichGebert/ponytail) v4.10.0 (MIT, vendored) — the 7-rung "lazy senior dev" ladder (YAGNI → reuse → stdlib → native → installed dep → one-liner → minimum-that-works), injected into coding agents via a **scoped wrapper** (`plugins/opencode-ponytail-scoped.ts`): read-only/research agents skip injection; per-agent mode overrides via `PONYTAIL_AGENT_MODE_MAP`; `/ponytail lite|full|ultra|off` per session, `/ponytail default <mode>` persists under the opencode data dir. Skill-only installs ship the wrapper plugin alongside the ponytail skills (#533); non-opencode targets get a notice.

**Learnings auto-inject (deprecated, off by default).** When enabled, injects a compact manifest (~200-400 tokens) of `LEARNINGS/*.md` titles + paths into the system prompt at session start; the model `read()`s bodies on demand. Same off-set as ponytail (read-only agents). `/learnings`, `/learnings-on|off`, `/learnings-refresh`; `LEARNINGS_AUTOINJECT_DEFAULT=on` enables it globally. Env: `LEARNINGS_AUTOINJECT_DEFAULT` (off), `LEARNINGS_AUTOINJECT_USER` (off), `LEARNINGS_AUTOINJECT_MAX` (30). Kept only for repos that still run `LEARNINGS/` — `civiltekk-memory-skill` replaces per-fix notes with gates and two dated docs, and its retire route removes the directory and this plugin's config.

**Auto-continue v2.** Self-heals long-running sessions two ways: (1) transient provider errors (SSE timeouts, ECONNRESET, context overflow, tool-protocol failures) get a "continue" with exponential backoff at idle boundaries; (2) a busy-stall watchdog aborts sessions frozen "working" on a silent event stream (upstream #46310/#24900) after `OPENCODE_AUTO_CONTINUE_STALL_MS` (default 15 min; `0` disables) and resumes them the same way. Never aborts fresh-activity sessions, never resumes a user-cancelled session (ESC latch), hard cap 5 consecutive recoveries (reset by a real user message). Env prefix: `OPENCODE_AUTO_CONTINUE_*`.

**Question repair.** Normalizes malformed `question` tool payloads before the schema validator hard-fails (fills missing `label`/`description`/`question`/`header` from their counterparts, defaults `multiple`, drops beyond-repair items). Valid payloads pass through as the same reference. Debug: `OPENCODE_QUESTION_REPAIR_DEBUG=1` at server start.

**Location keepalive v2.** Protects actively-running sessions from OpenCode v2's 60-minute location TTL: the server evicts any location (per project directory) with no *durable* session event for 60 min and interrupts its running sessions — but streaming deltas and `session.tool.progress` are ephemeral, so a healthy agent inside a long silent tool or generation looks idle and dies mid-run with `reason: "inactivity"` (verified against v2.0.18: bulk same-second session interruptions matching `location services evicted` log lines). Every interval (default 30 min), each probe-confirmed busy session is PATCHed with its own unchanged title, publishing a durable `session.renamed` that resets the TTL; idle sessions are never touched, so idle locations still evict. Keep `OPENCODE_AUTO_CONTINUE_STALL_MS` (15 min default) below the keepalive interval so the auto-continue watchdog still wins races for true silent hangs. Env prefix: `OPENCODE_LOCATION_KEEPALIVE_*` (`ENABLED` on, `INTERVAL_MS` 30 min with a 90%-of-TTL clamp, `DEBUG` off).

**Laya-guard (local decision-model gate).** Shadow/enforce permission gate: the Laya 421M decision model (Apache-2.0, Convai Innovations) scores shell commands, edits to agent-instruction and CI surfaces ask by path rule, plus the advisory `laya_classify` tool for skill decision trees. Runs fully offline in a Node >= 24 sidecar (`~/.cache/laya-guard`, provisioned by setup.sh; `LAYA_GUARD_WARM=1` (or an interactive prompt at deploy time) pre-pulls the ~1.7 GB bundle). Ships in `shadow` mode — scores are logged in the background, never enforced; fail-closed by construction (missing answer = p(yes)=1). Read the log with `node ~/.config/opencode/plugins/laya-guard/summary.mjs <project>`. Config: first-wins `laya-guard.config.json`. See `plugins/laya-guard/README.md` (#671).

Attribution: `plugins/ATTRIBUTION.md`; skill-level attributions in `THIRD_PARTY_LICENSES.md`.
</details>

<a id="skill-catalog"></a>

<details>
<summary><strong>Skill catalog — 77 skills by category</strong></summary>

The link text is the install ID. Follow a link to read that skill’s instructions, or use the [catalog site](https://darellchua2.github.io/civiltekk-opencode-claude-skills/) to search descriptions.

Current count: **77** (history: 123 after the BT-142 pptx migration → consolidations and vendoring brought it to 146; 6 superseded skills were archived under `skills/_archived/` and removed in #563; the six ticket skills were consolidated into `ticketing-skill` in #599 — `npx … add ticket-creation-skill|git-issue-labeler-skill|git-issue-updater-skill|jira-git-integration-skill|jira-status-updater-skill|jira-ticket-labeler-skill` are removed, use `add ticketing-skill`; the two creation skills were consolidated into `civiltekk-opencode-creation-skill` in #603, then into `opencode-skills-maintainer-skill` in #721, which merged into `civiltekk-skills-assistant` in #747 — their `add` names are removed, use `add civiltekk-skills-assistant`; the two commits skills were consolidated into `civiltekk-git-commits-skill` in #603 — their `add` names are removed, use `add civiltekk-git-commits-skill`; the two context skills were consolidated into `civiltekk-context-optimization-skill` in #603 — their `add` names are removed, use `add civiltekk-context-optimization-skill`; the two documentation skills were consolidated into `civiltekk-documentation-sync-skill` in #603 — their `add` names are removed, use `add civiltekk-documentation-sync-skill`; the two startup docs skills were consolidated into `civiltekk-startup-docs-skill` in #603 — their `add` names are removed, use `add civiltekk-startup-docs-skill`; the three Python backend skills were consolidated into `civiltekk-python-backend-skill` in #603 — `npx … add python-backend-skill|python-packaging-skill|fastapi-pydantic-orm-patterns-skill` are removed, use `add civiltekk-python-backend-skill`; the two diagram skills were consolidated into `civiltekk-diagram-skill` in #603 — `npx … add ascii-diagram-creator-skill|mermaid-diagram-creator-skill` are removed, use `add civiltekk-diagram-skill`; the three ponytail skills were consolidated into `civiltekk-ponytail-audit-skill` in #603 — `npx … add ponytail-audit-skill|ponytail-review-skill|ponytail-debt-skill` are removed, use `add civiltekk-ponytail-audit-skill`; the two API skills were consolidated into `civiltekk-api-spec-skill` in #603 — `npx … add api-design-skill|openapi-contract-adherence-skill` are removed, use `add civiltekk-api-spec-skill`; the four React/TS quality skills were consolidated into `civiltekk-react-quality-skill` in #603 — `npx … add react-best-practices-skill|react-hooks-antipatterns-skill|react-render-antipatterns-skill|typescript-dry-principle-skill` are removed, use `add civiltekk-react-quality-skill`; the inline documentation and docstring skills were consolidated into `civiltekk-documentation-inline-skill` in #603 — `npx … add documentation-inline-skill|docstring-generator-skill` are removed, use `add civiltekk-documentation-inline-skill`; the two requirements skills were consolidated into `civiltekk-requirements-specs-skill` in #604 — `npx … add brd-creation-skill|srs-creation-skill` are removed, use `add civiltekk-requirements-specs-skill`; the four Next.js skills were consolidated into `civiltekk-nextjs-skill` in #604 — `npx … add nextjs-standard-setup-skill|nextjs-devtools-mcp-skill|nextjs-image-usage-skill|threejs-nextjs-skill` are removed, use `add civiltekk-nextjs-skill`; the four Z.AI media skills were consolidated into `civiltekk-zai-media-skill` in #604 — `npx … add zai-image-generation-skill|zai-video-skill|zai-asr-skill|zai-ocr-skill` are removed, use `add civiltekk-zai-media-skill`; the seven OpenTofu skills were consolidated into `civiltekk-opentofu-skill` in #604 — `npx … add opentofu-provider-setup-skill|opentofu-provisioning-workflow-skill|opentofu-aws-explorer-skill|opentofu-kubernetes-explorer-skill|opentofu-neon-explorer-skill|opentofu-keycloak-explorer-skill|opentofu-ecr-provision-skill` are removed, use `add civiltekk-opentofu-skill`; the two PR workflow skills were consolidated into `civiltekk-pr-workflow-skill` in #604 — `npx … add pr-creation-workflow-skill|pr-merge-workflow-skill` are removed, use `add civiltekk-pr-workflow-skill`; the three test-generation skills were consolidated into `civiltekk-test-generation-skill` in #604 — `npx … add test-generator-framework-skill|python-pytest-creator-skill|nextjs-unit-test-creator-skill` are removed, use `add civiltekk-test-generation-skill`; one cross-harness setup skill added in #654; one catalog install-assistant skill added in #657; the inline requirements delegate added in #641; the three betekk org-workflow skills (`dev-uat-promotion-skill`, `version-bump-standard-skill`, `git-branch-workflow-setup-skill`) moved to the betekk org catalog in #667 — install them from `npx github:betekk/betekk-skills add <name>` (`dev-uat-promotion-skill` is deleted there in betekk/betekk-skills#129 — batch promotion dispatches via `betekk-deploy-sequencing`, per-repo via `betekk-promotion-skill`); the three document-ladder skills were consolidated into `solution-docs-skill` in #689 — `npx … add civiltekk-requirements-specs-skill|technical-design-creation-skill|vision-creation-skill` are removed, use `add solution-docs-skill`; the seven code-principle skills were consolidated into `code-principles-skill` in #690 — `npx … add clean-code-skill|code-smells-skill|solid-principles-skill|design-patterns-skill|object-design-skill|complexity-management-skill|clean-architecture-skill` are removed, use `add code-principles-skill`; the two install-assistant skills were consolidated into `install-assistant-skill` in #691, which merged into `civiltekk-skills-assistant` in #747 — `npx … add mcp-install-assistant-skill|install-assistant-skill` is removed (the catalog assistant was never on npx), use `add civiltekk-skills-assistant`; one design-token-system skill added in #743; the two OpenCode meta skills and the migration subagent were retired in #822 — `add opencode-repo-setup-skill`, `add opencode-v2-migration-skill` and `add opencode-v2-migration-subagent` are removed — OpenCode's built-in `opencode` skill replaces them, and https://opencode.ai/docs/ covers other harnesses; the linting subagent was retired in #832 — `add linting-subagent` is removed, delegate lint work to `civiltekk-worker-subagent` told to load `linting-workflow-skill` (install both names with one `add`; on harnesses without subagents, lint inline).

| Category | Skills | Purpose |
|-----------|---------|---------|
| **Framework** (10) | [`civiltekk-test-generation-skill`](./skills/civiltekk-test-generation-skill/SKILL.md), [`linting-workflow-skill`](./skills/linting-workflow-skill/SKILL.md), [`civiltekk-pr-workflow-skill`](./skills/civiltekk-pr-workflow-skill/SKILL.md), [`error-resolver-workflow-skill`](./skills/error-resolver-workflow-skill/SKILL.md), [`tdd-workflow-skill`](./skills/tdd-workflow-skill/SKILL.md), [`frontend-design-skill`](./skills/frontend-design-skill/SKILL.md), [`uiux-review-skill`](./skills/uiux-review-skill/SKILL.md), [`civiltekk-api-spec-skill`](./skills/civiltekk-api-spec-skill/SKILL.md), [`performance-optimization-skill`](./skills/performance-optimization-skill/SKILL.md), [`solution-docs-skill`](./skills/solution-docs-skill/SKILL.md) | Generic workflows, testing patterns (one consolidated test-generation skill), UI design + review, API design, contract adherence, performance, and the solution document ladder (vision/BRD/SRS/technical-design behind one router) |
| **Office & Documents** (1) | [`office-document-router-skill`](./skills/office-document-router-skill/SKILL.md) | Router for Word/Excel/PowerPoint/PDF — creation, editing, extraction, forms, OCR, template pipelines, OOXML surgery, thumbnails, markitdown/docling extraction ladder |
| **Language-Specific** (3) | [`language-linting-skill`](./skills/language-linting-skill/SKILL.md), [`changelog-python-cliff-skill`](./skills/changelog-python-cliff-skill/SKILL.md), [`civiltekk-python-backend-skill`](./skills/civiltekk-python-backend-skill/SKILL.md) | Language-specific linting (Ruff/ESLint/Checkstyle/dotnet format), Python changelogs, and Python backend engineering — scaffolding, packaging, and production patterns (one consolidated skill) |
| **Framework-Specific** (5) | [`civiltekk-nextjs-skill`](./skills/civiltekk-nextjs-skill/SKILL.md), [`amplify-nextjs-deployment-skill`](./skills/amplify-nextjs-deployment-skill/SKILL.md), [`civiltekk-react-quality-skill`](./skills/civiltekk-react-quality-skill/SKILL.md), [`accessibility-a11y-skill`](./skills/accessibility-a11y-skill/SKILL.md), [`design-token-system-skill`](./skills/design-token-system-skill/SKILL.md) | Next.js 16, React 19, TypeScript, accessibility, design tokens, and AWS Amplify deployment — setup, runtime diagnosis, image usage, Three.js integration, and app architecture in one consolidated nextjs skill; React performance, hooks/render anti-patterns, and TypeScript DRY in one consolidated react-quality skill; design tokens, status tones with contrast floors, and cva as the single variant source |
| **Frontend Animation** (1) | [`gsap-skill`](./skills/gsap-skill/SKILL.md) | GSAP animation router — tweens/easing/stagger, timeline sequencing, ScrollTrigger, plugins, utils, React (`useGSAP`) and Vue/Svelte routes, performance. Consolidated from the official greensock/gsap-skills family (MIT) |
| **OpenCode Meta** (3) | [`civiltekk-skills-assistant`](./skills/civiltekk-skills-assistant/SKILL.md), [`civiltekk-documentation-sync-skill`](./skills/civiltekk-documentation-sync-skill/SKILL.md), [`browser-fallback-skill`](./skills/browser-fallback-skill/SKILL.md) | One router for the catalog (install/enable MCP + catalog entries with dry-run + consent, author skills and agents, audit, generalize, retire or rename), documentation sync + drift auditing (one consolidated doc-sync skill), managed-browser toolset fallback routing |
| **Harness Setup** (1) | [`civiltekk-coding-harness-setup-skill`](./skills/civiltekk-coding-harness-setup-skill/SKILL.md) | Cross-harness project parity — detects OpenCode v1/v2, pi, Claude Code, Codex and provisions the neutral `.agents/skills/` dir, canonical AGENTS.md with per-harness shims, per-harness config deltas, MCP only where supported |
| **OpenTofu** (1) | [`civiltekk-opentofu-skill`](./skills/civiltekk-opentofu-skill/SKILL.md) | Infrastructure as Code — provider setup + auth + state backends, plan→apply workflow and lifecycle/state discipline, AWS/Kubernetes/Neon/Keycloak exploration, and shared-module organization (one consolidated skill) |
| **Git/Workflow** (8) | [`civiltekk-diagram-skill`](./skills/civiltekk-diagram-skill/SKILL.md), [`ticketing-skill`](./skills/ticketing-skill/SKILL.md), [`plan-execution-skill`](./skills/plan-execution-skill/SKILL.md), [`worktree-pipeline-skill`](./skills/worktree-pipeline-skill/SKILL.md), [`wayfinder-skill`](./skills/wayfinder-skill/SKILL.md), [`gh-cli-setup-skill`](./skills/gh-cli-setup-skill/SKILL.md), [`civiltekk-git-commits-skill`](./skills/civiltekk-git-commits-skill/SKILL.md), [`semantic-release-convention-skill`](./skills/semantic-release-convention-skill/SKILL.md) | Diagrams (ASCII-to-image and Mermaid fenced blocks, one consolidated diagram skill), git operations, release conventions, version bumping, commit discipline — conventional format plus compact budgets (one consolidated commits skill), the full ticket lifecycle (create/classify/start/update/close on GitHub Issues or JIRA) via `/create-ticket`, fully-automated per-phase plan execution via `/run-plan` (inline workers by default; subagent workers on explicit request), the tracker-ticket-to-merged-PR worktree pipeline via the `worktree-pipeline-skill` (inline; say "run the worktree pipeline for #N"), and oversized-work planning as decision-ticket maps |
| **Documentation** (4) | [`coverage-readme-workflow-skill`](./skills/coverage-readme-workflow-skill/SKILL.md), [`unslop-skill`](./skills/unslop-skill/SKILL.md), [`technical-writing-skill`](./skills/technical-writing-skill/SKILL.md), [`civiltekk-documentation-inline-skill`](./skills/civiltekk-documentation-inline-skill/SKILL.md) | Documentation generation — per-language docstrings (PEP 257, Javadoc, JSDoc, XML) and the in-session docs delegate (one consolidated skill) |
| **Communication** (1) | [`email-drafter-skill`](./skills/email-drafter-skill/SKILL.md) | Business-email drafting — process, tone frames, slop checklist |
| **Academic & Research Writing** (1) | [`research-paper-generation-skill`](./skills/research-paper-generation-skill/SKILL.md) | Academic & research paper writing (Horseshoe Diagram Method, journal-submission formats; codebase→paper generation) |
| **Code Quality** (10) | [`code-principles-skill`](./skills/code-principles-skill/SKILL.md), [`deprecated-code-cleanup-skill`](./skills/deprecated-code-cleanup-skill/SKILL.md), [`blast-radius-skill`](./skills/blast-radius-skill/SKILL.md), [`civiltekk-ponytail-audit-skill`](./skills/civiltekk-ponytail-audit-skill/SKILL.md), [`language-review-checklists-skill`](./skills/language-review-checklists-skill/SKILL.md), [`reviewer-baseline-skill`](./skills/reviewer-baseline-skill/SKILL.md), [`testing-inline-skill`](./skills/testing-inline-skill/SKILL.md), [`linting-inline-skill`](./skills/linting-inline-skill/SKILL.md), [`code-review-inline-skill`](./skills/code-review-inline-skill/SKILL.md), [`architecture-review-skill`](./skills/architecture-review-skill/SKILL.md) | Code quality analysis (one principles router), patterns, @deprecated code cleanup, over-engineering audits and `ponytail:` debt ledgers (one consolidated ponytail skill), the inline testing/linting/code-review delegates, and the decision-tree architecture-review methodology |
| **Agent Optimization** (5) | [`civiltekk-memory-skill`](./skills/civiltekk-memory-skill/SKILL.md), [`eval-harness-skill`](./skills/eval-harness-skill/SKILL.md), [`verification-loop-skill`](./skills/verification-loop-skill/SKILL.md), [`search-first-skill`](./skills/search-first-skill/SKILL.md), [`civiltekk-context-optimization-skill`](./skills/civiltekk-context-optimization-skill/SKILL.md) | AI agent session optimization, research-first workflow, agent memory (gates + dated runbooks and decisions), context auditing and compaction strategy (one consolidated context skill), and agent debugging |
| **Autoresearch** (1) | [`autoresearch-skill`](./skills/autoresearch-skill/SKILL.md) | Autonomous research loops — code optimization (coverage/bundle/runtime), ML training (val_bpb, GPU), literature review — behind one router: mechanical {"pass":bool,"score":N} evaluator, 5-stage protocol, git-as-memory keep/revert, NEVER STOP directive |
| **Startup/Business** (2) | [`civiltekk-startup-docs-skill`](./skills/civiltekk-startup-docs-skill/SKILL.md), [`construction-bd-skill`](./skills/construction-bd-skill/SKILL.md) | Startup pitch decks and founder business documentation (one consolidated startup-docs skill), construction proposals |
| **Security** (2) | [`security-audit-skill`](./skills/security-audit-skill/SKILL.md), [`authentication-authorization-skill`](./skills/authentication-authorization-skill/SKILL.md) | Security auditing, vulnerability scanning, and auth implementation |
| **DevOps** (5) | [`docker-containerization-skill`](./skills/docker-containerization-skill/SKILL.md), [`monorepo-management-skill`](./skills/monorepo-management-skill/SKILL.md), [`database-migration-skill`](./skills/database-migration-skill/SKILL.md), [`logging-observability-skill`](./skills/logging-observability-skill/SKILL.md), [`aws-iac-safety-skill`](./skills/aws-iac-safety-skill/SKILL.md) | Containerization, monorepos, database migrations, observability, and IaC safety |
| **Planning & Alignment** (3) | [`grilling-skill`](./skills/grilling-skill/SKILL.md), [`domain-modeling-skill`](./skills/domain-modeling-skill/SKILL.md), [`requirements-inline-skill`](./skills/requirements-inline-skill/SKILL.md) | Relentless interview/grilling sessions, canonical domain-model capture, and the in-session requirements detection gate + Mode R/A delegate |
| **Responsive & Visual Testing** (3) | [`wireframer-skill`](./skills/wireframer-skill/SKILL.md), [`playwright-responsive-audit-skill`](./skills/playwright-responsive-audit-skill/SKILL.md), [`responsive-audit-inline-skill`](./skills/responsive-audit-inline-skill/SKILL.md) | Low-fidelity wireframes, Playwright-driven responsive UI audit + fix, and the in-session responsive audit delegate |
| **CAD & Hardware Design** (6) | [`cad-specialist-skill`](./skills/cad-specialist-skill/SKILL.md), [`cad-generation-skill`](./skills/cad-generation-skill/SKILL.md), [`cad-viewer-skill`](./skills/cad-viewer-skill/SKILL.md), [`cad-dxf-skill`](./skills/cad-dxf-skill/SKILL.md), [`cad-implicit-skill`](./skills/cad-implicit-skill/SKILL.md), [`cad-redraw-skill`](./skills/cad-redraw-skill/SKILL.md) | Router for robot descriptions (URDF/SRDF/SDF), G-code slicing, 3D printing, SendCutSend validation, step.parts catalog, Autodesk APS, Civil 3D, Open3D; parametric CAD (STEP/STL/3MF/GLB), DXF drawings, evidence-aware drawing redraw, implicit CAD, CAD Viewer previews |
| **Media Generation** (1) | [`civiltekk-zai-media-skill`](./skills/civiltekk-zai-media-skill/SKILL.md) | Z.AI media endpoints: text-to-image (GLM-Image), text/image-to-video (CogVideoX-3), audio transcription (GLM-ASR), layout-aware OCR (GLM-OCR) — artifacts saved to local files |

Browse live: the [GitHub Pages catalog](https://darellchua2.github.io/civiltekk-opencode-claude-skills/) (deployed on every `dev` push), or `civiltekk-init --list skills`.
</details>

<details>
<summary><strong>Agents — 33 subagents + 4 config-builtins</strong></summary>

33 agent `.md` files (plus 4 config-builtin agents defined in `opencode.json`: `build`, `plan`, `explore`, `general`). Highlights:

| Subagent | Purpose |
|----------|---------|
| **code-review-subagent** | Comprehensive code review (Code Quality skills, blast-radius evidence grading, ponytail lean lens) |
| **architecture-review-subagent** | Architecture and design patterns, call-graph analysis |
| **language-reviewer-subagent** | Multi-language review — Python, TS/JS, Go, Rust, Java |
| **pr-workflow-subagent** / **repo-ops-specialist-subagent** | PR creation / git + release operations |
| **tdd-subagent** / **testing-subagent** | TDD workflow / test generation |
| **nextjs-specialist-subagent** | Next.js 16 scaffolding + runtime diagnosis + audit |
| **docx/pptx/xlsx specialist subagents** | Office document pipelines (Word, PowerPoint, Excel) |
| **image-analyzer / zai-media / uiux-reviewer** | Vision tier — native multimodal analysis, media generation, 13-axis UI/UX review |
| **cad-specialist-subagent** | CAD/engineering/robotics — drives the cad-specialist-skill router |
| **discovery / requirements / technical-design specialists** | Discovery sessions → Vision docs; BRD/SRS drafting; technical design + ADRs |
| **autoresearch-ml/code/research subagents** | Autonomous loops (GPU training, code optimization, literature review) |
| **loop-operator-subagent** | Autonomous loop execution with self-correction |
| **opencode-tooling subagent** | Skills/agents/rules creation + doc sync |
| **startup-founder / startup-ceo / office-document routers** | Business operations routing hubs |
| **civiltekk-worker-subagent** | Generic worker — loads whichever skill the caller names and follows it (lint runs: `linting-workflow-skill`) |

**Worker or named subagent?** Spawn `civiltekk-worker-subagent` with a named skill for routine work the lean profile blocks for the main session. Use a named specialist subagent when its enforced limits must hold (reviewers, which get no write access) or when a different model tier is required — the worker always runs on the `fast` tier and cannot launch other subagents.

Some subagents recognize natural-language triggers (e.g. "create pr", "pitch deck", "design review", "PowerPoint") — the trigger surface is each agent's `description` frontmatter in `agents/*.md`; per-class model assignments and delegation guidance: `AGENTS.md` § Subagent Model Tiering.

**Subagent nesting:** the shipped config (`deploy/opencode.json`) sets `subagent_depth: 3` (opencode default is 1) — required for the autoresearch delegation chains. Each level multiplies token cost; lower to 2 for tighter runs.

**Iteration protocol (opt-in):** a 5-stage autoresearch loop (Understand → Hypothesize → Experiment → Evaluate → Log) that 22 skills can opt into — off by default; enable via `AUTORESEARCH_PROTOCOL=1`. Retrofitted skills emit mechanical `{"pass":bool,"score":N}` output and auto-revert failed experiments. Safety: `skills/autoresearch-core-skill/references/iteration-safety.md`.
</details>

<details>
<summary><strong>Agent memory — gates + dated runbooks and decisions</strong></summary>

`civiltekk-memory-skill` is the single source for where a lesson lives. At the end of a non-trivial fix, exactly one of four outcomes applies:

| Surface | Holds | Found how |
|---------|-------|-----------|
| Gate skills | What must always apply | Auto-load with the task |
| `docs/runbooks.md` | Environment incidents and their fix | Read when the task touches that area |
| `docs/decisions.md` | Decisions with a why | Read when the task touches that area |
| Nothing | Routine fixes — the diff already says it | — |

Both docs are newest first; every entry carries `Created: YYYY-MM-DD`, and an entry a newer one replaces gets `Superseded-by:` instead of being overwritten. A runbook or decision needed a second time is promoted into a gate. No new `LEARNINGS/` files are written.

**Legacy `LEARNINGS/`.** The learnings auto-inject plugin is kept, deprecated and off by default, only for repos that still run `LEARNINGS/`; `setup.sh` no longer sets up a user-level `~/.config/opencode/learnings/` directory. Retire such a directory with the skill's retire route; see `MIGRATION.md`.
</details>

<details>
<summary><strong>CodeGraph — pre-indexed code knowledge graph</strong></summary>

[CodeGraph](https://github.com/colbymchenry/codegraph) is a local SQLite knowledge-graph MCP server: symbol relationships, call graphs, and code structure instantly instead of grep/glob/Read chains.

| Metric | Without | With |
|--------|---------|------|
| Tool calls per exploration | 30-50+ | 1-6 |
| Exploration time | 1-2 min | 15-35 s |
| API key required | — | No (100% local) |

Per-project init (required before tools work): `codegraph init -i` → creates `.codegraph/` (gitignore it); a watcher auto-syncs. 19+ languages. Beneficiaries: `explore` (built-in), code-review (`codegraph_impact`), architecture-review (call graphs), testing (affected tests).
</details>

<details>
<summary><strong>Language Server Protocol (LSP)</strong></summary>

OpenCode v1 shipped native LSP (~30 servers) feeding diagnostics into the agent loop. **OpenCode v2 accepts `lsp` config but does not run language servers or produce diagnostics** — the block is inert; rely on the project's lint/typecheck/compiler commands (this repo's verification gates already work that way).

LSP is deliberately NOT enabled in the distributed config — this repository is a configuration distributor with no application code to diagnose. To enable in a target project: `"lsp": true` or selective (`{"lsp": {"typescript": {"disabled": false}}}`) in the project's `opencode.json`. Built-ins include tsserver, pyright, rust-analyzer, gopls, clangd, jdtls, terraform-ls. Set `OPENCODE_DISABLE_LSP_DOWNLOAD=true` to prevent auto-downloads (V1-era).
</details>

<details>
<summary><strong>Skill portability contract</strong></summary>

Skills ship to multiple harness targets and operating systems. Three conventions (rules 1–2 enforced by `tests/test_portability.bats`):

1. **Capability-binding blocks** — harness-specific mechanisms (background shells, interactive prompts, subagent delegation) are written with per-harness rows plus a portable fallback; agents self-select their row.
2. **Portability metadata** — `metadata.os: "linux, macos"` and `metadata.harness: "opencode"` in skill frontmatter; the installer warns when target or platform doesn't match.
3. **Bash rule** — shell snippets state `Requires bash (git-bash/WSL on Windows)` or use a `node -e` one-liner.

Full contract: `AGENTS.md` § Portability contract.
</details>

<details>
<summary><strong>Testing &amp; development recipes</strong></summary>

Test installer changes without touching your real `~/.config/opencode/`:

```bash
git clone https://github.com/darellchua2/civiltekk-opencode-claude-skills
node installer/init.mjs add tdd-subagent --dry-run     # 1. preview, write nothing
npm link && opencode-skill add code-principles-skill --dry-run && npm unlink -g   # 2. real bin
npx github:darellchua2/civiltekk-opencode-claude-skills#feat/my-branch add X --dry-run   # 3. branch via npx
HOME="$(mktemp -d)" node installer/init.mjs add tdd-workflow-skill --yes             # 4. sandboxed HOME
bats tests/update.bats                                # 5. CI safety (--yes/--dry-run only)
```

**Downstream template:** [installer/templates/api-quality/](./installer/templates/api-quality/) — a Redocly lint ruleset + pre-commit hook enforcing OpenAPI authoring quality for repos this config's API skills work against (see its README for adoption).

Update installed content without a full setup rerun:

```bash
npx github:darellchua2/civiltekk-opencode-claude-skills update          # re-copy changed entries
npx github:darellchua2/civiltekk-opencode-claude-skills update --prune  # also remove registry-removed entries
```

**Redeploy contract:** `setup.sh --yes` refreshes what is installed — `--all` re-copies the whole catalog from source; a default re-run (no `--all`, no `--select`) runs the installer's `update --prune` arm: installed entries whose source changed are refreshed in place, entries removed from this repo's registry are pruned, and items deleted outside the installer are reported as `missing` (never restored — clear the stale records with `setup.sh --uninstall missing`, or bring the files back with `--all`/`--select`). Existing skills/agents snapshot to the backup dir's `content-backup/` first — restore via the rollback flow. `--select` deploys also converge: a `prune-registry-removed` step runs `init.mjs prune` after the selected groups land, removing entries whose names left this repo and reporting them in the deploy output (#610). Manual convergence for any scope remains `update --prune` (or `init.mjs prune` for the registry-removed-only predicate).

**Uninstalling (#816):** `setup.sh --uninstall a,b --yes` (or the interactive picker via bare `--uninstall` on a TTY, or menu option 7) removes installer-added skills, agents and plugins. It lists only items the installer recorded (a hand-made skill dir is never offered), warns when a remaining item needs a selected one (`--list removable` on `civiltekk-init` shows the same inventory as JSON), takes a full backup of `~/.config/opencode` plus the manifest before deleting anything, and confirms with default **no**. Nothing is removed unless the verified backup succeeded; roll back with `--rollback latest`. Plugin companions are removed with their plugin only when nothing remaining needs them; user-editable config (`vibeguard.config.json`) is left in place, and since plugins install by default, a normal setup run puts plugins back. CLI equivalent: `civiltekk-init remove <name...>` (several names, space or comma separated; `remove missing` clears records whose files are already gone).

Environment variable persistence: macOS/Linux writes shell rc; Windows uses `setx` / `$PROFILE` (Git Bash / PowerShell respectively).
</details>

#### Full setup reference

<details>
<summary><strong>Full setup reference — every flag</strong></summary>

Two setup scripts: `setup.sh` (macOS/Linux/WSL/Git Bash — full feature set) and `setup.ps1` (Windows — thin launcher forwarding to setup.sh via Git-Bash/WSL).

| Option (bash) | Option (PowerShell) | Description |
|----------------|----------------------|-------------|
| `--quick` | `-Quick` | Copy config only (skip dependency checks); add `--all` for the catalog |
| `--skills-only` | `-SkillsOnly` | Config-only deploy (requires @opencode/cli installed); formerly "skills-only" — skills now install on request |
| `--all` | `-All` | Install the full skill and subagent catalog (config-deploy modes; default installs none — re-runs refresh installed items, never restore deleted ones) |
| `--update` | `-Update` | Update OpenCode CLI to latest |
| `--dry-run` | `-DryRun` | Preview all actions without changes |
| `--yes` | `-Yes` | Auto-accept all prompts |
| `-v, --verbose` | `-Verbose` | Enable detailed debug logging |
| `--rollback [TARGET]` | `-RollbackTarget <T>` | Restore from a previous backup: `list`, `latest`, `TIMESTAMP`, or `VERSION`. Pre-rollback safety backup first |
| `--uninstall [NAMES]` | `-UninstallItems <csv>` | Remove installer-added skills, agents and plugins. NAMES comma/space separated (`a,b`) or omit for the interactive picker (TTY). Confirms with default no, takes a full backup, warns when a remaining item needs a selected one; `--yes` skips the prompt (names required). Roll back via `--rollback latest` |
| `--no-zip-backup` | `-NoZipBackup` | Skip zip archive creation |
| `--keep-backups <N>` | `-KeepBackups <N>` | Keep N most recent backups (default 5; 0 = all deleted; negative = keep all) |
| `--provider <p>` | `-Provider <p>` | Swap provider (zai\|anthropic\|openai\|openrouter) |
| `--preset <name>` | `-Preset <name>` | Restore a saved preset (models.json; deploy-plan.json only consumed together with `--select`) |
| `--save-preset <name>` | `-SavePreset <name>` | Save models.json + deploy-plan.json as a named preset |
| `--list-items` | `-ListItems` | Dump the deploy item catalog (skills/agents/…) |
| `--select` | `-Select` | Pick deploy items interactively per item (emits a deploy plan) |
| `-P, --peonping` | `-Peonping` | Install PeonPing sound notifications only |
| `--install-desktop` | `-InstallDesktop` | Install OpenCode Desktop (OS-gated: Linux .deb/.rpm — no AppImage, macOS .dmg, Windows .exe download; WSL prints the Windows URL) |
| `--doctor` | `-Doctor` | Inventory every opencode install (print-only): flavor/version/PATH-owner table + cleanup commands |
| `-A, --enable-auto-update` | `-EnableAutoUpdate` | (removed) accepted no-op — schedule updates externally, e.g. cron |
| `-D, --disable-auto-update` | `-DisableAutoUpdate` | Disable automatic updates |
| `-S, --schedule-update <s>` | `-ScheduleUpdate <s>` | Set update-check frequency: daily, weekly, monthly, manual (default) |
| `-C, --check-update` | `-CheckUpdate` | Check for available updates without installing |
| `--mix` | `-Mix` | Mix providers per tier |
| `--models-only` | `-ModelsOnly` | Re-resolve models only |
| `--migrate` | `-Migrate` | Run v1.x → v2.0 migration |
| `--force` | `-Force` | Re-resolve, ignoring preserved hand-edits |
| `--enable-pack <p>` | `-EnablePack <p>` | Provider packs (see MCP section); each pack's JSON `install` block declares its runtime (pip/npm) — new packs need no setup.sh edits |
| `--from-plan <file>` | `-FromPlan <file>` | Execute a wizard-emitted install-plan.json (TUI collects decisions, the plan executor runs them) — #677 |
| `--no-tui` | `-NoTui` | Hide the guided-setup wizard option in the interactive menu (classic menu only) |
| `--skill-profile <p>` | `-SkillProfile <p>` | lean (default) \| full |
| `--help` | `-Help` | Detailed help + examples |

Subcommands (aliases over the flags): `install \| update \| rollback \| uninstall \| peonping \| plan`

**What setup does:** copies `deploy/.AGENTS.md` → `~/.config/opencode/AGENTS.md`; with `--all` copies the full `skills/` + `agents/` catalog (default: none — `--select` for picks, `npx … add <name>` for one); copies `deploy/opencode.json` → `~/.config/opencode/opencode.json` (single source of truth — v2 reads only `opencode.json`/`opencode.jsonc`; a coexisting `opencode.jsonc` is parked as `.legacy-ignored`, never deleted); backs up before overwriting. Installed `civiltekk-setup` (+`opencode-setup` compat) symlinks back to the clone it deployed from — edit files there, re-run here.

**Your own `AGENTS.md` rules survive deploys (#794).** The installed file wraps the shipped rules in `<!-- civiltekk:begin -->` / `<!-- civiltekk:end -->` markers; setup updates only the section between the markers and never touches text outside them — add your own instructions above or below and they stay byte-identical across deploys. On an older, unmarked file setup offers a one-time migration (prompt, default yes, backup first): previously shipped sections are replaced, your text is kept after the end marker.
</details>

## License

Apache-2.0 — see [`LICENSE`](./LICENSE). Vendored skills carry their own attributions in [`THIRD_PARTY_LICENSES.md`](./THIRD_PARTY_LICENSES.md).

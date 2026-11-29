# Step 2 — Ask (question tool)

> **Load rule:** when Step 2 runs: batching the question round. Carries the ask mechanics and payload shapes.

## Step 2 — Ask (question tool)

> Harness binding (§Portability contract): OpenCode — `question` tool. Claude Code — `AskUserQuestion`. Other/none — print the menu in a plain reply and wait; non-interactive → skip extras, apply defaults.

One multi-select question + one yes/no per extra. Options are built from the detection table — only show servers with a detected signal plus the general opt-in list:

**MCP enables** (any of):
- `atlassian` — Jira/Confluence tools (~5–6.5k tok/session when enabled; see caveats below)
- markitdown / docling / chrome-devtools / next-devtools / playwright / nanobanana — via global `--enable-pack` if not already enabled (nanobanana needs `GEMINI_API_KEY`)

**Extras**:
- "Initialize CodeGraph index? (`codegraph init -i`)" — only if `.codegraph/` absent and repo is code-heavy; on accept, also append the CodeGraph rule block (below) to `<repo>/AGENTS.md`
- "Append the LSP rule block to AGENTS.md?" — offer when a built-in LSP server matches the repo language (TS/JS → `typescript`+`eslint`; Python → `pyright`)
- "Scaffold a minimal project AGENTS.md?" — repo rules only; NO MCP prose (that belongs to config + this skill)
- "Scaffold GitHub issue templates? (bug report + feature request forms + chooser config)" — offer when the detection table signals a GitHub repo without `.github/ISSUE_TEMPLATE/`; copies `bug_report.yml`, `feature_request.yml`, `config.yml` from the installed `ticketing-skill/templates/` dir into `<repo>/.github/ISSUE_TEMPLATE/`. Create-if-absent ONLY — an existing file is skipped and reported, never overwritten. Source templates dir absent (per-skill install without `ticketing-skill`) → skip the offer with a note (mirrors the CodeGraph soft-skip). These are git-tracked repo files — they never touch `opencode.json`.
- "Pin built-in agent models?" — group multi-select: hidden maintenance (`title`, `summary`, `compaction` — they inherit the session model and run constantly, the cheapest cost trim) / subagents (`explore`, `general`) / all five / no. Never offer `build`/`plan` (session-selected models). Declined → skip silently.

**Model-pin intake** (only when the pin extra is accepted) — two more questions:

1. Per chosen group, one free-form `provider/model[#variant]` input (the question tool's own-answer field). Validate: must contain `/`; reject otherwise and re-ask. NEVER hardcode or suggest model IDs — the skill ships no model inventory (see Governance); the user supplies current values.
2. "Where should the pins live?" — **Project** `<repo>/opencode.json` (recommended: versioned with the repo, project-wins merge, other repos unaffected) / **Global** `~/.config/opencode/opencode.json` (all projects). Global is this skill's ONLY sanctioned global write — backup-then-merge per Step 3, never silent.

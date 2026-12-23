---
name: linting-workflow-skill
description: "Lint execution workflow — detect configs, run linters, auto-fix, resolve errors across languages. Triggers: lint, auto-fix lint. Per-language rules and configs: language-linting-skill; executor: civiltekk-worker-subagent told to load this skill, inline where there are no subagents. Gate sequence and pass semantics: verification-loop-skill."
license: Apache-2.0
compatibility: opencode
metadata:
  protocol: autoresearch-opt-in
  opencode/autoinvoke: false
category: Framework
---

## What I do

Generic linting workflow for multiple languages: detect project languages and
linter configuration, run linting and apply auto-fix when available, guide
resolution of linting errors, verify fixes — commit only when asked.

## Steps

### Step 1: Detect Language and Linter

**Detection** (file extensions + manifests):
- `package.json` + `tsconfig.json` → TypeScript (ESLint)
- `package.json` → JavaScript (ESLint)
- `pyproject.toml` / `requirements.txt` → Python (Ruff)
- `go.mod` → Go (golint/golangci-lint)
- `Gemfile` → Ruby (RuboCop)
- `.java` + `pom.xml` / `build.gradle` → Java (Checkstyle, SpotBugs, PMD; `spring-javaformat` for Spring)
- `.cs` + `.csproj` / `.sln` → C# (`dotnet format`, Roslyn/StyleCop analyzers)

**Configuration files**: ESLint `eslint.config.*`, `.eslintrc.*`; Ruff
`pyproject.toml`, `ruff.toml`; Checkstyle `checkstyle.xml`; C# severity via
`.editorconfig`. Per-language rules, commands, and error-code tables:
`language-linting-skill` (the source of truth) — load it, don't copy a table.

**Several languages in one repo**: detect all of them first, lint each
language's files with its own linter, then merge into one report with
per-language totals; flag shared-config conflicts (`editorconfig`, `prettier`).

### Step 2: Detect Package Manager

npm/yarn/pnpm via `package-lock.json`/`yarn.lock`/`pnpm-lock.yaml` →
`<pm> run <script>`; Poetry via `pyproject.toml` → `poetry run <script>`;
pip via `requirements.txt` → direct command.

### Step 3: Run Linting

`npm run lint` / `npx eslint .`; `ruff check .` / `poetry run ruff check .`.
Java and C# commands: `language-linting-skill` §Command matrix.

### Step 4: Apply Auto-Fix

**Scope guard**: files the caller asked you to lint and fix are approved
even with uncommitted changes; other files with uncommitted changes are
reported, not auto-fixed, unless the caller approves.

**Auto-fix**: `npm run lint -- --fix`, `npx prettier --write .`,
`ruff check . --fix`, `black .` — they cover style violations, unused
variables/imports, simple syntax issues, formatting. Re-run the linter after
auto-fix to confirm resolution.

### Step 5: Fix Remaining Errors

**Severity** (classify every finding):

| Severity | Meaning | Action |
|----------|---------|--------|
| ERROR | Code will fail or has bugs | Must fix before merge |
| WARNING | Potential issues or bad patterns | Should fix, can defer |
| INFO | Style/suggestions | Optional improvement |

**Resolution workflow**: fix remaining errors incrementally (syntax → style
→ bugs → deprecations → types → docstrings), re-run linting after each
batch, use error messages for guidance. Don't disable rules as a workaround.

### Step 6: Verify and Commit

Re-run linting after manual fixes. Commit only when asked — stage exactly
the files you linted (`git add <linted files>`, then
`git commit -m "fix(lint): resolve linting errors"`).

## Report format

Report results as one block: Files Analyzed (per language, N files),
Auto-Fixes Applied (`<file>: <fixes>`), Remaining Issues by severity
(ERROR/WARNING/INFO, one bullet per finding: `<file:line> <rule> -
<message>`), and Summary totals (total issues E:W:I, auto-fixed, manual
fixes needed). Leave empty sections out.

## Guardrails

- Bash is for lint tooling only: run linters/formatters and their auto-fix
  passes; never touch `.env` files or anything outside the lint task.
- Do not install global tooling; add a dev dependency only when asked. A
  missing linter or skill is reported, not worked around.
- Create or change linter config only when asked — a missing config is a
  finding, not a prompt to write one.

## Iteration Protocol (opt-in)

**DO NOT execute any of the following unless `AUTORESEARCH_PROTOCOL=1` is set in your environment.** When unset, this skill behaves exactly as documented in all sections above; the Iteration Protocol block is descriptive only.

When `AUTORESEARCH_PROTOCOL=1`:

1. **Gate check**: confirm env var is set; if unset, follow default behavior above.
2. **Auto-detection**: if this skill is invoked on a task that looks iterative (multiple cycles expected), prompt ONCE per session: "This looks iterative. Enable autoresearch protocol? (y/n)". On "y", continue; on "n", default behavior. Cache the answer for the session.
3. **5-stage loop**: cycle Understand → Hypothesize → Experiment → Evaluate → Log & Iterate. See `autoresearch-skill/SKILL.md`.
4. **Evaluator contract**: emit `{"pass":bool,"score":N}` JSON from a mechanical evaluator. Pass determines keep/revert; score logged to `linting-results.tsv`. See `autoresearch-skill/references/evaluator-contract.md`.
5. **Stuck detection**: 3 consecutive non-improving iterations → strategy pivot; 5 consecutive → paradigm shift. See `autoresearch-skill/references/stuck-detection.md`.
6. **Audit trail**: append every iteration to `linting-results.tsv` (8-column: iteration, commit, metric, delta, status, description, timestamp, evaluator_output). See `autoresearch-skill/references/audit-trail.md`.
7. **Crash recovery**: syntax errors → fix immediately (don't count); runtime → max 3 fix attempts then skip; timeout → revert + log; OOM → smaller variant. See `autoresearch-skill/references/crash-recovery.md`.
8. **Git-as-memory**: commit before each verify; auto-revert (`git reset --hard HEAD~1`) on `pass:false`.
9. **Iteration safety**: bounded-by-default (`Iterations: 25`); safety blocks `.env`, `node_modules/`, `rm -rf`, `git push --force`. See `autoresearch-skill/references/iteration-safety.md`.

### Skill-specific override

**Stuck detection + crash recovery.** 3 consecutive iterations without reducing lint-error-count → pivot to a different rule category (e.g., from `E` to `W`, or from style to type). Crash recovery: syntax errors introduced by auto-fix → revert immediately (don't count as iteration); rule conflicts → skip rule, log to `linting-results.tsv`.

### Max iterations
- Default: 25 iterations
- Hard cap: 100 (explicit `Iterations: unlimited` overrides)

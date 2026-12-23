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

I provide a generic linting workflow for multiple languages:
- Detect project languages and linter configuration
- Run linting and apply auto-fix when available
- Guide resolution of linting errors
- Verify fixes; commit only when asked

## When to use me

Use when:
- Linting code before committing or PRs
- Building workflow skills with code quality checks
- Need consistent linting across multiple languages

This is a **framework skill** - provides linting logic that other skills extend.

## Who runs me

Delegating harnesses spawn `civiltekk-worker-subagent`, tell it to load this
skill by name, and hand it the lint task. Install both first: the worker
allows every skill by wildcard, so installing it installs no skills — the
delegation must say which skill to load.
- OpenCode / Claude Code: subagent tool → `civiltekk-worker-subagent` + this skill
- Other/none: run the steps below in this session. Every step works without a
  worker; a missing worker or skill is never a blocker — use the project's own
  lint commands.

## Steps

### Step 1: Detect Language and Linter

**Detection** (file extensions + manifests):
- `package.json` + `tsconfig.json` → TypeScript (ESLint)
- `package.json` → JavaScript (ESLint)
- `pyproject.toml` / `requirements.txt` → Python (Ruff)
- `go.mod` → Go (golint/golangci-lint)
- `Gemfile` → Ruby (RuboCop)
- `.java` + `pom.xml` / `build.gradle` → Java (Checkstyle, SpotBugs, PMD; `spring-javaformat` for Spring conventions)
- `.cs` + `.csproj` / `.sln` → C# (`dotnet format`, Roslyn/StyleCop analyzers)

**Configuration files**:
- ESLint: `eslint.config.ts/js/mjs`, `.eslintrc.json/js/yaml`
- Ruff: `pyproject.toml`, `.ruff.toml`, `ruff.toml`
- Checkstyle: `checkstyle.xml`; C# severity via `.editorconfig`

Per-language rules, commands, and error-code tables: `language-linting-skill`
(the source of truth) — load it rather than consulting a local table.

**Several languages in one repo**: detect all of them first, lint each
language's files with its own linter, then merge into one report with
per-language totals. Flag shared-config conflicts (`editorconfig`, `prettier`).

### Step 2: Detect Package Manager

| Language | Manager | Lock File | Command |
|----------|---------|-----------|---------|
| JS/TS | npm | `package-lock.json` | `npm run <script>` |
| JS/TS | yarn | `yarn.lock` | `yarn <script>` |
| JS/TS | pnpm | `pnpm-lock.yaml` | `pnpm run <script>` |
| Python | Poetry | `pyproject.toml` | `poetry run <script>` |
| Python | pip | `requirements.txt` | Direct command |

### Step 3: Run Linting

**Commands**:
```bash
# JavaScript/TypeScript (ESLint)
npm run lint              # npm
npx eslint .              # direct

# Python (Ruff)
ruff check .              # direct
```

Java and C# commands: `language-linting-skill` §Command matrix.

### Step 4: Apply Auto-Fix

**Guard**: check `git status --porcelain` first — never auto-fix files with
uncommitted changes without explicit approval.

**Auto-fix commands**:
- ESLint: `npm run lint -- --fix`
- Prettier: `npx prettier --write .`
- Ruff: `ruff check . --fix`
- Black: `black .`

**Auto-fix capabilities**:
- Style violations, unused variables, simple syntax issues
- Formatting, indentation, quotes
- Unused imports, simple refactorings

### Step 5: Fix Remaining Errors

**Severity** (classify every finding):

| Severity | Meaning | Action |
|----------|---------|--------|
| ERROR | Code will fail or has bugs | Must fix before merge |
| WARNING | Potential issues or bad patterns | Should fix, can defer |
| INFO | Style/suggestions | Optional improvement |

**Error categories**:
- Syntax errors (prevents code from running)
- Style violations (code style guidelines)
- Potential bugs (risky code patterns)
- Deprecation warnings (deprecated features)
- Type errors (TypeScript type mismatches)
- Missing docstrings (public functions/classes)

**Resolution workflow**:
1. Run auto-fix first
2. Fix remaining errors incrementally
3. Re-run linting after each batch
4. Use error messages for guidance

### Step 6: Verify and Commit

**Re-run linting**:
```bash
# Re-check after manual fixes
npm run lint      # or
ruff check .
```

**Commit only when asked**: the caller decides when a commit happens — do
not commit unprompted. When asked, stage exactly the files you linted:
```bash
git add <linted files>
git commit -m "fix(lint): resolve linting errors"
```

## Report format

Report results in this structure (multi-language runs merge into it):

```
## Linting Results

### Files Analyzed
- <language>: N files

### Auto-Fixes Applied
- <file>: <description of fixes>

### Remaining Issues (by severity)

**ERROR** (N):
- <file:line> <rule> - <message>

**WARNING** (N):
- <file:line> <rule> - <message>

**INFO** (N):
- <file:line> <rule> - <message>

### Summary
- Total issues: N (E:W:I)
- Auto-fixed: N
- Manual fixes needed: N
```

## Guardrails

- Bash is for lint tooling only: run linters/formatters and their auto-fix
  passes; never touch `.env` files or anything outside the lint task.
- Do not install global tooling. If a linter binary is missing, report it
  under Issues instead; add a dev dependency only when asked.

## Best Practices

- Run linting before committing
- Apply auto-fix before manual fixes
- Fix errors incrementally, re-run between batches
- Don't disable rules as workaround
- Configure editor to lint on save
- Integrate into CI/CD pipelines
- Use pre-commit hooks (Husky, pre-commit)

## Common Issues

### Linter Not Found
Report it (see Guardrails). A project-local dev-dependency install
(`npm install --save-dev eslint`) happens only when the caller asks.

### Config File Missing
**Create default config**:
- ESLint: `.eslintrc.json` with `{"extends": "eslint:recommended"}`
- Ruff: `pyproject.toml` with `[tool.ruff] line-length = 88`

### Too Many Errors
- Focus on one category at a time
- Fix incrementally
- Re-run after each batch

### Auto-Fix Doesn't Work
- Some errors require manual intervention
- Review error messages
- Check if rule supports auto-fix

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

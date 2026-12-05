## Harness binding — Kilo Code

- **Project memory**: read the entries in `docs/decisions.md` and `docs/runbooks.md` bearing on the review topic before responding; with neither doc present, proceed on the diff alone.
- **Delegation syntax**: delegate via Kilo's task tool or `@mention` the agent — `explore` for codebase scanning, `general` for parallel review of independent files, `language-reviewer-subagent` for language-specific deep analysis. Callers must grant `permission.task` for each delegated agent.
- **Skills**: Kilo only executes skill commands from trusted locations (global dirs or config-declared paths) — project-skill commands do not run.

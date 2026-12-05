## Harness binding — GitHub Copilot

- **Project memory**: read the entries in `docs/decisions.md` and `docs/runbooks.md` bearing on the review topic before responding; with neither doc present, proceed on the diff alone.
- **Delegation syntax**: use the Task tool, naming the subagent in the call — `explore` for codebase scanning, `general` for parallel review of independent files, `language-reviewer-subagent` for language-specific deep analysis. This agent installs to `~/.copilot/agents/` (user) or `.claude/agents/` (project — the Claude-format workspace dir VS Code reads).

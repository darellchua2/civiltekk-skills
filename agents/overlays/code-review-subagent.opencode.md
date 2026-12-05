## Harness binding — OpenCode

- **Project memory**: before responding, read the entries in `docs/decisions.md` and `docs/runbooks.md` bearing on the review topic.
- **Delegation syntax**: use the Task tool — `subagent_type="explore"` for codebase scanning, `subagent_type="general"` for parallel review of independent files, `subagent_type="language-reviewer-subagent"` for language-specific deep analysis. When delegating to `explore` for structural analysis, request "use codegraph_explore (call paths inline)" in the prompt.

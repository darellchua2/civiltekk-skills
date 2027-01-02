# Phase: Update — progress-comment mechanics for ticketing-skill

> **Load when:** the lifecycle op is **update** (SKILL.md §Lifecycle).
> **WHAT:** the ref-to-artifact mechanics, the
> idempotency check, and the house comment template. The ref-detection
> order is SKILL.md §Update (contract); the never-block rule is SKILL.md
> §MCP Availability Guard (canonical); platform
> commands/endpoints are `references/github.md` / `references/jira.md`.

## Mechanics

Refresh SKILL.md §Release impact before deduplication. For opt-in, include
the decision in the progress comment; if only evidence changed, amend that
comment instead of duplicating it. A merged fix alone proves no deployment.

1. **Latest commit**: `git log -1 --format='%H %an %aI %s'`; files via
   `git diff-tree --no-commit-id --name-only -r HEAD`.
2. Post **one** progress comment on the ticket — GitHub via `gh issue
   comment <num> --body-file <file>`; JIRA per `references/jira.md`
   (§MCP Availability Guard / REST fallback endpoints).
3. **Idempotency**: one comment per commit push — skip if a comment matching
   that commit hash already exists.

## House comment template

Same shape every update so progress is diffable:

```markdown
## Progress Update - <YYYY-MM-DD at HH:mm (UTC offset)>

### Changes Made
- <subject-line bullets from commits>

### Statistics
- **Commits**: <n> · **Files changed**: <n> (+<adds>/−<dels>)

### Commit Link
- [<short-hash>]($REPO_URL/commit/<sha>) — <subject>

### Files Changed
- <paths>
```

Rules: real user + timestamp from `git log`, never invented; no
editorializing.

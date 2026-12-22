---
name: semantic-release-convention-skill
description: >-
  Source of truth for commit-to-PR-to-merge-to-release conventions — semver
  labels, branch-aware tagging, changelogs, release pipelines.
license: Apache-2.0
compatibility: opencode
metadata:
  opencode/autoinvoke: false
category: Git/Workflow
---

## What I do

I define the standardized conventions for the entire release pipeline from commit to deployment:

1. **Commit Message Convention**: Conventional Commits format with types, scopes, and breaking change indicators
2. **PR Title Convention**: PR titles must follow Conventional Commits format
3. **PR Label Rules**: Every PR requires exactly one semver label (`major`/`minor`/`patch`) as the version bump decision factor
4. **Merge Strategy**: feature/fix heads squash-merge with conventional commit title and PR description as body; long-lived heads merge with merge commits (head-class rule, same as `civiltekk-pr-workflow-skill` merge route)
5. **Release Tag Convention**: Branch-aware versioned tags with prerelease suffixes
6. **GitHub Actions Requirements**: Four CI/CD workflows for enforcement

This is a **governance skill** - it defines conventions that other skills and agents MUST follow. It does not execute workflows itself.

## When to use me

- When creating commit messages, PR titles, or release tags
- When determining version bump type for a PR
- When generating release tags for different branches
- When sequencing deployments across targets — per-target approval, maintenance backports, or recovery after a partial deployment
- When setting up GitHub Actions for release enforcement
- When any skill needs to know the correct convention for commits, PRs, or releases

## Governed Skills

| Skill | What It Consumes |
|-------|-----------------|
| `civiltekk-git-commits` | Commit type definitions and format rules; length budgets (72-char subject, 150-word body), semantic grouping strategy, commitlint config authority |
| `civiltekk-pr-workflow-skill` (create route) | PR title format, label mapping, merge conventions, image handling |
| `ticketing-skill` | Semver label definitions and detection |
| `changelog-python-cliff` | Changelog category structure from commit types |
| `version-bump-standard` | Release tag formats, branch-aware pre-release suffixes, workflow templates for dev/uat/main flow |

## Consumed By

| Consumer | Type | Usage |
|----------|------|-------|
| `pr-workflow-subagent` | Agent | PR creation with release conventions |
| `ticketing-skill` | Skill | Version label assignment during ticket creation (primary direct load) |

---

## Load table

| Read | When | Use |
|------|------|-----|
| `references/conventions.md` | authoring or reviewing a commit message, PR title, or PR label | the three conventions (semver decision factors) |
| `references/release-pipeline.md` | setting up or changing the release pipeline, merge strategy, or tagging | merge strategy, tag convention, GitHub Actions requirements |
| `references/deployment-sequencing.md` | choosing which release candidate reaches which target, approving per target, cutting a maintenance backport, or recovering from a partial deployment | observed vs. selected state, immutable candidate evidence, minimum scope, concurrency, partial recovery |

## Rules

- This skill is the single source of truth for commit-to-PR-to-merge-to-release conventions; governed skills cite it and never restate the numbers.

## Quick Reference

### Decision Flow

```
1. Developer writes commit → Must follow Conventional Commits
2. Developer creates PR → Title must follow Conventional Commits
3. PR gets semver label → Auto-detected from title, manually adjustable
4. PR is reviewed → Label enforcement ensures exactly 1 semver label
5. PR is merged → feature/fix heads: squash-merged, title becomes commit message in target branch; long-lived heads: merge commit
6. GitHub Action fires → Reads PR label, determines version bump
7. Release tag created → Branch-aware: v1.2.3 (prod) or v1.2.3-dev.1 (dev)
8. GitHub Release created → With auto-generated changelog
```

### Conventions Summary

| Aspect | Convention |
|--------|-----------|
| Commit format | `<type>(<scope>): <subject>` |
| PR title format | `<type>(<scope>): <subject> [TICKET]` |
| Version decision factor | PR label (`major`/`minor`/`patch`) |
| Merge strategy | Feature/fix heads: squash; long-lived heads: merge commit |
| Production tags | `v1.0.0` |
| Non-production tags | `v1.0.0-{branch}.N` |
| Breaking changes | `feat!:` or `BREAKING CHANGE:` in footer |

---

## References

- [Conventional Commits v1.0.0](https://www.conventionalcommits.org/)
- [Semantic Versioning 2.0.0](https://semver.org/)
- [GitHub Actions Documentation](https://docs.github.com/en/actions)
- [commitlint](https://commitlint.js.org/)
- [action-semantic-pull-request](https://github.com/amannn/action-semantic-pull-request)
- [semantic-release](https://semantic-release.gitbook.io/semantic-release/)

---
name: language-review-checklists-skill
description: >-
  Language-specific code review checklists — Python, TypeScript/JS, Go, Rust,
  Java: idioms, type safety, concurrency, error handling, security, testing,
  framework tables, consumer-coverage grep patterns. Triggers: python review
  checklist, typescript review checklist, go review checklist, rust review
  checklist, java review checklist. Not for the review workflow
  (code-review-inline-skill); checklists only.
license: Apache-2.0
compatibility: opencode
metadata:
  pattern: checklist
category: Code Quality
---


Knowledge extracted from `language-reviewer-subagent` (kept in sync with the
agent's Language Detection & Scope table). Apply only the sections matching
the detected language(s); for multi-language changesets apply each and report
per-language.

## Load table

| Read | When | Use |
|------|------|-----|
| `references/python.md` | the diff names Python (`.py`) | checklist, framework table, consumer-coverage greps |
| `references/typescript-javascript.md` | the diff names TypeScript/JavaScript (`.ts` / `.tsx` / `.js` / `.jsx`) | checklist, framework table, consumer-coverage greps |
| `references/go.md` | the diff names Go (`.go`) | checklist, framework table, consumer-coverage greps |
| `references/rust.md` | the diff names Rust (`.rs`) | checklist, framework table, consumer-coverage greps |
| `references/java.md` | the diff names Java (`.java`) | checklist, framework table, consumer-coverage greps |

## Rules

- Apply only the file(s) matching the detected language(s); for multi-language changesets read each and report per-language.
- No CodeGraph fallback: each language file ends with its consumer-coverage grep patterns — the fallback enumeration for the direct-consumer gate.
- Kept in sync with `language-reviewer-subagent`'s Language Detection & Scope table; a detection-table change updates the matching rows here and in the agent.

---
name: uiux-review-skill
description: >-
  UI/UX design review — 13-axis rubric (AslanMazhidov, RNT56, Nielsen
  heuristics, anti-default AI detection) with Playwright capture protocol.
license: MIT
compatibility: opencode
category: Framework
---

## What I do

I provide the reusable domain knowledge for UI/UX design review. I am loaded by `uiux-reviewer-subagent` and define:

1. **Evidence-first methodology** — the gate rule that all findings must pass
2. **Playwright capture protocol** — standardized evidence collection
3. **13-axis review rubric** — the core review instrument
4. **Finding schema** — structured output format
5. **Severity rubric** — Critical / Major / Minor disposition
6. **References** — source attribution and licensing

This skill is **review-only**. I do not modify code, generate fixes, or produce new UI. For fixes, the parent agent delegates to `responsive-audit-subagent` (mechanical responsive fixes) or the `build` agent.

## When to use me

Use this skill when:
- Reviewing UI screenshots for visual design quality
- Auditing a live web application against usability heuristics
- Checking design-system consistency across components
- Evaluating accessibility basics (deep dives delegate to `accessibility-a11y-skill`)
- Detecting generic AI-generated design patterns
- Reviewing TSX/CSS/Tailwind source for design-token adherence

Do **not** use me for:
- Mechanical responsive breakpoint fixes (use `responsive-audit-subagent`)
- Full WCAG 2.1 AA compliance audits (use `accessibility-a11y-skill` directly)
- Creating new UI (use `frontend-design-skill`)
- Generating wireframes (use `wireframer-skill`)

## The Gate Rule (resident)

**Findings without an evidence reference (screenshot + viewport + selector) are rejected at the gate.** Every finding carries a screenshot or source path (with line range for code-only findings), the viewport it was observed at, and a selector, DOM path, or component name locating the issue. No finding without evidence, in any review mode. Full pipeline and QA-gate checks: §1 in the table below.

## Review-phase load rules

Section mechanics load on demand from the table — never up front.

| § | Load | WHAT | WHEN |
|---|------|------|------|
| §1 | `references/phases/1-evidence-first.md` | WHAT: evidence-first pipeline, Gate Rule detail, QA-gate checks | WHEN: auditing the pipeline or calibrating QA-gate disposition |
| §2 | `references/phases/2-playwright-capture.md` | WHAT: 5-step Playwright protocol — stabilize, 3-breakpoint capture, a11y snapshot, token extraction, component inventory | WHEN: capturing evidence from a live URL |
| §3 | `references/phases/3-rubric-13-axis.md` | WHAT: 13-axis rubric — visual design (1-6), UX/business (7-11), Nielsen heuristics (12), AI-cluster detection (13) | WHEN: scoring axes during a review |
| §4 | `references/phases/4-finding-schema.md` | WHAT: finding YAML schema, field constraints, worked examples | WHEN: writing or validating findings |
| §5 | `references/phases/5-severity-rubric.md` | WHAT: Critical/Major/Minor disposition table, severity vs confidence | WHEN: assigning severity to findings |
| §6 | `references/phases/6-references.md` | WHAT: source attribution and licensing | WHEN: citing sources or resolving license questions |

## Related Skills

- **frontend-design-skill**: Peer — creates new UI; this skill reviews existing UI
- **accessibility-a11y-skill**: Deep-dive delegation target for axis 10 surface findings
- **wireframer-skill**: Produces baselines for structural drift comparison
- **civiltekk-react-quality-skill** (routes `hooks-antipatterns` + `render-antipatterns`): Source for axis 12 (Nielsen heuristic 4) findings in React/Next.js projects

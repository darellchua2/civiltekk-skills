# uiux-review-skill — §1 phase file

**Load when:** auditing the review pipeline or calibrating QA-gate disposition. **WHAT:** the capture -> synthesis pipeline, the Gate Rule detail, and the three QA-gate checks.

## §1. Evidence-First Methodology

Every review follows this pipeline:

```
Capture → Structured Understanding → Specialized Review → Synthesis → QA Gate → Report
```

### The Gate Rule (Hard Constraint)

**Findings without an evidence reference (screenshot + viewport + selector) are rejected at the gate.**

A finding must include:
- A screenshot file path (or source file path + line range for code-only findings)
- The viewport at which the issue was observed (e.g., `mobile 375x812`)
- A CSS selector, DOM path, or component name locating the issue

Findings missing any of these are not included in the report. This prevents hallucinated issues from code-only inference and ensures every finding is verifiable.

### QA Gate

Before synthesis, every finding is checked:
1. Does it have an evidence reference? → If no, **reject**
2. Is the evidence vision-derived — a native multimodal read by the reviewer, `image-analyzer-subagent` output (for screenshots), or direct code inspection (for source)? → Visual claims with NO vision-derived backing (fabricated or code-inferred pixel claims), **reject**
3. Is the severity assignment consistent with the rubric? → If inconsistent, **reclassify**

Only findings passing all three checks reach the report.

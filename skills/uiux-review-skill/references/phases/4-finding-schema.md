# uiux-review-skill — §4 phase file

**Load when:** writing or validating findings. **WHAT:** the finding YAML schema, field constraints, and worked Critical/Minor examples.

## §4. Finding Schema

Every finding is structured for machine parsing. Use this exact field set.

```yaml
target:
  url: <string, optional — for live URL findings>
  file: <string, optional — for source findings, path:lines>
  viewport: <enum: desktop 1440x900 | tablet 768x1024 | mobile 375x812 | source-only>
  selector: <string — CSS selector, DOM path, or component name>
axis: <integer 1-13>
observation: <string — what is observed, factual>
impact: <string — user or business consequence>
recommendation: <string — specific CSS class, structural change, or design-token value>
severity: <enum: Critical | Major | Minor>
evidence:
  screenshot: <string — file path>
  match_index: <integer — 0-based, for screenshots with multiple matches>
confidence: <enum: High | Medium | Low>
```

### Field constraints
- `severity` MUST be one of: `Critical`, `Major`, `Minor` (no other values)
- `confidence` MUST be one of: `High`, `Medium`, `Low`
- `axis` MUST be an integer 1-13
- Either `url` or `file` is required; both may be present
- `evidence.screenshot` is required for visual findings; may be omitted for source-only findings (with `viewport: source-only`)
- `selector` is always required — no finding without a locatable target

### Example finding (Critical)

```yaml
target:
  url: https://example.com/login
  viewport: mobile 375x812
  selector: "input[name='password']"
axis: 10
observation: "Password input has no associated <label> element; placeholder is used as the only label."
impact: "Screen readers announce the field as 'unlabeled'; password autofill may fail; WCAG 2.1 Level A failure (1.3.1 Info and Relationships)."
recommendation: "Add <label for='password'>Password</label> above the input; keep placeholder as hint text. Reference: accessibility-a11y-skill for full label patterns."
severity: Critical
evidence:
  screenshot: /tmp/uiux-review/login-mobile.png
  match_index: 0
confidence: High
```

### Example finding (Minor)

```yaml
target:
  file: src/components/Button.tsx:42
  viewport: source-only
  selector: "<Button variant='secondary'>"
axis: 6
observation: "Secondary button uses border-radius: 6px; primary uses 8px. Inconsistent radius across button variants."
impact: "Minor visual inconsistency; users may not consciously notice but the UI feels less polished."
recommendation: "Standardize on a single radius token, e.g., --radius-button, and apply to both variants."
severity: Minor
evidence: {}
confidence: High
```

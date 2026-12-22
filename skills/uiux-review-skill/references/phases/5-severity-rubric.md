# uiux-review-skill — §5 phase file

**Load when:** assigning severity to findings. **WHAT:** the Critical/Major/Minor disposition table and the severity-vs-confidence rule.

## §5. Severity Rubric

The severity determines downstream action.

| Severity | Qualification | Disposition | Example |
|----------|---------------|-------------|---------|
| **Critical** | Accessibility blocker (WCAG A failure), broken core task flow, unreadable content, destructive action without confirmation | **BLOCK** — must fix before release | Password field with no label; checkout button does nothing; body text 3:1 contrast |
| **Major** | Significant UX friction, design-system violation, heuristic 1/3/4/5/6/9 failure, inconsistent component patterns | **WARN** — should fix, can defer with TODO + ticket | Form with no validation; buttons with 5 different heights; nav item doesn't show active state |
| **Minor** | Polish issues, spacing inconsistencies, minor typography tweaks, axis 13 AI-cluster observations | **NOTE** — good to know | Border-radius drift 6px vs 8px; line-height 1.38 instead of 1.4; cream+serif cluster without brand reason |

### Severity vs Confidence

Severity and confidence are independent:
- **Severity** = how bad the issue is
- **Confidence** = how sure the reviewer is that the issue is real

A Critical finding with Low confidence is still Critical — it just means the reviewer should request more evidence before acting.

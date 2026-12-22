# uiux-review-skill — §6 phase file

**Load when:** citing sources or resolving license questions. **WHAT:** the source attribution table and per-part attribution summary.

## §6. References

This skill adapts patterns from the following open-source projects. No code was copied from PolyForm-NC sources; they are credited as design inspiration only.

| Source | License | What we adapted |
|--------|---------|-----------------|
| [AslanMazhidov/design-review-skill](https://github.com/AslanMazhidov/design-review-skill) | MIT | Axes 1-6 (typography, color/contrast, rhythm/space, composition/hierarchy, responsive, polish); "never guess from code" rule; Playwright capture at 3 breakpoints |
| [RNT56/design-review-workflow](https://github.com/RNT56/design-review-workflow) | PolyForm Noncommercial 1.0.0 | **Inspiration only — no code copied.** Evidence-first architecture; axes 7-11 (first impression, UX/navigation, conversion & trust, accessibility basics, performance perception); finding schema with evidence references; QA gate concept |
| [anthropics/skills — frontend-design](https://github.com/anthropics/skills/blob/main/skills/frontend-design/SKILL.md) | Apache 2.0 | Axis 13 anti-default AI design cluster detection (cream+serif, dark+acid-green, broadsheet); self-critique discipline |
| [anthropics/skills — webapp-testing](https://github.com/anthropics/skills/blob/main/skills/webapp-testing/SKILL.md) | Apache 2.0 | `networkidle` wait before capture; reconnaissance-then-action Playwright pattern (§2) |
| [somekiwiplease/component-census](https://github.com/somekiwiplease/component-census) | MIT | Design-token extraction pattern (colors, fonts, spacing, radii, shadows) in §2 Step 4; component inventory by visual similarity |

### Attribution summary

- **Axes 1-6**: AslanMazhidov (MIT)
- **Axes 7-11**: RNT56 (PolyForm-NC — inspiration only)
- **Axis 12** (Nielsen's heuristics mapping): Original gap-fill — not present in any single existing skill
- **Axis 13** (AI cluster detection): Anthropic frontend-design (Apache 2.0)
- **Playwright protocol**: Synthesized from AslanMazhidov + Anthropic webapp-testing + component-census
- **Finding schema**: Adapted from RNT56 (PolyForm-NC — inspiration only)
- **Severity rubric**: Original, aligned with `code-review-subagent` conventions

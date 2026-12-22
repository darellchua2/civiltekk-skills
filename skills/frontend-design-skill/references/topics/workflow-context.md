# frontend-design-skill — Workflow context

**Load when:** picking pipeline stages, routing a stack, or debugging a generic, janky, or off result. **WHAT:** the skill-pipeline diagram, React/HTML/Vue/Next stack notes, and common-issue fixes.

## Technology Notes

React → Motion for animation, CSS custom properties for theming, scoped styles (CSS modules/styled-components). HTML/CSS → CSS-only animation, Grid/Flexbox, `@keyframes`. Vue → `<Transition>`/`<TransitionGroup>` + custom properties. Next.js image handling → `civiltekk-nextjs-skill` (route `image-usage`).

## Common Issues

- **Output looks generic** → return to direction choice: more extreme direction, replace default fonts, intentional palette, add one unexpected layout element
- **Fonts not loading** → `<link>` tags (not `@import`), `font-display: swap`, specific fallback stack, self-host for reliability
- **Janky animations** → animate only `transform`/`opacity` (GPU), `will-change` sparingly, custom easing, 200-800ms, rAF for JS-driven
- **Desktop-only design** → mobile-first, relative units (rem/em/vh), test 375/768/1024 minimum
- **Styles canceling out** → type/element selectors (`.section` vs `.cta`) overriding each other's padding/margin; keep one specificity convention, prefer single-class selectors

## Workflow Context

```
wireframer-skill            ← lo-fi structural baseline (pre-visual)
       ↓
frontend-design-skill       ← THIS SKILL — visual design + build
       ↓
uiux-review-skill           ← 13-axis review of built UI
       ↓
responsive-audit-subagent   ← mechanical responsive fixes (Playwright)
       ↓
accessibility-a11y-skill    ← deep WCAG audit
```

Typical sequences: quick build (this → self-review → ship) · production (all stages) · refresh (uiux-review first → apply fixes → re-review). React/Next.js builds additionally load `civiltekk-react-quality-skill` — routes `hooks-antipatterns` / `render-antipatterns` as runtime guardrails, route `perf` for performance patterns (waterfalls, bundle size, re-renders).

> **Removal note (2026-09-19, #409):** capability list, Design Thinking prose, verbose step restatements, Best Practices, and Related Skills table were dropped. **#546:** expanded per the provenance comment above; kept frontmatter, pin-protected Iteration Protocol, and pipeline intact.

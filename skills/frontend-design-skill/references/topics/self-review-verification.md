# frontend-design-skill — Self-review + verification

**Load when:** before declaring done. **WHAT:** the 13-axis spot-check table, image-analyzer delegation for text-only sessions, the npx verification commands, and the ship checklist.

## Self-Review — 13-Axis Spot Check (before declaring done)

Run the rubric from `uiux-review-skill` §3 against your own build:

| Axis | Question |
|------|----------|
| 1 Typography | Clear scale hierarchy? Line-height 1.4-1.7 on body? Line length < 80 chars? |
| 2 Color & contrast | Body text ≥ 4.5:1? Distinct hover/active/focus states? |
| 3 Rhythm & space | On the 8pt scale? No cramped CTAs? |
| 4 Composition | Squint test: primary eye target == primary message? |
| 5 Responsive | Tested 375/768/1440? Touch targets ≥ 44x44? No overflow? |
| 6 Polish | Radii consistent? Shadow direction natural? Icon weights match? |
| Motion (self-check) | One orchestrated moment only? No per-section entrance repeats? Motion answers user actions? |
| 13 AI tells | Defaulted into any cluster A-F without a brief-stated reason? |

Text-only sessions delegate screenshots to `image-analyzer-subagent` for the visual axes (1, 4, 6, 13) — never interpret pixels inline. Fix findings in the same pass.

## Verification

```bash
npx -y html-validate index.html            # HTML structure
npx -y pa11y index.html                    # WCAG AA
npx -y lighthouse http://localhost:3000 --output=json   # perf (needs running server)
# Screenshots at 3 breakpoints → image-analyzer-subagent review (text-only primaries)
npx -y playwright install chromium  # one-time
```

**Checklist**: matches chosen direction · distinctive fonts (not Inter/Roboto/Arial/system-ui) · palette via CSS custom properties · zero hardcoded visual values · exactly one signature element · one orchestrated motion moment · `prefers-reduced-motion` respected · visible keyboard focus · responsive at 375/768/1024 · WCAG AA passes · 13-axis self-review has no Critical/Major findings · not cluster A-F without brief-stated reason · screenshots reviewed via `image-analyzer-subagent`.

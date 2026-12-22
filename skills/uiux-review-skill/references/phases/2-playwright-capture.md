# uiux-review-skill — §2 phase file

**Load when:** capturing evidence from a live URL. **WHAT:** the 5-step Playwright protocol - stabilize, 3-breakpoint screenshots, a11y snapshot, design-token extraction, component inventory.

## §2. Playwright Capture Protocol

For live URL targets, capture evidence in this order. The protocol borrows the `networkidle` wait discipline and reconnaissance-then-action pattern from [anthropics/skills/webapp-testing](https://github.com/anthropics/skills/blob/main/skills/webapp-testing/SKILL.md).

### Step 1: Navigate and Stabilize

```typescript
await page.goto(url, { waitUntil: 'networkidle' });
// Wait for any client-side hydration / lazy content
await page.waitForLoadState('networkidle');
```

`networkidle` is **critical** before any inspection — without it, screenshots capture partial renders and computed styles miss lazy-loaded values.

### Step 2: Capture at Three Breakpoints

| Breakpoint | Viewport | Use case |
|------------|----------|----------|
| Desktop | 1440 x 900 | Primary desktop review |
| Tablet | 768 x 1024 | iPad portrait, surface transitions |
| Mobile | 375 x 812 | iPhone size, touch-target checks |

For each breakpoint:
- Resize the viewport
- Wait for re-layout (`await page.waitForTimeout(500)` or `networkidle`)
- Capture above-the-fold screenshot
- Capture **full-page** screenshot for long pages (stitch if needed)

### Step 3: Accessibility Tree Snapshot

```typescript
const snapshot = await page.accessibility.snapshot();
// Serialize to JSON for review
```

Provides the semantic structure as a screen reader would perceive it — essential for axis 12 (Nielsen heuristic 4: consistency and standards) and accessibility basics (axis 10).

### Step 4: Computed-Style Extraction (Design Tokens)

Borrowed pattern from [component-census](https://github.com/somekiwiplease/component-census). Walk the DOM and extract:

| Token type | How to extract |
|------------|----------------|
| **Colors** | `getComputedStyle(el).color`, `backgroundColor`, `borderColor` — collect unique values |
| **Fonts** | `fontFamily`, `fontSize`, `fontWeight`, `lineHeight` |
| **Spacing** | `padding`, `margin`, `gap` values |
| **Radii** | `borderRadius` |
| **Shadows** | `boxShadow` |
| **Custom properties** | All CSS variables defined on `:root` and used values |

Deduplicate and produce a token inventory. Compare against the project's declared design tokens (Tailwind config, CSS variables, theme file). Drift = axis 4/8 finding.

### Step 5: Component Inventory

Group elements by visual similarity (buttons, CTAs, form inputs, nav items, cards, badges). Use clustering heuristics on computed styles. Surface inconsistencies (e.g., 5 different button heights).

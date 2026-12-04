---
name: design-token-system-skill
description: >-
  Design tokens for Tailwind v4 + shadcn/ui: tiers, status tones with contrast
  floors, cva as the single variant source, a theme contrast test and lint
  templates. Triggers: design tokens, status colour, tone, theme contrast,
  dark mode colour, variant, cva, WCAG contrast. Not for accessibility audits
  or visual design direction.
license: Apache-2.0
compatibility: opencode
category: Framework-Specific
---

## What I do

One written standard for the style layer of a Tailwind v4 + shadcn/ui app, plus the files that enforce it:

- **Decide where a value lives** — token tiers, five roles per status tone, named scales.
- **Keep variants in one place** — `cva` inside `components/ui`; wrappers add behaviour only.
- **Prove readability** — one token-level contrast test replaces per-component contrast tests.
- **Stop the escapes** — lint bans hex colours, one-off sizes and z-index values, and `dark:` patches.
- **Measure first** — audit commands give the baseline a repo adopts against.

## When to use me

Adding or changing a colour, status tone, text size, z-index level or component variant; setting up or repairing a theme (light and dark); a contrast failure; an audit of how far a repo drifts from the model.

**Don't use me for** (peers instead): full WCAG audits → `accessibility-a11y-skill` · visual design direction → `frontend-design-skill` · reviewing built UI → `uiux-review-skill` · page and container structure → `civiltekk-nextjs-skill` (route `app-architecture`) · which change deserves which test → `civiltekk-test-generation-skill` (route `nextjs`).

## Model

### Token tiers

| Tier | Holds | Lives in | Rule |
|------|-------|----------|------|
| Raw palette | OKLCH values | the theme blocks (`:root`, `.dark`) | the only place a literal colour exists |
| Meaning tokens | `background`, `foreground`, `muted`, `border`, `input`, `ring`, the tones | theme blocks, exposed by `@theme inline` | what components consume |
| Component tokens | a value one component needs per theme (`--sidebar-*`) | theme blocks | add only when a component must vary per theme |

```css
@import "tailwindcss";
@custom-variant dark (&:where(.dark, .dark *));

:root { --background: oklch(1 0 0); --tone-warning-text: oklch(0.48 0.12 75); /* … */ }
.dark { --background: oklch(0.16 0 0); --tone-warning-text: oklch(0.84 0.12 80); /* … */ }

@theme inline {
  --color-background: var(--background);
  --color-tone-warning-text: var(--tone-warning-text);
  /* …one line per meaning token… */
}
```

`inline` makes each utility use the variable's value, so a theme block overrides it.

### Status tones — five roles each

Tones: `success`, `warning`, `danger`, `info`, `running`, `neutral`. One hue per tone across themes — change lightness, never hue.

| Role | Used for | Contrast floor |
|------|----------|----------------|
| `--tone-X-solid` | filled button, dot, bar | ≥ 3:1 against the page |
| `--tone-X-on-solid` | label on the solid | ≥ 4.5:1 against the solid |
| `--tone-X-subtle` | chip and alert background | — |
| `--tone-X-text` | coloured text, on the page and on `subtle` | ≥ 4.5:1 against the page and against `subtle` |
| `--tone-X-border` | chip and alert outline | ≥ 3:1 against the page when it is the only boundary |

Floors come from WCAG 2.2: 4.5:1 for text (SC 1.4.3), 3:1 for UI parts and boundaries (SC 1.4.11). A translucent token is flattened over the page before measuring.

### Scales

| Scale | Rule |
|-------|------|
| Text | named roles in `@theme` (`--text-title`, `--text-caption`, each with `--text-*--line-height`); raw `text-xs` and `text-[13px]` stay out of feature code |
| Z-index | `--z-*` tokens (sticky, dropdown, overlay, toast) used through the CSS-variable shorthand `z-(--z-toast)`; never `z-[1000]` |
| Radius | one base value with derived steps (`--radius-*`); never `rounded-[7px]` |
| Shadow | two elevation steps from `@theme`; no ad-hoc `shadow-[…]` |
| Motion | every animation is wrapped for users who opt out (below) |

```css
@media (prefers-reduced-motion: reduce) {
  *, ::before, ::after {
    animation-duration: 0.01ms !important;
    animation-iteration-count: 1 !important;
    transition-duration: 0.01ms !important;
  }
}
```

### One variant source

```tsx
// components/ui/badge.tsx — the only place a badge's looks are defined
import { cva, type VariantProps } from 'class-variance-authority'

export const badgeVariants = cva('inline-flex rounded-md border px-2 text-caption', {
  variants: {
    tone: {
      success: 'bg-tone-success-subtle text-tone-success-text border-tone-success-border',
      warning: 'bg-tone-warning-subtle text-tone-warning-text border-tone-warning-border',
      danger: 'bg-tone-danger-subtle text-tone-danger-text border-tone-danger-border',
    },
  },
  defaultVariants: { tone: 'neutral' },
})

export type BadgeVariants = VariantProps<typeof badgeVariants>
```

- A wrapper (`components/StatusBadge.tsx`) forwards `tone`, `variant`, `size` and adds behaviour — loading, icons, dismiss. It never carries a second class map.
- Components take intent props, never colour names, never `dark:`. A parallel constants file of class strings is the drift this rule prevents.
- Status is never conveyed by colour alone: keep the label or icon.

## Side files (load rules)

| Read | When | Use |
|------|------|-----|
| `scripts/oklch-contrast.ts` | any contrast question | OKLCH → sRGB, colour parsing, gamma-space compositing, WCAG luminance; CLI spot-check for one pair |
| `scripts/oklch-contrast.test.ts` | after touching the helper | its unit check: `node --test "scripts/*.test.ts"` (Node 22.18+ or 24 — native type stripping; a bare directory is not a test target) |
| `templates/theme-contrast.test.ts` | adopting the contrast test | the one test: reads the theme blocks, follows `var()` chains, checks a pair table for every theme, fails closed |
| `templates/eslint-theme-rules.mjs` | adopting lint | flat-config fragment (ESLint 9+): no hex colours, no one-off `text-[Npx]` / `z-[N]`, no `dark:` outside the base layer |

## Workflow

1. **Audit** (read-only): run the commands below and record the counts — they are the baseline and the ratchet.
2. **Adopt in order**: tiers and tones in the theme blocks → `@theme inline` → `cva` variants in `components/ui` → wrappers become behaviour-only → migrate call sites fix-on-touch.
3. **Guard**: add the contrast test and the lint fragment. Ratchet lists only ever shrink.
4. **Report**: counts before and after, pairs fixed, what remains in the ratchet.

## Audit commands

```bash
# Requires bash (git-bash/WSL on Windows). Run from the repo root; SRC is the app source.
SRC=src
grep -rEl --include='*.ts' --include='*.tsx' 'dark:' "$SRC" | wc -l                                   # files patching colours per theme
grep -rEo --include='*.ts' --include='*.tsx' 'text-\[[0-9.]+(px|rem|em)\]' "$SRC" | wc -l            # one-off font sizes
grep -rEo --include='*.ts' --include='*.tsx' 'z-\[[0-9]+\]' "$SRC" | wc -l                           # one-off z-index values
grep -rEo --include='*.ts' --include='*.tsx' '#[0-9a-fA-F]{6}\b' "$SRC" | wc -l                      # hex colours in source
grep -rEl --include='*.ts' --include='*.tsx' 'cva\(' "$SRC" | grep -v 'components/ui' | wc -l        # variant definitions outside the base layer
```

```bash
# Requires bash (git-bash/WSL on Windows). DTS = this skill's directory.
node "$DTS/scripts/oklch-contrast.ts" '#767676' '#ffffff' --floor 4.5    # spot-check one pair
node --test "$DTS/scripts/*.test.ts"                                      # the helper's unit check
```

## Agent behavior rules

- Fix a contrast failure in the token, never with a `dark:` override or a per-component hex.
- One contrast test with one pair table: add a pair, never a second test.
- Appearance is not asserted in unit tests; the scope rule belongs to `civiltekk-test-generation-skill` route `nextjs`.
- Adopt fix-on-touch — do not rewrite a repo in one pass; the audit counts show what is left.
- Headless/CI: no asks — run the audit, apply the order, report the counts.

## Return Contract

```
**Status:** [success | partial | failed]
**Output:** [audit counts before → after; files added or changed]
**Summary:** [2–3 sentences max]
**Issues:** [pairs below their floor, ratchet residue, or "None"]
```

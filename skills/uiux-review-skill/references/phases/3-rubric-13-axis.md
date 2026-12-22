# uiux-review-skill — §3 phase file

**Load when:** scoring axes during a review. **WHAT:** the full 13-axis rubric - axes 1-6 visual design, 7-11 UX/business, 12 Nielsen heuristics, 13 AI-cluster detection.

## §3. The 13-Axis Review Rubric

The rubric combines four sources. Every axis has a concrete checklist with DOM/CSS verifiable items.

### Axes 1-6: Visual Design (adapted from AslanMazhidov/design-review-skill, MIT)

#### Axis 1 — Typography
- [ ] Size hierarchy: h1 → h2 → h3 → body shows clear contrast (rule of thumb: 1.25-1.5x scale)
- [ ] Line-height: 1.4-1.7 for long-form body text; tighter (1.1-1.3) for headings
- [ ] Line length: 50-75 characters for paragraphs (check `max-width` on text containers)
- [ ] Font pairing: max 2 typefaces; verify no accidental third font from imports
- [ ] Weight consistency: same heading level uses same weight across pages

#### Axis 2 — Color & Contrast
- [ ] WCAG AA contrast: body text ≥ 4.5:1 against background; large text (≥18pt or 14pt bold) ≥ 3:1
- [ ] Palette discipline: ≤ 3-4 accent colors beyond neutrals
- [ ] State visibility: hover, active, disabled, focus states are visually distinct
- [ ] Color independence: information is not conveyed by color alone (icons, text, patterns)
- [ ] Dark mode parity (if applicable): no hardcoded black-on-white assumptions

#### Axis 3 — Rhythm & Space
- [ ] Vertical rhythm: consistent spacing between related sections vs unrelated
- [ ] Section padding: predictable scale (8pt system: 8, 16, 24, 32, 48, 64)
- [ ] CTA breathing room: primary actions have clear surrounding whitespace
- [ ] Grouping: related items are closer than unrelated (Gestalt proximity)
- [ ] No "orphan" elements: last item of a group doesn't sit alone in next visual row

#### Axis 4 — Composition & Hierarchy
- [ ] Primary eye target matches primary message (verify via squint test on screenshot)
- [ ] F-pattern or Z-pattern legibility for content-heavy pages
- [ ] Proximity grouping: form fields with their labels, buttons with their actions
- [ ] Grid alignment: elements align to a shared grid; no off-by-a-few-pixels drift
- [ ] Visual weight distribution: balance left/right or intentional asymmetry

#### Axis 5 — Responsive
- [ ] No horizontal overflow on mobile (`scrollWidth > clientWidth` check)
- [ ] Mobile body font ≥ 14px (16px preferred)
- [ ] Touch targets ≥ 44 x 44 px (WCAG 2.5.5)
- [ ] Hero / above-the-fold not cropped or unreadable on mobile
- [ ] No unintended stacking order changes across breakpoints

#### Axis 6 — Polish
- [ ] Border-radius consistency (e.g., all cards use same radius)
- [ ] Natural shadow direction (consistent light source)
- [ ] Icon style and weight consistency (outline vs filled, line weight)
- [ ] Images not stretched (`object-fit` correct)
- [ ] No Lorem Ipsum or placeholder content in shipped UI
- [ ] Hover/focus micro-interactions present and consistent

### Axes 7-11: UX & Business (adapted from RNT56/design-review-workflow, PolyForm-NC — inspiration only)

#### Axis 7 — First Impression
- [ ] Above-fold hierarchy: user understands the page purpose within 5 seconds
- [ ] Immediate comprehension: headline answers "what is this?"
- [ ] CTA clarity: primary action is obvious
- [ ] Visual priority: most important element has highest visual weight

#### Axis 8 — UX/Navigation
- [ ] Page classification: page type is identifiable (landing, app, form, list, detail)
- [ ] Navigation clarity: user knows where they are in the site/app structure
- [ ] Route inventory: all paths from this page are discoverable
- [ ] Repeated section patterns: consistent header/footer/nav across pages
- [ ] Breadcrumbs or back buttons where appropriate

#### Axis 9 — Conversion & Trust
**Apply only when target is marketing, landing, or conversion surface. Skip for internal tools, admin panels, or purely functional UI.**

- [ ] Proof: testimonials, case studies, metrics visible
- [ ] Reassurance: guarantees, return policies, security badges
- [ ] Portfolio narrative: work examples accessible
- [ ] Service persuasion: value proposition stated clearly
- [ ] Contact paths: easy access to human contact
- [ ] Risk reduction: free trial, demo, money-back signals

#### Axis 10 — Accessibility Basics
**Deep dives delegate to `accessibility-a11y-skill`. This axis is a surface scan only.**

- [ ] axe-core-style automated checks pass (run via Playwright if available)
- [ ] All images have `alt` text (or intentional empty alt for decorative)
- [ ] Form inputs have associated labels
- [ ] Color contrast samples pass (overlaps with axis 2)
- [ ] Findings link to specific elements via evidence refs

#### Axis 11 — Performance Perception
- [ ] Loading states visible for async operations
- [ ] Skeleton screens or spinners for >200ms operations
- [ ] Browser navigation timing in acceptable range
- [ ] No layout shift (CLS) after initial render
- [ ] Images use lazy loading where appropriate

### Axis 12: Nielsen's 10 Heuristics (Gap-Fill — not in any existing skill)

Each heuristic mapped to concrete DOM/CSS checks.

| # | Heuristic | DOM/CSS verification |
|---|-----------|----------------------|
| 1 | Visibility of system status | Loading indicators present for async; save confirmation visible; active nav item styled distinctly; form submission shows pending state |
| 2 | Match between system and real world | Labels use user language not developer jargon; error messages avoid stack-trace language; icons are universally recognizable |
| 3 | User control and freedom | Undo available for destructive actions; cancel buttons on multi-step flows; back button works; escape closes modals |
| 4 | Consistency and standards | Same component looks same everywhere; design tokens used (not hardcoded values); follows platform conventions (e.g., primary action right-aligned on desktop) |
| 5 | Error prevention | Confirm dialogs before destructive actions; input validation before submit; disabled state for invalid forms; autocomplete on appropriate fields |
| 6 | Recognition rather than recall | Options visible (not hidden in dropdowns unless >7); placeholders paired with persistent labels; recently used items surfaced |
| 7 | Flexibility and efficiency of use | Keyboard shortcuts available; smart defaults pre-filled; frequent actions accessible in ≤2 clicks |
| 8 | Aesthetic and minimalist design | Signal-to-noise ratio high; no decorative elements competing with content; whitespace intentional not accidental |
| 9 | Help users recognize, diagnose, recover from errors | Error messages state what happened in plain language; suggest a fix; don't blame the user; field-level errors not just form-level |
| 10 | Help and documentation | Contextual help icons where needed; onboarding for first-time use; help searchable |

### Axis 13: Anti-Default AI Design Detection (Gap-Fill — sourced from anthropics/skills/frontend-design, Apache 2.0)

Flag the six "generic AI design clusters" that signal unmodified AI output. None are inherently wrong — but their presence without intentional variation suggests the UI was generated and not designed. An explicit brief request for the look is a valid brand reason — note it in the finding rather than flagging it as a defect.

#### Cluster A — Cream + Serif
- Background: warm cream / off-white (`#fdfcf7`, `#faf8f1`, `#F4F1EA` family)
- Type: serif headlines (Playfair Display, EB Garamond, Cormorant)
- Body: clean sans-serif
- Accent: terracotta / warm clay (`#D97757` — an AI vendor's own interaction color)
- Visual signal: editorial / boutique aesthetic
- **Flag if**: combo used without obvious brand reason

#### Cluster B — Dark + Acid Green / Vermilion / Violet
- Background: near-black or tinted near-black (`#0B0B0B`, `#111`)
- Accent: neon/acid green (`#00ff88`, `#22c55e` family), vermilion, or electric violet (`#8b5cf6`, `#a855f7`)
- Type: geometric sans-serif (Inter, Geist)
- Monospace accents for "tech" feel
- **Flag if**: tech aesthetic without warmth or brand differentiation

#### Cluster C — Broadsheet / Newspaper
- Layout: multi-column grid, dense text blocks
- Heavy horizontal rules, zero border-radius
- Serif type, often Times-like
- Justified text alignment
- **Flag if**: news metaphor doesn't match product purpose

#### Cluster D — SaaS-card kit
- Content chopped into identical rounded cards, one border-radius on everything regardless of hierarchy
- Same soft shadow (`rgba(0,0,0,.1)`) under each card; gradient washes as decoration
- **Flag if**: hierarchy flattened into uniform tiles without a card-metaphor reason

#### Cluster E — Template chrome
- ALL-CAPS tracked eyebrow labels above every heading
- Meta strings joined with middle-dot separators (`A · B · C`); labels built as `WORD — fragment` with a spaced em dash
- Monospace for small data labels; `→` appended to link and button text
- **Flag if**: chrome appears regardless of subject — decoration instead of encoded information

#### Cluster F — Default hero
- Opening move: big number + small label + supporting stats + gradient accent
- **Flag if**: the hero recites this template instead of opening with the subject's most characteristic element

**Disposition**: findings under axis 13 are typically Minor (NOTE) unless the AI-cluster aesthetic actively harms usability. Phrase findings as observations, not blockers: "UI follows the dark+acid-green cluster (axis 13B) — consider whether this aligns with brand intent or is unmodified AI output."

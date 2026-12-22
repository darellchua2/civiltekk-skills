# frontend-design-skill — Anti-patterns

**Load when:** choosing fonts, colors, layouts, or auditing a plan for generic tells. **WHAT:** the six AI-tell clusters A-F (synced with uiux-review-skill axis 13) plus the font, headline, label, color, layout, structural-device, and theme bans.

## Anti-Patterns to AVOID

NEVER produce generic AI-generated aesthetics.

### The AI-tell calibration (red flags — synced with `uiux-review-skill` axis 13)

| Cluster | Telltale combo | Why it's a flag |
|---------|----------------|-----------------|
| **A — Cream + Serif** | Warm cream bg (`#fdfcf7`, `#faf8f1`, `#F4F1EA`) + Playfair/EB Garamond/Cormorant + terracotta/clay accent (`#D97757` — an AI vendor's own interaction color) | Default "editorial boutique"; every AI design tool ships this |
| **B — Dark + Acid Green / Vermilion / Violet** | Near-black bg (`#0B0B0B`, `#111`) + neon green (`#00ff88`, `#22c55e`), vermilion, or violet (`#8b5cf6`) + Inter/Geist + mono accents | Default "tech startup"; no brand identity |
| **C — Broadsheet** | Hairline rules, zero border-radius, dense newsprint columns, Times-like serif | Default "information dense"; news metaphor rarely fits |
| **D — SaaS-card kit** | Content chopped into identical rounded cards, one border-radius on everything, same `rgba(0,0,0,.1)` shadow under each, gradient washes as decoration | Default "app UI"; hierarchy flattens into uniform tiles |
| **E — Template chrome** | ALL-CAPS tracked eyebrow labels above every heading; middle-dot meta strings (`A · B · C`); `WORD — fragment` labels; mono for small data labels; `→` appended to every link/button | Appears whatever the subject — chrome instead of choices |
| **F — Default hero** | Big number + small label + supporting stats + gradient accent as the opening move | The unexamined hero; the subject's most characteristic element is almost always stronger |

These are legitimate for some briefs. If the user's brief explicitly requests one of these looks, the brief wins — the calibration exists to stop unrequested defaults, not to overrule stated choices; note the tension in one line before building.

### Other anti-patterns

- **Fonts**: no Inter/Roboto/Arial/system-ui; two families maximum, clearly distinct if two; vary the display font per build
- **Headlines**: never accent a single word (italic/bold/color) — a commonest generated-page tell
- **Labels**: sentence case, no ALL-CAPS eyebrows, no unnecessary typographic labels above content
- **Colors**: no purple-gradient-on-white, no timid pastels, no default Tailwind blue as primary
- **Layouts**: no predictable 3-column card grids, no cookie-cutter heroes
- **Structural devices**: outlines, borders, numbering, dividers, labels must encode information — numbering (01/02/03) only when the content truly is a sequence
- **Themes**: vary light/dark; never default to the same direction

# frontend-design-skill — Direction + aesthetics

**Load when:** setting the pre-code direction and building the visual layer. **WHAT:** the 5-part direction (subject, hero, tone, constraints, signature element) and the typography, token, motion, spatial, and atmosphere rules.

## Design Direction (before any code)

1. **Subject & purpose**: what problem, who uses it, what emotion — grounded in the subject matter, confirmed with the user.
2. **Hero**: open with the subject's most characteristic element in its strongest form — headline, image, animation, live demo, interactive moment.
3. **Tone**: pick a BOLD direction — brutalist, editorial, retro-futuristic, Swiss, neo-brutalism, etc. One conviction-executed direction beats five competing ones.
4. **Constraints**: framework, performance budget, accessibility, browser support, breakpoints.
5. **Signature Element discipline**: spend your boldness in ONE place — the one memorable thing. Everything else supports it, never competes.

## Aesthetics Rules

**Typography** — one expressive display font + one clean body font; two families maximum. Distinctive sources: Google Fonts (Instrument Serif, Space Mono, Syne), Fontshare (Clash Display, Satoshi, Panchang). Deliberate modular scale (1.25x or 1.333x); exploit weight contrast. Line length under 80 characters (serifs may run slightly longer with more line-height). Use the type treatment as part of the design, not a neutral delivery vehicle.

**Color & tokens** — define tokens BEFORE applying: 4-6 named colors (one dominant, one accent, neutrals), type scale, 8pt spacing (8/16/24/32/48/64), 1-2 radii, 1-3 shadow elevations — all as CSS custom properties on `:root`. Never hardcode values in component code (`var(--color-accent)`, not `#3b82f6`). Commit fully to light OR dark.

**Motion** — one orchestrated moment (a single page-load sequence or reveal), everything else quiet. Per-section entrance repeats and hover transitions on every card read as generated. Motion that answers a user action — opening, expanding, confirming — is welcome. Custom cubic-bezier easing, never default `ease`/`linear`; 200-400ms micro, 500-800ms reveals; CSS-only first (HTML projects), Motion library in React; animate only `transform`/`opacity`.

**Spatial** — asymmetric, overlapping, grid-breaking compositions create focal points; commit to generous whitespace OR controlled density, not both.

**Atmosphere** — textures (noise/grain), patterns, layered translucency, dramatic shadows, gradient meshes over flat solid backgrounds.

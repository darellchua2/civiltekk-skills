# CSS theme-block readers need a selector split and base-block inheritance

- **Category**: solutions
- **Confidence**: 0.85
- **Scope**: project
- **Date**: 2026-12-04
- **Ticket**: #743
- **Summary**: Two defects in the first theme-block reader of `skills/design-token-system-skill/templates/theme-contrast.test.ts`, both invisible until run against a real stylesheet. (1) A regex over innermost `{ … }` blocks captures the "selector" as everything since the previous brace, so a `:root` block preceded by `@import` / `@custom-variant` lines never matches — take the selector as the last statement after `;` or `}`. (2) A non-root theme (`.dark`) that overrides only the base of a `var()` chain resolves in the browser through inheritance but not in a per-block map — resolve a theme as its own declarations layered over the first (base) theme. **Rule:** test a stylesheet reader with a fixture that includes leading at-rules, nested `@layer` rules, a `var()` chain and a translucent token; a fixture of two clean blocks proves nothing. The scratch run went from 38 failures to 76/76.

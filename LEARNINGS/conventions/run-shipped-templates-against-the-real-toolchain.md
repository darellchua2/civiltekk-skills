# Run shipped templates against the real toolchain before publishing

- **Category**: conventions
- **Confidence**: 0.9
- **Scope**: project
- **Date**: 2026-12-04
- **Ticket**: #743
- **Summary**: A code template published inside a skill (lint fragment, test scaffold, page skeleton) is unverified until it has run on the consumer's real toolchain. In #743 a scratch project with a symlinked `node_modules` (tsc `--strict`, ESLint 9 + typescript-eslint, Vitest + jsdom) caught five defects that reading missed: an unclosed JSX brace and a `string | string[]` `searchParams` value in `templates/page.tsx`; template literals split across chunks and the `/** */` glob crash in `templates/eslint-theme-rules.mjs`; and a two-part `no-restricted-syntax` selector that silently matched nothing. **Rule:** for each template, execute it in a scratch project with a passing fixture AND a failing one, and state the versions it ran on. Never publish a selector, a regex or a type signature that has not been executed. Related: `solutions/shipped-command-templates-need-mode-relative-paths.md`, `anti-patterns/doc-block-comments-cannot-quote-double-star-globs.md`.

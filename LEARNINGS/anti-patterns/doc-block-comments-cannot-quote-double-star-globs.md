# Doc-block comments cannot quote `**/` globs

- **Category**: anti-patterns
- **Confidence**: 0.9
- **Scope**: project
- **Date**: 2026-12-04
- **Ticket**: #743
- **Summary**: A `/** … */` header that shows a glob such as `src/**/*.{ts,tsx}` ends at the `*/` inside `**/`; everything after it is parsed as code. #743's `skills/design-token-system-skill/templates/eslint-theme-rules.mjs` crashed ESLint on config load (`SyntaxError: Unexpected token '*'`) although the file read as a valid comment. **Rule:** write any header that quotes a glob with `//` line comments, and run `node --check <file>` on every shipped `.mjs` before publishing — reading the file cannot catch this.

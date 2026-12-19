# nextjs route — Next.js 16 render/action/route patterns

For `civiltekk-test-generation-skill` route `nextjs`. The shared 6-step
lifecycle (framework detection, scenario generation, confirmation,
executability verification) lives in `framework.md`; this file carries only
the Next-16-specific patterns.

## What this route covers

Unit tests for Next.js 16 App Router Server/Client Components, Server
Actions, `app/api/*/route.ts` handlers, hooks, and utilities — plus
Playwright E2E for routing and navigation when detected and explicitly
requested.

**Hard requirement:** all generated tests must pass `npm run test` before
any PR — enforced downstream by `civiltekk-pr-workflow-skill` create route
(gate contract: `verification-loop-skill`).

## Next.js 16 testing rules (the version-specific part)

- **Server Components** are async: `render(await ServerComponent())`; no hooks in tests of them
- **Client Components**: `render(<ClientComponent/>)` + interaction via `user.click(screen.getByRole(...))`
- **Server Actions**: plain async functions — call directly with FormData: `await serverAction(formData)`
- **API routes**: Request/Response handlers — `const res = await POST(new Request('http://localhost', { method: 'POST', body }))`; assert status/json
- **Framework choice**: Vitest recommended for Next 16 (ESM-native, faster); Jest works with more config; Playwright for E2E (detect from package.json; E2E only when explicitly requested)
- **E2E API mocking**: `page.route('**/api/x', route => route.fulfill({ status, contentType, body }))` — cover 200, error status, and slow-response cases

## Mock hygiene

Route-handler tests fake `Response` objects: give every fake a real
`headers` (`new Headers({...})` or a plain object), never an auto-created
mock attribute — a truthy phantom `headers.get()` masks missing-header bugs
the same way in every language. Canonical case, wrong/right examples, and
the detection command: `framework.md` §Mock Pitfalls
(`mock-headers-magicmock-truthy`).

## Scope: which change deserves which test

Decide from what the change *does* — before `framework.md` Step 3 generates scenarios. Most appearance changes deserve no test at all.

| Change | Test | Tool |
|--------|------|------|
| Appearance only — colour, spacing, radius, shadow, font, tokens, class names, CSS text, markup snapshots | none: an eye check on the style guide plus before/after screenshots in the PR | — |
| Component behaviour — output for given data, enabled or disabled, validation, formatting, click → state, role and name | unit; query by role or text, never by class | Vitest + Testing Library |
| A user flow across components, pages or the server | e2e (desktop) | Playwright |
| Screen-size behaviour — a control stays reachable, drawer vs sidebar, no sideways scroll | cross-viewport e2e, and only these | Playwright projects |
| Theme readability — every colour pair the UI renders, in every theme | the one token contrast test | Vitest, node environment |

Rule of thumb: if a designer could change it without a product owner noticing, do not test it.

**Keep-list — looks visual, protects a function.** These stay and form the allow-list of the lint rule below: a minimum input size that stops zoom-on-focus; a minimum tap-target size; JS and CSS agreeing on breakpoints; a theme preference saved on click; colour maths; a status → label mapping; "holds its viewport" e2e specs.

**Banned assertions** (outside the keep-list): `toHaveClass`, `toHaveStyle`, `toMatchSnapshot`, `toMatchInlineSnapshot`; reading `.className` to compare it; reading a stylesheet's text to assert on it.

```js
// eslint.config.mjs — the keep-list is explicit and only ever shrinks
{
  files: ['**/__tests__/**/*.{ts,tsx}', '**/*.test.{ts,tsx}'],
  ignores: ['src/__tests__/touch-targets.test.tsx', 'src/__tests__/breakpoint-parity.test.ts'],
  rules: {
    'no-restricted-syntax': ['error',
      { selector: 'MemberExpression[property.name=/^(toHaveClass|toHaveStyle|toMatchSnapshot|toMatchInlineSnapshot)$/]', message: 'Appearance is not asserted: query by role or text, or move the file to the keep-list.' },
      { selector: "MemberExpression[property.name='className']", message: 'Do not assert on class names.' },
      { selector: "CallExpression[callee.name='readFileSync'] Literal[value=/\\.css$/]", message: 'Do not assert on stylesheet text; the one token contrast test owns theme readability.' },
    ],
  },
}
```

**Vitest project split.** Plain logic stops paying for a fake browser: `*.test.ts` runs in node, `*.test.tsx` in jsdom. Inline projects inherit the root options (aliases, `setupFiles`), and the command does not change.

```ts
// vitest.config.ts — Vitest 3.2+ (`projects`; the older `workspace` option is deprecated)
import { defineConfig } from 'vitest/config'

export default defineConfig({
  test: {
    projects: [
      { test: { name: 'logic', include: ['**/*.test.ts'], environment: 'node' } },
      { test: { name: 'dom', include: ['**/*.test.tsx'], environment: 'jsdom' } },
    ],
  },
})
```

A `.ts` test that touches DOM APIs opts in per file with a first-line `// @vitest-environment jsdom`.

**Cross-viewport rule.** Only screen-size *behaviour* specs run across viewports. Appearance-only specs stay desktop-only.

**The one contrast test.** Theme readability is one token-level test, never one per component. `design-token-system-skill` ships the template (`templates/theme-contrast.test.ts`) and its zero-dependency helper; add a pair to its table rather than writing a new test.

## Scenario coverage checklist

SSR render + props for Server Components; `'use client'` interactivity + state updates; routing/navigation; image optimization; metadata generation.

### Page status and deployed loading fallbacks

- **Initial HTTP response.** Send a direct document `GET` to the page URL (`Accept: text/html`), with the session state that triggers the outcome. For example, use a session that can reach the missing-resource check for a 404, or no session for a login redirect. Disable redirect following (Playwright [`APIRequestContext.get`](https://playwright.dev/docs/api/class-apirequestcontext#api-request-context-get-option-max-redirects) supports `maxRedirects: 0`). Assert `404` for the missing resource; for a redirect, assert the expected status (for example, `307` for a page `redirect()`) and separately assert its `Location` header.
- **Rendered outcome.** In a separate browser check, assert the not-found UI or the redirect destination and its UI. Client navigation and redirect following can hide the first HTTP response. A streamed `200` that shows not-found UI or redirects in the browser does not satisfy the initial-status assertions.
- **Deployed streaming.** Use a cold, direct document navigation (fresh browser context with the needed session, no client-side navigation or prefetch) through the actual deployed host, proxy and auth path. Use a controlled slow server read that isn't served from cache. First, use a streaming HTTP client to verify that the document delivers the fallback HTML bytes while the read is still pending; headers or a completed body alone cannot prove this. Separately, verify that the browser visibly shows the fallback while the read is pending and then replaces it with final content. A local result doesn't establish deployed behavior. If either check lacks evidence, keep the default: await independent server reads in parallel without a streamed fallback.

> Removed 2026-09: the 500-line step-by-step workflow (framework detection transcripts, per-artifact scenario walkthroughs, full Vitest/Jest config listings, generated-example dumps), Best Practices/Common Issues/Troubleshooting ceremony — framework-generic testing knowledge; kept the Next-16-specific render/action/route patterns and the pass-before-PR contract.

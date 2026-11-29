# TypeScript/JavaScript review checklist

> **Load rule:** read when the diff names TypeScript/JavaScript (`.ts` / `.tsx` / `.js` / `.jsx`). Carries the checklist, framework-specific checks, and this language's consumer-coverage grep patterns for the direct-consumer gate (no CodeGraph). Home: the `language-review-checklists-skill` router (SKILL.md).

## TypeScript/JavaScript Review Checklist

1. Type Safety
   - No `any` types (use `unknown` if truly unknown)?
   - Proper generic constraints?
   - Discriminated unions for state modeling?
   - `readonly` for immutable data?
   - Proper `null`/`undefined` handling (optional chaining, nullish coalescing)?
   - Type guards and narrowing correct?

2. Modern ES Patterns
   - `const` over `let`, `let` over `var`?
   - Arrow functions for callbacks?
   - Destructuring where appropriate?
   - Template literals instead of string concatenation?
   - `async/await` over raw promises?
   - ES modules (`import/export`) over CommonJS?

3. React / Next.js (if applicable)
   - Component naming: PascalCase?
   - Hooks rules followed (no conditional hooks)?
   - Proper `useMemo`/`useCallback` (not overused, not missing)?
   - Server vs Client Components correctly separated?
   - Key props on lists (stable, unique)?
   - No prop drilling beyond 2 levels (use context or state management)?

4. Error Handling
   - Proper error boundaries in React?
   - try/catch around async operations?
   - Error types specific (not generic `Error`)?
   - Proper error propagation in async chains?

5. Security
   - No `eval()`, `Function()`, or `innerHTML` with user input?
   - XSS prevention (proper escaping/sanitization)?
   - No hardcoded API keys or secrets?
   - CORS configured correctly?
   - Input validation with Zod/schemas at API boundaries?

6. Performance
   - Bundle size awareness (no unnecessary imports)?
   - Lazy loading where applicable?
   - Proper memoization strategy?
   - No unnecessary re-renders in React?
   - Efficient data fetching patterns (SWR, React Query)?

7. Testing
   - Jest/Vitest conventions followed?
   - Testing Library patterns (user-centric queries)?
   - Mock usage appropriate (not over-mocked)?
   - Async test patterns correct?

### TypeScript/JavaScript Framework-Specific Checks

| Framework | Key Patterns to Check |
|-----------|----------------------|
| **Next.js** (verify current major version) | App Router patterns, Server Actions, metadata API, proper `"use client"` directives |
| **React** (verify current major version) | Server Components, Suspense boundaries, use() hook, transition patterns |
| **Node.js** | Stream handling, proper error events, graceful shutdown, no synchronous I/O |
| **Express/Fastify** | Middleware ordering, error handling middleware, request validation |

**React Anti-Pattern**: `civiltekk-react-quality-skill` routes `hooks-antipatterns` (hooks) + `render-antipatterns` (render). **TypeScript DRY**: same skill, route `ts-dry`.

### TypeScript/JavaScript
- Imports: `grep -rn 'import\s\+.*from\s\+[''"]\./.*<module>' --include="*.ts" --include="*.tsx"`
- Type references: `grep -rn ':\s*<TypeName>' --include="*.ts" --include="*.tsx"`
- Component usage: `grep -rn '<ComponentName' --include="*.tsx" --include="*.jsx"`
- Hook usage: `grep -rn '<hookName>\(' --include="*.ts" --include="*.tsx"`

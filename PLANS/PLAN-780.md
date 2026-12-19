# PLAN: Make Next.js loading guidance host-aware

**Branch**: feat/780
**Issue**: https://github.com/darellchua2/civiltekk-skills/issues/780
**Base**: dev

## Acceptance Criteria

- [ ] The architecture reference and page template agree that parallel independent server reads are the default and explain when to skip a streamed fallback.
- [ ] The Next.js testing reference distinguishes initial HTTP status from rendered UI, and explains how to verify fallback delivery on the deployed host.
- [ ] Guidance is host-neutral and leaves deployment choices to the consuming repo.

## Dependency & Consumer Map

| Node | Depends on | Consumers | Change risk |
|---|---|---|---|
| `skills/civiltekk-nextjs-skill/references/app-architecture.md` | Next.js App Router status and streaming semantics | Architecture skill users; page template | Low |
| `skills/civiltekk-nextjs-skill/templates/page.tsx` | Architecture reference | Developers using the page skeleton | Low |
| `skills/civiltekk-test-generation-skill/references/nextjs.md` | Initial HTTP semantics and deployed behavior | Developers writing Next.js test coverage | Low |

## Implementation Phases

### Phase 1: Define the default and how to verify an exception

- [ ] **1.1** Document the host-neutral decision in the architecture reference.
    — **Why:** A loading fallback adds no perceived benefit when the deployed host buffers the response and can compromise HTTP status when it flushes early.
    — **Done when:** The reference preserves parallel independent reads, puts critical status decisions before any boundary that can flush (including enclosing Suspense and ancestor `loading.tsx`), and makes streaming opt-in based on deployment evidence.
    — **Consumers affected:** Next.js architecture skill users.
- [ ] **1.2** Align the page template with the architecture reference.
    — **Why:** The skeleton is the quickest way to apply the default correctly.
    — **Done when:** Comments explain the no-stream default and where status-producing decisions belong. The sample retains parallel reads, redirects, data-derived not-found, generic load-error notice and success rendering.
    — **Consumers affected:** Developers copying the page skeleton.
- [ ] **1.3** Document initial-status and deployed fallback checks in the test reference.
    — **Why:** Rendered navigation and local fallbacks can mask a wrong response status or a buffering deployed host.
    — **Done when:** The guidance uses a direct document request with redirects disabled and the session state that triggers each outcome. It asserts 404 for a missing resource and the expected redirect status and `Location` for a redirect. It checks rendered outcomes separately. For streaming, it requires a cold direct navigation and a controlled slow read through the real host, proxy and auth path, showing both early fallback bytes and a visible fallback before final content. If either is unproven, keep the default.
    — **Consumers affected:** Next.js test authors.

## Technical Notes

- Follow official Next.js and Playwright semantics. Preserve repo self-containment and the template's current functionality. No installer, runtime or app changes.

## Dependencies

- No dependency on the separate hosting evaluation or the org skill pointers.

## Risks & Mitigation

- A different host, proxy or authentication path can change the result. Require evidence from the targeted deployment path and separate raw response checks from browser UI checks.

## Trace

- Baseline: `4424137d` contains the parallel-read default but does not state a deployed streaming check or how to verify the first HTTP response on a page.
- Plan review: defined the direct no-follow status assertions, visibility and byte-delivery evidence, ancestor-boundary check, and sample behaviors to preserve. The ticket documents these checks; it does not require a deployed run.

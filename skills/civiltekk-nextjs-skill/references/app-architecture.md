# Route `app-architecture` — server-first structure for Next.js 16 App Router apps (values)

Values for `civiltekk-nextjs-skill` route `app-architecture`. The host SKILL.md
carries the METHOD (detect route → load this file → apply); this file carries
the structure standard: what runs where, where code lives, and how
dependencies are judged. Verified against the Next.js 16.5 docs.

## What this route covers

- Server-first pages with small client islands, and the only valid reasons for `"use client"`
- The `page.tsx` → one client page container split, with initial data loaded on the server
- Server actions as the API layer, `server-only` guards, and the state ladder
- Levels and import direction, a folder-purpose template, the rule of two, a reuse-first decision tree, a move protocol
- A dependency ladder and a standing review rule for every dependency

Use when: deciding whether a file needs `"use client"`; a page that loads its data in the browser; a question of the form "where does this file go?" or "can X import Y?"; moving or splitting a folder; adding, replacing or reviewing a dependency.

## What runs where

| Layer | Runs | Owns | Never |
|-------|------|------|-------|
| `page.tsx` | server | `params` / `searchParams`, guards (`redirect`, `notFound`), initial data, the permission set, `metadata`, page chrome | hooks, padding and width, business UI |
| Client page container (`<Feature>PageContainer`) | client | interaction state, dialogs, mutations, refresh after a mutation, client-only reads (polling, SSE, a tab that loads when opened, search-as-you-type) | an initial-load fetch in `useEffect`; copying server props into `useState`; page chrome; calling the backend directly |
| Route-local pieces (`_containers/<route>/components`) | client (inherited) | pieces only this route uses | reuse from another route (promote instead) |
| Route hooks (`_containers/<route>/hooks`) | client | the only place container code calls server actions (`use<X>Mutations`, `use<X>Polling`) | UI |
| Server action files (`'use server'`) | server | the API layer: call, validate, authorize, revalidate, return a typed result | UI imports |
| Server-only modules (session, tokens, request headers) | server | `import 'server-only'` on the first line | a client import (the build fails) |

Folders prefixed with `_` are private: Next.js excludes them from routing, which is what makes `_containers` safe inside `app/`.

## Valid reasons for `"use client"`

| Valid | Not valid |
|-------|-----------|
| Browser APIs: camera, microphone, geolocation, storage, viewport, `window` | Showing data |
| Drawing surfaces: WebGL, canvas, maps, PDF renderers | Formatting, layout, links |
| Live updates: SSE, polling | Badges, cards, headers |
| Rich editors: diagramming, form-building, annotation tools | Initial data loading (load it in `page.tsx`) |
| State between clicks: dialogs, menus, tooltips, selection, drag | Filters, tabs, pagination (put them in the URL) |
| Optimistic UI | A context provider's children (pass them as `children`) |

`"use client"` marks a boundary: everything a client component imports joins the client bundle. Push the directive to the leaves. A third-party component that uses client features without the directive gets a one-line client wrapper of its own.

## The standard page

`templates/page.tsx` is the skeleton. Four steps, in this order:

1. **Route input** — `params` and `searchParams` are Promises: `await` them (or `use()` in a client component). Reading `searchParams` makes the page render per request.
2. **Guards** — resolve session, onboarding, and any missing-resource checks that don't need the initial data before starting those reads.
3. **Initial data** — start independent server reads together and await them in the page (for example, with `Promise.all`). Resolve any data-dependent `notFound()` or `redirect()` here. Never refetch the initial data on the client.
4. **Chrome and body** — the page shell with its slots, and exactly ONE client container as the body. Actions and toolbar entries that need container state are self-contained islands (a button with its own dialog), or the state moves to the URL (`?dialog=create`, `?tab=x`).

Rules that keep the split honest:

- Props are serialized for the client: pass the fields the container uses, not whole records. Props must be serializable.
- The container reads its props directly. After a mutation the server re-renders and the props update — so `useState(initialItems)` is a bug, not a sync.
- A client component may receive server-rendered content as props (`children`, slots): that is how islands stay small.
- Context is not available in server components; a provider is a client component that accepts `children`, rendered as deep in the tree as possible.
- Pages marked `"use client"` are out of scope for this standard by definition — remove the directive first.

### When to stream a loading fallback

- **Default:** await the parallel reads without adding a `loading.tsx` or `<Suspense>` fallback around them.
- **Protect the initial HTTP status.** Resolve status-critical `notFound()` and `redirect()` decisions, including any reads they depend on, before any boundary can flush. Check enclosing `<Suspense>` and `loading.tsx` in the route segment and its ancestors: putting a guard at the top of `page.tsx` still leaves it inside those boundaries. Once the headers are sent, Next.js can show not-found UI with a `200` or send a redirect in the HTML instead of returning an HTTP redirect. If a shell can flush before a decision, move the decision earlier or skip streaming on that path.
- **Opt in per deployment path.** Use a cold, direct document navigation with a controlled slow server read through the actual deployed host, proxy and auth path. Confirm separately that fallback HTML bytes arrive while the read is pending and that the browser visibly shows the fallback before final content. If either is unproven, keep the default. Each consuming repo decides whether to opt in.

Next.js docs: [`loading.js` and HTTP status](https://nextjs.org/docs/app/api-reference/file-conventions/loading#status-codes), [`redirect`](https://nextjs.org/docs/app/api-reference/functions/redirect), and [streaming and proxy buffering](https://nextjs.org/docs/app/guides/self-hosting#streaming-and-suspense).

## Server actions are the API layer

- One `'use server'` file per feature (the directive at the top covers every export). Server actions cannot be defined in client components; they are imported.
- Every action, in order: **authorize** (session and permission) → **validate** the input (a schema parse) → call the backend → **validate** the response → return a discriminated result (`{ ok: true, data } | { ok: false, error }`).
- After a mutation, call `revalidatePath` or `revalidateTag`, or `refresh()` from `next/cache`, so the page re-renders with fresh data. `redirect()` throws — call it last.
- Server actions are reachable through direct `POST` requests, so an action without its own authorization check is open regardless of what the `proxy.ts` matcher covers. A proxy matcher that excludes a path also skips the server actions used on that path.
- The client dispatches server actions one at a time. Parallel data loading belongs in server components (`Promise.all`), not in several actions fired from an effect.

## `server-only` guards

Put `import 'server-only'` on the first line of every module that reads a session, a token or request headers. A client component that imports it — even transitively — fails the build with a clear error. Installing the `server-only` package is optional: Next.js handles the import itself (install it only for its type declarations). In unit tests, alias `server-only` to an empty module.

## State ladder

Pick the lowest rung that works; never skip to a library.

| State | Tool | Library |
|-------|------|---------|
| Server data | loaded in `page.tsx`, changed through server actions, refreshed with `revalidatePath` | none |
| Forms | `<form action={serverAction}>` + `useActionState` + schema validation | none |
| Shared client state between distant components | one store module in `stores/`, created once | at most one store library per app |
| Browser subscriptions (viewport, media queries, storage, online) | `useSyncExternalStore` hooks | none |
| Filters, tabs, pagination, which dialog is open | the URL (`searchParams`) | none |
| Rarely changing context (theme, session, locale) | React Context in a client provider | none |
| Local UI state | `useState` / `useReducer` | none |

## Levels and import direction

| Level | Folder | May import |
|-------|--------|------------|
| L0 Tokens | the global stylesheet (`app/globals.css`) | — |
| L1 Base components | `components/ui` — primitives and the only `cva` variants | L0, the class-merge helper, approved UI libraries |
| L2 Product components | `components/*` — app-wide composed pieces | L0–L1 |
| L3 Shared engines | folders used by two or more features (viewers, upload, editors) | L0–L2 |
| L4 Features | `features/<feature>` with an `index.ts` public API | L0–L3; other features only through their `index.ts` |
| L5 Route containers | `app/**/_containers/<route>` | L0–L4 |
| L6 Route files | `page.tsx`, `layout.tsx` | L2–L5, server actions, server-only modules |
| Shared libraries | `lib`, `hooks`, `config`, `types` | never a component |

A level imports downward only. A shared library that imports a component sits at the wrong level; two features that import each other's internals are one feature or need an L3 engine between them. Enforce with an ESLint `no-restricted-imports` or `import/no-restricted-paths` block once the violations are fixed on touch.

## Folder-purpose template

Every folder has one stated purpose. Copy this table into the repo's conventions document and fill in the repo's own folders; a file's location follows from it.

| Folder | Purpose | Put here | Never here |
|--------|---------|----------|------------|
| `app/` | Routes | `page.tsx`, `layout.tsx`, route handlers, `_containers/<route>/` | components reused by another route; business logic |
| `components/ui/` | L1 base components | primitives, `cva` variants | feature UI |
| `components/` | L2 product components and L3 shared engines | app-wide pieces; engines used by two or more features | anything only one feature uses |
| `features/<feature>/` | One business feature | `components/`, `hooks/`, `lib/`, `stores/`, `types.ts`, `index.ts` | another feature's internals |
| `lib/` | Non-UI code | the server-action layer, auth, pure utilities | React components |
| `hooks/` | App-wide hooks | `useSyncExternalStore` hooks for browser APIs | feature hooks (they belong to the feature) |
| `config/`, `types/` | Static configuration; cross-feature types | route maps, shared DTO types | runtime fetching; feature-only types |
| `test/` | Test support | setup, mocks, factories, fixtures | production code |
| `proxy.ts` | Request proxy | auth routing, rewrites, headers | authorization (verify inside each server action) |

## Rule of two

Used by two or more features → shared (L2 or L3). Used by one → it belongs to that feature. Promote on the second real use, never on a forecast.

## Reuse-first decision tree — "I need a component"

1. Is there an existing host for this kind of surface (page shell, list, dialog, viewer, upload, navigation)? → use it and fill its slots.
2. Does a product component (L2) already do it? → use it with props.
3. Needs a different look? → add a `cva` variant in L1. Never copy a component; never change its identity through `className`.
4. Only one route needs it → `_containers/<route>/components/`.
5. One feature, several routes → `features/<feature>/components/`.
6. Two or more features → promote to L2 or L3; strip feature words from its name and props.
7. Must it run in the browser? Only for a valid `"use client"` reason; otherwise no directive.

## Move protocol

One folder per pull request. A move carries no logic change and no rename.

1. **Re-measure**: list every importer of the old path — source, tests, `vi.mock('…')` strings, ESLint config and ratchet lists, docs, agent instruction files, CI.
2. **`git mv`** the folder, so history follows it.
3. **Codemod** the import specifiers on the whole list from step 1, not only under `src/`.
4. **Fix** relative imports that reached outside the moved folder.
5. **Add or refresh** the new home's `index.ts` (its public API).
6. **Full verify**: typecheck, lint, unit tests, build, a circular-import check.
7. **Update** the folder-purpose table in the same pull request.

## Dependency ladder

| Rung | Choose | Examples |
|------|--------|----------|
| 1 | The browser | `fetch`, `URLSearchParams`, `IntersectionObserver`, `localStorage`, Web Animations |
| 2 | The framework | React and Next.js: `<form action>`, `useActionState`, `useSyncExternalStore`, `next/image`, `next/font` |
| 3 | An approved dependency | one already on the record with an entry-point file |
| 4 | A new dependency | only with the justification below |

A new dependency must be: server-safe, or confined to one client leaf · recorded for installed-package count and size · maintained · imported through ONE entry-point file · free of overlap with a dependency already on the record. Enforce the entry point with `no-restricted-imports`.

## Dependency review rule

- Every runtime and dev dependency has one record in `templates/dependencies.md`: purpose, entry-point file, installed and latest versions, docs link, last review, verdict.
- A review reads the CURRENT docs and the changelog for the installed → latest range and answers four questions:
  1. Are we using a deprecated or discouraged API?
  2. Do we diverge from the documented recommended pattern?
  3. Does a newer feature replace another dependency, or our own code?
  4. Is the package still maintained?
- Findings become tickets. Reviews happen on every major version bump, quarterly, and whenever a dependency is added.

## Anti-patterns

- A `page.tsx` marked `"use client"`; a container that fetches its initial data in `useEffect` (a spinner arrives first).
- `useState(initialItems)` — server props copied into state.
- A second variant map beside `cva`; a wrapper that restyles its primitive.
- A shared library importing a component; one feature importing another's internals.
- A server action without its own authorization check.
- A package imported directly from dozens of files instead of its entry point.

## Related

Route `scaffold` of this skill (project bootstrap and layout) · route `image-usage` · `design-token-system-skill` (tokens, tones, the one contrast test) · `civiltekk-react-quality-skill` (hook and render anti-patterns) · `civiltekk-test-generation-skill` route `nextjs` (which change deserves which test).

Docs: Server and Client Components · `page.js` · Mutating Data · Server Actions · `proxy.js` · Project Structure — all under `nextjs.org/docs/app`.

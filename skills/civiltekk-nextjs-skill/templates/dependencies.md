# Dependencies

One record per runtime and dev dependency. A review reads the CURRENT docs and
the changelog for the installed → latest range, answers the four questions, and
files its findings as tickets.

| Package | Installed | Purpose | Entry-point file | Latest | Docs · changelog | Last reviewed | Verdict |
|---------|-----------|---------|------------------|--------|-----------------|---------------|---------|
|         |           |         |                  |        |                 |               |         |

- **Entry-point file** — the one module the rest of the app imports the package from (`no-restricted-imports` enforces it).
- **Verdict** — `keep` · `replace` (name the replacement ticket) · `remove` (unused or dead) · `watch` (maintenance concern).

## Adding a dependency — justification

- [ ] Server-safe, or confined to one client leaf
- [ ] Installed-package count and bundle size recorded
- [ ] Maintained (release cadence, responsive maintainers)
- [ ] One entry-point file
- [ ] No overlap with a dependency already on the record

## Review record — `<package>` (<date>)

- **Read:** docs sections … · changelog `<installed>` → `<latest>`
- **1. Deprecated or discouraged API in use?**
- **2. Divergence from the documented pattern?**
- **3. New feature that replaces another dependency, or our own code?**
- **4. Still maintained?**
- **Findings → tickets:**

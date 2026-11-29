# Review axes — the checkable rubric

> **Load rule:** read when running the axis scan (§2 step: axis scan) — per review type, load the axes your target needs.

## §3. Review Axes

The rubric. Every axis has concrete, verifiable items — an axis with no
evidence produces no finding.

### Axis 1 — Directory structure
- [ ] Feature-first vs layer-first: does the layout match the dependency rule the code claims?
- [ ] Modules live where their consumers look for them (no orphan packages reachable only by deep paths)
- [ ] Entry points and wiring are discoverable (config, DI composition, bootstrap)

### Axis 2 — Dependency direction
- [ ] Dependencies point inward (domain ← infrastructure); no domain file imports a framework/infra module
- [ ] No circular module dependencies (verify via call graph, not just imports)
- [ ] Layer skips are intentional (a documented shortcut) or absent

### Axis 3 — Coupling & cohesion
- [ ] Change amplification: a concept change touches one module, not N
- [ ] No god module (one file half the consumers import for unrelated reasons)
- [ ] Shared mutable state is owned (single writer or guarded); implicit temporal coupling is named

### Axis 4 — Pattern appropriateness
- [ ] Patterns are load-bearing, not decorative (a factory with one product, an interface with one impl = smell)
- [ ] **Global singleton mutation** — `global _service` hides coupling and skips lifecycle; prefer DI (provider-injected state)
- [ ] **Claim-check for secrets** — plaintext credentials never touch durable history (logs, workflow state); opaque claim IDs with TTL + single-read `pop()`
- [ ] **Atomic conditional UPDATE** — state transitions use compare-and-set (`UPDATE ... WHERE expected_state RETURNING`), not read-then-write TOCTOU

### Axis 5 — Complexity hotspots
- [ ] Cognitive load concentrated where change is frequent (hot paths are simple; cold paths may be clever)
- [ ] No deep inheritance/abstraction chains (≥4 hops to trace one behavior = finding)
- [ ] Error paths are as designed as happy paths

### Axis 6 — Security architecture
- [ ] Authz checks fail closed (missing role/claim → deny)
- [ ] Trust boundaries validate input; internal boundaries do not re-trust upstream
- [ ] Data leakage: secrets/PII absent from logs, error messages, and durable workflow state

### Axis 7 — Extensibility reality (YAGNI lens)

<!-- Ponytail lens derived from plugins/ponytail/SKILL.md (vendored v4.10.0); re-sync when the ladder or "when NOT to be lazy" semantics change -->

- [ ] A layer/seam added for a future consumer that does not yet exist is an architecture smell even when the code is clean — name the concrete future need or flag it
- [ ] The design makes the *next* change cheap, not every imaginable change cheap
- [ ] When two architectures both hold, the boring, fewer-component one wins unless a named future need blocks it

This complements the dependency rule (axis 2). It does **not** weaken boundary
discipline or the §5 gate.

---

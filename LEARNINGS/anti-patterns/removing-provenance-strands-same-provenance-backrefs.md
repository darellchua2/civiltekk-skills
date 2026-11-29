# Removing a provenance marker strands "(same provenance)" back-references beside it

- **Category**: anti-pattern
- **Confidence**: 0.85
- **Scope**: project
- **Date**: 2026-11-29

## Anti-pattern

Inline provenance markers travel in packs: a pattern line carries
`(provenance: <origin>/LEARNINGS)` and the *next* pattern in the same list
says `(same provenance)`. Sweeps that remove only the marker tokens
(`canvastekk`, `PLAN-GIT-312`) leave the back-reference pointing at nothing —
a dangling reference no token sweep can catch, because `(same provenance)`
matches none of the swept tokens.

## Context

#710's origin sweep removed `(provenance: canvastakk-frontend-nextjs/LEARNINGS)`
from `skills/civiltekk-nextjs-skill/references/threejs.md:23`; the next pattern
on that line, `perspectivecamera-cast-after-swap (same provenance)`, dangled.
Caught only by the Step 9 diff review, not by the AC4 token grep.

## Fix

After removing any provenance/attribution marker, run a back-reference sweep
over the touched file for `same provenance`, `(provenance`, and `Provenance:`
and resolve each hit: delete it, or inline the value it referenced. The
removal edit and the back-reference sweep are one step, not two.

Related: `anti-patterns/directory-scoped-rename-sweep-misses-root-docs.md`
(the file-set half of the same sweep failure — grep defines the set, and the
grep's tokens must include the back-reference forms).

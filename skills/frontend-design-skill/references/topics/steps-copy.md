# frontend-design-skill — Steps + copy

**Load when:** executing a build start-to-finish or writing UI copy. **WHAT:** the 7-step flow (analyze, plan + anti-generic gate, direction, structure, visuals, motion, refine) and the product-copy rules.

## Steps

1. **Analyze**: subject, audience, constraints; ask if direction ambiguous
2. **Plan + anti-generic gate**: draft the compact plan (4-6 named hex values, typeface roles, layout as one-sentence prose + ASCII wireframe, principles) — then test it: would you ship this for any similar brief? Revise whatever reads generic and note what changed before writing code
3. **Choose direction + signature element**; fonts + palette as CSS variables; motion strategy
4. **Structure**: semantic markup, intentional layout, mobile design first-class
5. **Apply visuals**: tokens → typography → atmosphere → spatial composition
6. **Motion & polish**: the one orchestrated page-load moment, hover/press states that answer the interaction, custom easing
7. **Refine & verify**: multiple viewports, WCAG AA contrast, `prefers-reduced-motion`, visible keyboard focus — and confirm it does NOT read as generic AI output

## Copy

Words are design content, not decoration. Name things in the user's vocabulary ("notifications", not "webhook config"). Active voice; CTAs state the outcome ("Save changes", not "Submit"). Keep one name per action across the whole flow (a "Publish" button yields a "Published" toast). Errors explain what happened and how to fix it — they don't apologize and are never vague. Empty states invite action. Sentence case, plain verbs, no filler.

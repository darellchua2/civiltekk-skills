# Mode `--soft` — interactive execution

> **Load rule:** invoke with `--soft`. Interactive per-phase execution with prompts at each gate.

## Mode `--soft` — interactive execution

**Step 0 — Verbatim playbook discipline (anti-drift):** transcribe the PLAN's steps into the session todolist VERBATIM before any task todos; skipped steps STAY as `skip: <reason>` entries (silent deletion is drift); task todos append after, never interleave; at each phase boundary, diff todolist vs PLAN — every deviation must be a visible `skip:` or a completed step.

**Step 1 — Current state:** first incomplete phase: `awk '/^### Phase/{phase=$0} /^- \[ \]/{print phase; exit}' "$PLAN_FILE"` (awk form is robust to 4-line atomic steps); next step = first `- [ ]`.

**Step 2 — Execute:** (1) surface consumers before mutating; (2) group related steps; (3) delegate — tests → `testing-subagent`, docs → `documentation-subagent`; refactor/clean and build/deploy → directly (`code-review-subagent` is read-only — review only, not implementation); (4) verify each step's `Done when` before `[x]`.

**Step 3 — Tick per phase, commit once at the end:** when all phase tasks complete + acceptance criteria met + tests pass → tick checkboxes + write Done lines in the PLAN (working tree only — no commit), confirm applied, next phase. At end of run, land the single trailing tick commit: `git add "$PLAN_FILE" && git commit -m "docs(plan): tick ${PLAN_FILE##*/} — run complete"` — the only `docs(plan)` commit a `--soft` run produces.

**Step 4 — Final validation:** `awk '/^## Acceptance Criteria/{f=1;next} /^## /{f=0} f && /^- \[ \]/' "$PLAN_FILE"` — reads to the next `## ` heading (no fixed line window); empty → done; else list remaining criteria.

**Step 5 — Report:** per phase — branch, PLAN path, phase progress (done/total), recent completions, next steps.

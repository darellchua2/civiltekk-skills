# Taking a bats suite verdict from `tail` loses the failing test's name

- **Category**: anti-pattern
- **Confidence**: 0.85
- **Scope**: project
- **Date**: 2026-11-29

## Anti-pattern

Running a full `bats tests/` and reading only `| tail -2` (or any fixed tail)
throws away the `not ok` lines — on a red run you know the exit code without
knowing WHAT failed, and the re-run costs another ~7 minutes (or worse, the
red is a transient that never reproduces, and the failure name is gone for
good).

## Context

#718's first full run after a roster change exited 1; the test name was lost
to `tail -2`. 27 subsequent runs never reproduced it. The investigation
required a second full run with output persisted to a file.

## Fix

Always persist the full log and grep it: `bats tests/ >
/tmp/opencode/bats-full.log 2>&1; echo "exit: $?" >> ...` — then
`grep -A12 '^not ok' <log>`. For isolation, bound each file:
`timeout 150 bats <file>` per file. Never take a suite verdict from a
truncated view.

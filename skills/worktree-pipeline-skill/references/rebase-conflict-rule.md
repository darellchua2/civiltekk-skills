# Rebase conflict rule (resume / 6f / 10a holds)

**Load when:** a hold resume, 6f early-leg resume, or 10a overlap-hold
rebase rebases `feat/<KEY>` onto the updated base — load before resolving
the first conflict. **WHAT:** the three-step conflict discipline — `set -e`,
marker-check before staging, whole-branch sweep after — that keeps
half-resolved files and buried markers out of history.

**Signature (when this rule applies):** every hold resume that rebases
`feat/<KEY>` onto the updated base — the Step 1 blocked-by resume, the 6f
early leg, and the 10a overlap-hold resume.

**Mechanism:**

1. The resolver runs under `set -e` — a failed assertion stops the chain
   instead of staging a half-resolved file.
2. Before `git add` + `git rebase --continue`, marker-check the resolved
   file — either `git diff --check` (reports `leftover conflict marker`
   while the path is unresolved) or a grep for the marker lines:
   `grep -nE '^(<{7}|={7}|>{7})' <file>` — non-empty output → keep
   resolving (the grep form also catches markers already staged or
   committed, which `git diff --check` does not).
3. After the rebase completes, sweep the whole branch — this must print
   nothing (git grep exits 1 on zero matches):
   `git grep -nE '^(<{7}|={7}|>{7})' $(git rev-list "origin/<base>..HEAD")`

**Test/evidence (why it exists):** a resolver that hit its own assertion
without stopping the shell staged its half-resolved file and
`git rebase --continue` buried conflict markers inside one commit (engine
#1855, caught and amended before the push).

Requires bash (git-bash/WSL on Windows).

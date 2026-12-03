# Classify CI red as inherited before spending fix rounds

Before fixing a red CI test on a PR branch, run the failing suite on a clean detached worktree of the merge base. If it fails there too, the failure is inherited baseline breakage (file one upstream ticket; `blocked-by` the queued work), not a regression — spending the bounded red-fix rounds guessing a foreign feature's intended contract strings wastes the budget and masks the real blocker. Reproduce-first turned a "my PR is red" into a 6-test baseline incident report (#739) in one step.

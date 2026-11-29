# Step 5 — Report

> **Load rule:** when Step 5 runs: the wrap-up report. Carries the report contract.

## Step 5 — Report

State exactly:

- **Enabled here**: list (e.g. `atlassian`) — takes effect on NEXT session start (opencode reads config at startup; no lazy-start mid-session)
- **Estimated per-session cost**: atlassian ~5–6.5k tok; codegraph ~1.2k + zai-web-search ~0.35k (both already default-on, GIT-336)
- **Rule blocks appended**: CodeGraph / LSP / Jira templates / none
- **Files written**: `.github/ISSUE_TEMPLATE/{bug_report.yml,feature_request.yml,config.yml}` (per file actually written; none if all already existed) + appended AGENTS.md blocks
- **Agent model pins written** (when the extra was accepted): `<id>.model = <value>` per pin + the scope (project `<repo>/opencode.json` / global), each effective on NEXT session start; global writes also report the `.bak-<timestamp>` backup path. Note: pinning the hidden agents (`title`, `summary`, `compaction`) does NOT make them selectable — they stay maintenance-only; pins are a cost/quality knob.
- **Revert**: delete the added `mcp.<server>` keys and `agents.<id>` entries (or the whole file if we created it); remove appended AGENTS.md blocks
- **Global untouched**: `~/.config/opencode/opencode.json` unchanged; other repos unaffected — EXCEPT a Global-scope model-pin write, which reports the exact keys added to the global file and its backup path

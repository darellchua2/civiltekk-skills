# Step 3 — Write (merge-write, delta-only)

> **Load rule:** when Step 3 runs: writing the project config. Carries merge-write mechanics.

## Step 3 — Write (merge-write, delta-only)

Target: `<repo>/opencode.json` (Global-scope model pins: `~/.config/opencode/opencode.json`). Create if absent; **never clobber existing keys** — deep-merge at the top level manually (read file, add only the chosen `mcp.servers.<server>` entries). Keep the file comment-free JSON.

Typical delta (FULL entry — mandatory):

```json
{
  "mcp": {
    "servers": {
      "atlassian": {
        "type": "local",
        "command": ["npx", "-y", "mcp-remote", "https://mcp.atlassian.com/v1/mcp"],
        "disabled": false
      }
    }
  }
}
```

Agent model-pin delta (model-pin extra accepted):

```json
{
  "agents": {
    "title": { "model": "provider/model" }
  }
}
```

Rules:
- **Full entries only**: v2 replaces `mcp.servers.<name>` **atomically** across config layers — a bare `{"disabled": false}` stub erases the global transport and yields an inert server. Copy `type`/`command`/`environment` from the global `~/.config/opencode/opencode.json` definition and set `disabled: false` (Atlassian OAuth flows via `mcp-remote`; see caveats)
- **Model-only agent entries are safe** (the atomicity rule does NOT apply): v2 merges agent definitions across config layers — scalars replace, permission rules append — so `agents.explore.model` preserves the global entry's permissions. Valid IDs: `explore`, `general`, `title`, `summary`, `compaction`. Never write `build`/`plan` pins.
- **Global target** (model pins with Global scope): back up first — `cp ~/.config/opencode/opencode.json ~/.config/opencode/opencode.json.bak-$(date +%Y%m%d_%H%M%S)` — then run the same merge procedure against the global file. This backup is mandatory and MUST be reported in Step 5. Absent global file → skip the backup (nothing to preserve) and create the file fresh with the merged result.
- If the file exists, preserve every other key verbatim (byte-stable elsewhere; pretty-print 2-space)
- Never write `disabled: true` to disable something globally enabled — the project layer is for opting IN

Merge procedure (MANDATORY when `<repo>/opencode.json` already exists — never Write-overwrite):

1. Read + validate the existing file: `jq . opencode.json` (if invalid JSON, STOP and show the user; do not guess)
2. Merge the delta with jq `*` deep-merge, existing file as base:

   ```bash
   jq -s '.[0] * .[1]' opencode.json delta.json > opencode.json.new && mv opencode.json.new opencode.json
   ```

   No `jq`? Same deep-merge (existing base, delta wins) with Node:

   ```bash
   node -e "
   const fs = require('fs');
   const base = JSON.parse(fs.readFileSync('opencode.json', 'utf8'));
   const delta = JSON.parse(fs.readFileSync('delta.json', 'utf8'));
   const isObj = (v) => v && typeof v === 'object' && !Array.isArray(v);
   const merge = (b, d) => { for (const k of Object.keys(d)) b[k] = (isObj(b[k]) && isObj(d[k])) ? merge(b[k], d[k]) : d[k]; return b; };
   fs.writeFileSync('opencode.json.new', JSON.stringify(merge(base, delta), null, 2) + '\n');
   " && mv opencode.json.new opencode.json
   ```

   (`delta.json` = the chosen blob — `{"mcp":{...}}` for server enables, `{"agents":{...}}` for model pins; `*` merges recursively, existing non-conflicting keys survive, delta wins on conflicts — which is exactly the chosen-enable set; type-conflicting keys replace, matching jq)
3. Diff-check: `git diff opencode.json` (or plain diff vs a pre-made backup) must show ONLY the added `mcp.*` / `agents.*` keys (whichever the accepted extras produced). For a Global-scope pin write, diff against the `.bak-<timestamp>` file instead of git.
4. No jq available? Read the file, hand-merge the `mcp` / `agents` keys into the parsed object, and Write the full merged result — never emit a file missing previously-present keys

Also in Step 1 detection: ALWAYS `cat <repo>/opencode.json` when present and show its current keys to the user before Step 2, so the menu reflects what is already enabled.

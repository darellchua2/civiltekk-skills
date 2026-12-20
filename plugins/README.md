# plugins/

OpenCode runtime plugins for this configurator. Glob-discovered by the OpenCode
plugin loader — no registration needed.

**Activation:** plugins load at service start. `deploy/setup.sh` restarts the
background service automatically when the deployed plugin set changes — but
only from an interactive terminal; headless runs (tests, CI, agent-driven)
print the `opencode service restart` instruction instead, so a deploy never
kills the session that launched it. Unchanged re-deploys never restart.

## Naming convention (#456)

| Prefix | Meaning | Deployed to OpenCode? |
|--------|---------|----------------------|
| `opencode-*.ts` | OpenCode runtime plugin (v2 `{ id, setup }` local port) | Yes — `deploy_plugins()` copies them to `~/.config/opencode/plugins/` |
| `kimi-*` | Reserved: future Kimi Code plugin ports | No (once the rule-4 filter lands) |
| `kilo-*` | Reserved: future Kilo Code plugin ports | No (once the rule-4 filter lands) |

Rules:

1. **Every OpenCode runtime plugin file starts with `opencode-`.** The loader
   glob-discovers every `*.ts` in this directory, so the prefix is what keeps
   foreign-runtime plugins out of OpenCode's load path once they exist.
2. **Plugin `id` fields are stable** and independent of filenames — they appear
   in logs and debug greps; do not rename them when renaming files.
3. **`vibeguard.config.json` stays put.** The plugin resolves it via a search
   path (<project>/.opencode/ → deployed copies); renaming it breaks the
   setup.sh and setup.ps1 legs at once.
4. **Before the first `kimi-*`/`kilo-*` plugin lands**, restrict
   `deploy_plugins()` (deploy/setup.sh) to `opencode-*.ts` + non-code support
   files (`ponytail/` vendored dir, `ATTRIBUTION.md` — it holds the MIT license
   texts for the vendored code; dropping it would ship MIT code without its
   license). Deferred from #456 by decision; until then "never auto-deployed"
   is by convention, not enforcement.
5. Historical records (`LEARNINGS/`, `PLANS/`) keep old paths —
   they are never rewritten.

## Built-in plugin directives in `opencode.json`

`deploy/opencode.json` ships `"plugins": ["opencode.browser",
"git+https://github.com/NeuralNomadsAI/opencode-agy-agent.git#main"]`. The first entry is a
directive for OpenCode's built-in browser plugin, not a package: the loader
resolves it against its built-ins, nothing is installed, and the local plugins
above stay zero-dependency.

The second entry is a git package: OpenCode clones it into its plugin cache on
next start. It registers the `agy-agent` provider, which runs Google's signed-in
Antigravity CLI (`agy acp`) over ACP — sign-in stays inside `agy`
(`agy login --no-browser`), and the models it lists are Gemini only: Google's
ACP documentation reserves Claude/GPT-OSS for named IDE clients. Model IDs come
from `agy` at runtime (`agy-agent/<model-id>`, e.g. `agy-agent/gemini-3-pro`);
thought-level variants: `low|medium|high|xhigh`. Replaced
`opencode-gemini-auth` (2026-12-20): Google deprecated the consumer-account
OAuth flow that plugin relied on (June 2026), and Gemini Enterprise accounts
authenticate through `agy` (Google Cloud SSO or ADC) instead.

- **It changes nothing on current OpenCode.** `opencode.browser` is on by
  default (measured `active` on v2.4.2 with an empty `plugins` array). The
  entry records the intent and keeps the browser on if a later release makes
  it opt-in. `tests/test_browser_plugin_pin.bats` guards it.
- **It does not give terminal sessions a browser.** OpenCode lists the
  `browser.*` tools for an agent only while an OpenCode desktop app
  holds the session's pane (upstream PR
  [anomalyco/opencode#65969](https://github.com/anomalyco/opencode/pull/65969),
  in v2.4.2). The desktop browser itself needs the desktop app 2.4.0 or later.
- **Browser calls do not prompt.** The desktop browser keeps your sign-ins in
  one persistent profile, and browser operations issue no per-operation
  permission prompts, so every agent in a desktop-held session can drive it.
- **To turn it off**, add `"-opencode.browser"` to `plugins` (measured on
  v2.4.2: the plugin leaves the list; a project `opencode.json` wins over the
  global file), or deny the `browser` permission action, the documented second
  switch. Either removes the browser tools.
- **Reach.** The entry reaches fresh setups and re-deploys that accept the
  config overwrite. A kept config is never written to, and loses nothing: the
  built-in is on by default.

Not set: `experimental.browser_stream_tunnel` is in the published config
schema but absent from the v2.4.2 binary.

### Gemini Enterprise prerequisite

- **Enable MCP servers (org-wide):** Google Cloud console > Gemini Enterprise >
  Settings > AI developer tools > Security > **MCP servers: Enabled** (labelled
  Preview; requires `roles/discoveryengine.agentspaceAdmin`). When disabled
  (the default), `agy` silently ignores every session MCP server without error,
  and OpenCode tools (`bash`, `read`, `edit`, `subagent`, etc.) are missing from
  `agy-agent`.
- **Leave "Allowed server configuration" empty:** `agy-agent` names its
  per-session stdio bridge `oc_<hash>`, so an ID-based allowlist cannot match
  it.
- **Policy vs. permission split:** console **Terminal auto-execution** and
  **Outside-of-file-access** settings govern `agy`'s built-in tools only.
  `agy-agent` tools run as OpenCode tools, so OpenCode permissions control
  prompts.
- **Ubuntu 23.10+ AppArmor:** `kernel.apparmor_restrict_unprivileged_userns=1`
  makes `agy`'s terminal sandbox unavailable, so "Proceed in sandbox" will not
  work.
- **Binary env var:** `agy-agent` reads `AGY_PATH` (default
  `~/.local/bin/agy`; on Windows `%LOCALAPPDATA%\agy\bin\agy.exe`).
  `OPENCODE_AGY_PATH` belongs to `@anthonyhaussman/opencode-agy-auth` and is
  ignored.
- **Windows:** `deploy/setup.cmd` and `deploy/setup.ps1` forward to
  `setup.sh`, so the same agy step runs there. Under Git-Bash it installs agy
  with Google's `install.ps1` and probes the `agy.exe` above; under WSL it
  installs the Linux build inside WSL, which only a WSL-side OpenCode can use.
  The MCP self-test needs Python 3.8+ (`python`, `python3` or `py -3`) and is
  skipped with a note when none is found.
- **Weekly quota multiplier:** "Limit any single-user's quota" in Gemini
  Enterprise > Usage & spend controls per-user weekly quota (`1×` can be
  exhausted in a day of agent use).

## Plugin notes

### `opencode-location-keepalive-v2.ts`

Keeps actively-running sessions from being evicted by OpenCode v2's 60-minute
location TTL (`location-activity.ts:25,62-71` at v2.0.18): the sweeper
interrupts every running session in a location with no *durable* session event
for 60 min — and streaming deltas / `session.tool.progress` are ephemeral, so
a healthy agent in a long silent tool or generation looks idle. Every
interval, each probe-confirmed busy session is PATCHed with its own unchanged
title (`ctx.session.update`), publishing a durable `session.renamed` that
resets the TTL. Idle sessions are never touched — idle locations still evict.

| Env var | Default | Meaning |
|---------|---------|---------|
| `OPENCODE_LOCATION_KEEPALIVE_ENABLED` | `true` | Master switch (`0/false/no/off` disables) |
| `OPENCODE_LOCATION_KEEPALIVE_INTERVAL_MS` | `1800000` (30 min) | Touch interval; clamped to the default at ≥90% of the 60-min TTL |
| `OPENCODE_LOCATION_KEEPALIVE_DEBUG` | `false` | Debug logging via `ctx.client.app.log` |

**Coordination constraint:** keep `OPENCODE_AUTO_CONTINUE_STALL_MS`
(default 15 min) strictly below the keepalive interval (default 30 min) —
otherwise the auto-continue busy-stall watchdog could be fed by keepalive
touches and never fire for true silent hangs.

MIT attributions for vendored code: see [ATTRIBUTION.md](ATTRIBUTION.md).

## laya-guard (#671)

`opencode-laya-guard.ts` + the `laya-guard/` subdirectory travel together through
`deploy_plugins()`'s directory copy. The plugin file stays zero-dependency
(house rule above); ONNX inference runs in a Node >= 24 sidecar that
`setup.sh` provisions into `~/.cache/laya-guard` — the ~1.7 GB model pre-pull
is opt-in (interactive prompt at deploy time, or `LAYA_GUARD_WARM=1`). Ships in shadow mode (log-only).
What it decides: shell commands are model-scored in the background, and file edits never reach the
model (edits to agent-instruction and CI surfaces ask by path rule). Config:
first-wins `laya-guard.config.json` (project root → project `.opencode/` →
the shipped copy in this directory). `laya-guard/summary.mjs` turns the log
into a one-screen report. See `laya-guard/README.md`.

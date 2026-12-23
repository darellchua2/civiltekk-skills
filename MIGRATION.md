# Migration Guide: v1.x → v2.0 (Model Resolution System)

v2.0 is a **major breaking change**. Agent models are no longer hardcoded per
agent file — they are resolved at deploy time from a tier registry, so you can
switch providers (Z.AI / Anthropic / OpenAI / OpenRouter / local llama.cpp / vLLM)
without editing every agent file. This guide covers what changed, the automatic
migration, and how to revert.

---

## TL;DR

- Re-run `./deploy/setup.sh` (or `setup.ps1`). Existing installs are detected
  and migrated automatically — your customizations are preserved.
- To switch provider: `./deploy/setup.sh --provider anthropic` (interactive:
  `./deploy/setup.sh` and answer the provider prompt).
- To re-resolve models only: `./deploy/setup.sh --models-only`.
- **Behavior change (#815): deploys install skills and subagents only on request** —
  a default, `--quick` or `--skills-only` run deploys the config and plugins
  only; add `--all` to keep installing the full catalog. Existing installs
  keep updating on re-runs (never restoring deleted items). Details and the
  shipped commands that need an entry installed first:
  [Deploys install skills and subagents only on request](#deploys-install-skills-and-subagents-only-on-request-815--breaking).
- **Behavior change (#333): deploys now default to the `lean` skill profile** —
  at v2.0.0 the primary session saw 45 primary-visible skills instead of 105
  (~5.4k tokens less startup context at ~90 tokens/description; the current
  profile ships in `deploy/skill-profiles.json`, lean = 68 as of 2026-09-28).
  Opt back in with `--skill-profile full`
  (PowerShell: `-SkillProfile full`). Subagents are unaffected under either
  profile; re-running setup applies the profile to your deployed config.
- **Behavior change (#333): auto-start MCP servers reduced 6 → 2** —
  `codegraph` and `zai-web-reader` stay on; `atlassian` is now
  opt-in (project config or global flip). `zai-vision-mcp-server` and
  `zai-zread` were later **removed entirely** — native-multimodal vision
  agents + `gh`/`webfetch` cover their use cases. The `mermaid` MCP server
  and `zai-web-search-prime` were also removed (diagrams ship as inline
  fenced code blocks rendered client-side; built-in `webfetch` covers
  search-free reading). The 4 `autodesk-*` servers were also removed from
  the base config — the `autodesk` provider pack now carries their full
  definitions (`--enable-pack autodesk`, needs `AUTODESK_API_KEY`).
  Enable per-project by
  adding the FULL `atlassian` server entry (type/command/environment set)
  to `<repo>/opencode.json` with `"disabled": false` — a bare
  `{"disabled":false}` stub is inert (v2 replaces `mcp.servers.<name>`
  atomically; https://opencode.ai/docs/), or
  set `mcp.servers.<key>.disabled: false` in your global config to restore
  the old behavior.

---

## What changed

| | v1.x | v2.0 |
|---|---|---|
| Where the model lives | Hardcoded `model:` in each agent `.md` | Resolved from a tier registry at deploy time |
| Provider | Locked to Z.AI | Provider-agnostic (presets + overrides) |
| Source agent files | Contain concrete model IDs | 100% model/tier-free |
| Customization | Hand-edit each `.md` (lost on redeploy) | `models.json` (tier map) + `agent-overrides.json` (per-agent) |

### New concepts

- **5 tiers**: `reasoning`, `long-context`, `fast`, `docs`, `vision` (plus the
  `primary` slot for the main session). Each agent is categorized
  in `installer/agent-tiers.json`.
- **Resolver** (`installer/resolve-models.mjs`): injects concrete `model:` into the
  *deployed* agent files at deploy time + patches `opencode.json`.
- **Override files** (resolution precedence, highest first):
  1. `<project>/.opencode/agent-overrides.json` (per-agent, project-local)
  2. `~/.config/opencode/agent-overrides.json` (per-agent, global)
  3. `<project>/.opencode/models.json` (tier map, project-local)
  4. `~/.config/opencode/models.json` (tier map, global)
  5. `installer/models.default.json` (Z.AI defaults)

> **Default tier models:** `reasoning` → `zai-coding-plan/glm-5.3`; `vision` →
> `zai-coding-plan/glm-5.3-flash` (native multimodal — `image-analyzer-subagent`,
> `error-resolver-subagent`, `uiux-reviewer-subagent`, `zai-media-subagent` see images directly;
> no vision skill or MCP; #349, #372). The former `zai-vision-analysis-skill` and its free
> direct-API model were removed (GIT-364); text-only sessions use the inline direct-API fallback
> recipe embedded in `image-analyzer-subagent` (the same `glm-5.3-flash` model).
>
> **Migration note (#823):** the repo model list (`installer/provider-models.json`),
> the deploy-time exposed-model guard (`--provider-models`), the
> `modelAvailable` field in `--describe`, and the `--check-catalog` subcommand
> (`-CheckCatalog` on Windows) are removed. Setup no longer validates or limits
> models — OpenCode and the provider decide what is valid — and it no longer
> overwrites the models you set: each slot (top-level `model`,
> `agents.explore.model`, `agents.general.model`) resolves as explicit choice
> (`--provider`/`--mix`, `models.json`, project maps) > the value already in
> your config > the repo default. A mistyped or retired model now fails when
> the agent is first used, not during setup; deploys written by versions that
> still ran the guard need no action.

---

## Automatic migration (on first v2.0 setup)

When you run `./deploy/setup.sh` on an existing v1.x install, the setup script:

1. **Detects** the old install via `~/.config/opencode/.config-version` (absent
   or `< 2.0`) and warns that this is a major upgrade.
2. **Backs up** your existing `~/.config/opencode/agents/` and `config.json` to
   `~/.opencode-backup-<timestamp>/`.
3. **Lifts** any agent whose current model is *not* a recognized Z.AI default
   into `~/.config/opencode/agent-overrides.json` — so your hand-tuned models
   survive as first-class managed overrides (never silently dropped).
4. **Re-resolves** all agents from the tier registry.
5. Writes `.config-version` = `2.0`.

This is **idempotent** — re-running on an already-v2 install is a no-op.

Run it explicitly (migration + resolution only):

```bash
./deploy/setup.sh --migrate        # interactive
./deploy/setup.sh --migrate -y     # non-interactive
```

Preview without changing anything:

```bash
./deploy/setup.sh --migrate --dry-run
```

---

## Choosing a provider

**Interactive** (arrow-key TUI):

```bash
./deploy/setup.sh            # answer "Choose a model provider?" → Y
```

**Non-interactive** (writes `~/.config/opencode/models.json`):

```bash
./deploy/setup.sh --provider anthropic
./deploy/setup.sh --provider openai
./deploy/setup.sh --provider openrouter
./deploy/setup.sh --provider zai          # default
```

Re-resolve after editing override files by hand:

```bash
./deploy/setup.sh --models-only
```

### Pinning a single agent

Edit `~/.config/opencode/agent-overrides.json`:

```json
{
  "code-review-subagent": { "model": "anthropic/claude-opus-4-8" }
}
```

Then `./deploy/setup.sh --models-only`.

### Mixing providers per category

Each of the 6 categories — `primary`, `reasoning`, `long-context`, `fast`, `docs`, `vision` — can
use a **different provider/model**. Pick interactively (recommended):

```bash
./deploy/setup.sh --mix          # per-category editor (base: Z.AI)
# or during interactive setup, choose option 2: "Mix providers per category"
```

This opens a per-category menu where, for each category, you pick any provider's
model (or type a custom `provider/model-id`). Example: keep Z.AI for everything
except `vision`, which you set to OpenAI.

The result is just a mixed `~/.config/opencode/models.json` you can also edit by
hand:

```json
{
  "primary": "zai-coding-plan/glm-5.3",
  "tiers": {
    "reasoning": "zai-coding-plan/glm-5.3",
    "fast": "zai-coding-plan/glm-5.3-flash",
    "docs": "zai-coding-plan/glm-4.7",
    "vision": "openai/gpt-5"
  }
}
```

Then `./deploy/setup.sh --models-only`.

> **Auth requirement:** every provider you reference must be authenticated in
> OpenCode (`opencode auth login`, or entries in `auth.json`). Z.AI is the
> default; using Anthropic/OpenAI/etc. requires authenticating that provider or
> the corresponding agents will fail at runtime (deploy still succeeds — the
> resolver only substitutes model strings; it does not validate reachability).
>
> **`--provider` vs `--mix`:** `--provider <X>` forces a *single* provider across
> all categories and overrides any hand-mixed `models.json`. To use a mixed map,
> resolve **without** `--provider` (mixing is stored in `models.json`).

### GPT-6.2 Astra context window under ChatGPT sign-in (#703)

When you sign in with ChatGPT, OpenCode v2.4.1 caps Astra models at 272,000
input tokens. The cap comes from the OpenCode plugin
`opencode.provider.openai-context-caps`. The cap is a usage choice, and the
model accepts a larger input.

`deploy/opencode.json` sets a limit for one model, `openai/gpt-6.2-astra`, so
Astra keeps its published window. The values are in `providers.openai.models`
in that file. Keep all three keys, `context`, `input`, and `output`. OpenCode
merges a limit key by key, and the plugin writes `input`. An override without
`input` leaves the input cap in place.

- **OpenAI models appear in the picker for everyone.** Naming `openai` under
  `providers` turns the provider on. OpenCode lists its models even when it
  has no OpenAI credentials.
- **Only `gpt-6.2-astra` changes.** Other Astra models keep the cap.
- **Long Astra sessions use more of your ChatGPT plan.** OpenAI charges
  higher rates for requests above 272K input tokens.
- **The test pins the configured values, not the live window.**
  `tests/test_astra_context_override.bats` checks the three values in the
  deployed config. OpenCode v2.4.1 applies a configured limit after the
  plugin. That order comes from the OpenCode source. It was not tested with
  a ChatGPT sign-in.

**Add the override to an existing install.** The override reaches new setups
only. When you re-run `./deploy/setup.sh` on a machine that already has
`~/.config/opencode/opencode.json`, setup asks `Do you want to overwrite it?`.
The default answer is `n`, and `--yes` takes the default. Your current file
then stays as it is. `./deploy/setup.sh --models-only` does not ask. It always
patches your current file and keeps it.

To add the override and replace your file with the shipped config, answer
`y`. Setup backs up your current file first. To keep your file, copy the
`openai` entry from `deploy/opencode.json` into the `providers` object of
`~/.config/opencode/opencode.json`.

**Remove the override.** Delete the `openai` entry under `providers` in
`~/.config/opencode/opencode.json`. If you deploy again and accept the
overwrite, also delete the entry from `deploy/opencode.json`.

### Personal config: small_model + vision fallback (GIT-357)

Two settings are deliberately **not shipped** — add them to
`~/.config/opencode/opencode.json` after deploy if you want them:

**1. `small_model`** — the resolver has no small_model support (local deploys omit
top-level model keys so you pick the primary at runtime). For cheap title/utility
generation on the GLM Coding Plan:

```json
{ "small_model": "zai-coding-plan/glm-5.3-flash" }
```

**2. Vision fallback** — the shipped vision tier is
`zai-coding-plan/glm-5.3-flash` (native models.dev catalog entry with
`attachment: true`; docs-verified multimodal). If the plan endpoint ever rejects
image parts, repoint the vision tier at the **pay-as-you-go** model via
`~/.config/opencode/models.json` instead of editing provider config:

```json
{ "tiers": { "vision": "zai/glm-5.3-flash" } }
```

Then `./deploy/setup.sh --models-only`.

---

## Context pruning (DCP) → v2 checkpoint compaction (#385)

**Verified against opencode.ai v2 docs 2026-09-14.** v1's DCP plugin (dynamic
context pruning) and the `compaction.prune` / `compaction.tail_turns` config
fields are gone in v2 — v1 plugin implementations do not load at all, and both
legacy fields are ignored with a warning. Native checkpoint compaction
replaces them.

| | v1 DCP / `prune` | v2 checkpoint compaction |
|---|---|---|
| When | Every model request, continuously | Episodic — preflight check before each model call, plus one-shot overflow recovery |
| What | Old tool outputs deleted/abbreviated in place | Older context replaced by a structured summary (`## Objective` / `## Next Move`) + newest `keep.tokens` retained; tool outputs in the tail shortened to 2,000 chars, never dropped |
| Visible | Silent mutation | Checkpoint message in the transcript; earlier messages stay stored |
| Info recovery | None — pruned data is gone | Summary carries decisions/state forward; later compactions update it |

The preflight check fires at:

```text
estimated tokens >= min(input limit - buffer, context limit - max(output reserve, buffer))
```

### Why v2 dropped pruning

These reasons are repo analysis of the documented v2 behavior, not quoted
opencode rationale.

1. **Pruning deletes information; summaries relocate it.** A pruned test-run
   output is forgotten — the model re-runs verified work. A checkpoint summary
   says "tests pass after X fix."
2. **Per-request mutation invalidates provider prompt-cache prefixes** every
   turn → full input price repeatedly. Checkpoints change the prefix rarely,
   so cache hits stay high between them. (Cache mechanics are inference from
   provider pricing behavior, not an opencode-docs statement.)
3. **Tool-pair integrity.** Deleting a tool output risks orphaning its
   `tool_call` (an API error on OpenAI/Anthropic). Token-budget retention
   never drops a message — tail content may be capped, never removed.
4. **Composability + auditability.** v2 can delegate to provider-native
   compaction (e.g. OpenAI Responses checkpoints), which a local prune layer
   cannot compose with; checkpoints are visible records, not silent rewrites.

### Native replacement mapping

| DCP-era job | v2 native knob |
|---|---|
| History shrinking | `compaction.auto` (default on) + `keep.tokens` (default 15000) + `buffer` (default 20000) |
| Oversized tool results | 2,000-char cap in the retained tail; globally via `tool_output.max_lines` / `max_bytes` (defaults 2000 / 51200) |
| Fixed overhead — unused tools/skills riding every request | Skill/MCP permission allowlists (the `lean` skill profile already ships this) |
| v1 `experimental.compaction.autocontinue` loop keep-alive | Native: a successful checkpoint rebuilds the same pending model step without spending another agent step |

### Token-reduction levers, ranked

1. **Trim fixed overhead** — every enabled MCP server's tool schemas ride on
   every request; disabling unused servers is the biggest permanent win.
2. **Tune compaction** — lower `keep.tokens` (8-12k) and raise `buffer` (~30k)
   to fire earlier and keep the tail small. Over-tightening costs extra
   summarization calls and re-reads of forgotten files.
3. **DCP-style plugin port** (`session.hook("context")` eliding old tool
   outputs) — **not recommended**: it re-accepts cache invalidation for the
   weakest lever. (The cache claim is inference from provider prompt-caching
   mechanics — cache reads bill at a fraction of input price — not an
   opencode-docs statement.)

Keep `warming` off (the default) — periodic keep-alive requests spend
tokens by design.

### Verify

- `"compaction": { "auto": false }` — the documented kill switch for
  automatic compaction (manual compaction still works).
- Measure before/after any tuning via your provider's usage dashboard
  instead of trusting intuition.

Sources: opencode.ai/v2/docs/compaction, /v2/docs/config,
/v2/docs/build/plugins/migrate-v1, /v2/docs/migrate-v1

---

## Provider Packs (MCP toggle, #268)

v2.0 also adds **provider packs** — toggles that enable groups of opt-in MCP servers (Autodesk, `markitdown`, `next-devtools`) in one shot. The merge runs after model resolution and only sets `mcp.servers.<name>.disabled: false` and appends `permissions`-array allow rules (`{ "action": "<ns>*", "resource": "*", "effect": "allow" }`); it never disables an already-enabled server.

```bash
./deploy/setup.sh --enable-pack autodesk,markitdown
```

No migration impact — packs default to OFF, so existing deploys are unchanged unless the flag is set. See root `README.md` § Provider Packs for the full pack list.

---

## Reverting to v1.x

If you need to stay on v1.x:

1. Restore your backed-up agents + config:
   ```bash
   cp -r ~/.opencode-backup-<timestamp>/agents-backup/* ~/.config/opencode/agents/
   cp ~/.opencode-backup-<timestamp>/config.json ~/.config/opencode/config.json
   ```
2. Check out a pre-v2.0 tag of this repo.

Backups are retained per `--keep-backups` (default 5 most recent).

---

## Troubleshooting

- **`Node.js is required to resolve agent models`** — install Node.js v20+ first;
  the resolver is a Node script.
- **An agent got the wrong model** — check its tier in
  `installer/agent-tiers.json`, then check `~/.config/opencode/models.json` (tier
  map) and `agent-overrides.json` (per-agent pin). Run `--models-only --dry-run`
  to preview the resolution table.
- **My custom model disappeared** — it should have been lifted into
  `agent-overrides.json` during migration. Check there, or restore from backup.

---

See `installer/provider-presets.json`
for the available provider model IDs.

## Frontmatter normalized to opencode v2 (#380)

All source agents now ship **native v2 frontmatter** instead of the legacy v1
spelling:

- `permission:` nested maps (e.g. `bash: deny`, `skill: {<name>: allow}`) →
  `permissions:` rules arrays (`- action: / resource: / effect:`), rule order
  preserved (v2 evaluates the **last matching rule**, identical to the old map
  order). `ask` effects preserved verbatim.
- The `opencode-init` installer no longer adopts a legacy
  `~/.config/opencode/config.json` as `opencode.json` — OpenCode v2 never read
  it; delete any leftover file.

Why: drop the dependence on opencode v2's runtime auto-translation of legacy
keys and unlock clean v2-only validation. If you maintain **your own** v1-era
agent files, opencode v2 still auto-translates their `permission:` maps — but
updating them to `permissions:` arrays is recommended. See the frontmatter
contract in `AGENTS.md`.

After pulling: re-run `./deploy/setup.sh` to redeploy — every agent file
changed (content hashes differ), which is expected and one-time.

---

## Catalog assistants merged into `civiltekk-skills-assistant` (#747)

**Breaking.** `install-assistant-skill` and `opencode-skills-maintainer-skill`
are removed from the catalog. One router skill, `civiltekk-skills-assistant`,
now carries both: the install / enable / update / remove routes for MCP
servers and catalog entries, plus author, audit, generalize and a new
retire / rename route.

Installed users switch through the installer — never by hand:

```bash
npx github:darellchua2/civiltekk-opencode-claude-skills remove install-assistant-skill
npx github:darellchua2/civiltekk-opencode-claude-skills remove opencode-skills-maintainer-skill
npx github:darellchua2/civiltekk-opencode-claude-skills add civiltekk-skills-assistant --dry-run   # then again without --dry-run
```

`remove` works from the install manifest at any time. `add` needs a source
that already lists the new name: the first release that carries #747, or
`--ref dev` for the unreleased tree. Once that release is out,
`npx github:darellchua2/civiltekk-opencode-claude-skills prune --dry-run`
reports the same two names as registry-removed, and `prune` removes them. A
full `./deploy/setup.sh` re-deploy picks the change up without these steps.

References in your own `AGENTS.md`, command templates or agent allowlists
that name either old skill must point at `civiltekk-skills-assistant`.

---

## `continuous-learning-skill` replaced by `civiltekk-memory-skill`; LEARNINGS capture ends (#748)

**Breaking.** `continuous-learning-skill` is removed. `civiltekk-memory-skill`
replaces it: a lesson from a non-trivial fix goes to a gate skill,
`docs/runbooks.md` or `docs/decisions.md` (dated, newest first,
`Superseded-by:` on replacement), or nowhere. No new `LEARNINGS/` files.

Installed users switch through the installer:

```bash
npx github:darellchua2/civiltekk-opencode-claude-skills remove continuous-learning-skill
npx github:darellchua2/civiltekk-opencode-claude-skills add civiltekk-memory-skill --dry-run   # then again without --dry-run
```

Same timing as above: `remove` works from the install manifest at any time;
`add` needs the release that carries #748, or `--ref dev`.

**The end of LEARNINGS capture.**

- Reviewers return `Capture candidates:` instead of `LEARNINGS candidates:`;
  the orchestrating session applies them through `civiltekk-memory-skill`.
  A pipeline that parses the old block must be updated with it.
- Stop writing `LEARNINGS/` entries and per-entry `.gitignore` negations. To
  retire an existing directory, run the skill's retire route
  (`references/retire-learnings.md`): triage by git creation date, then delete
  the directory, the ignore lines and the auto-inject config.
- The learnings auto-inject plugin still ships, deprecated, for repos that
  still run `LEARNINGS/`; switch it off once the directory is retired
  (`LEARNINGS_AUTOINJECT_DEFAULT=off`, or `/learnings-off` per session).
- Redeploy (`./deploy/setup.sh`) to pick up the new user-level `AGENTS.md`
  memory pointer.

---

## `learnings-autoinject` defaults to off; `setup.sh` stops provisioning `LEARNINGS` (#751)

**Behavior change.** Two leftovers of the retired `LEARNINGS` workflow close:

- `deploy/setup.sh` no longer has a learnings step. No deploy (full, quick or
  `--skills-only`) creates `~/.config/opencode/learnings/` or its `_index.md`
  template any more.
- The `learnings-autoinject` plugin still ships, deprecated, but now defaults
  to **off**. A fresh install injects no `LEARNINGS` manifest.

**Affected:** only repos that still keep a `LEARNINGS/` directory and relied
on the manifest reaching the system prompt. Everyone else sees no change.

To keep auto-inject for such a repo, enable it explicitly:

- per environment: `LEARNINGS_AUTOINJECT_DEFAULT=on` in the environment OpenCode
  starts from (the plugin reads it once, when it loads), or
- per session: `/learnings-on` (`/learnings-off` turns it back off,
  `/learnings-refresh` rebuilds the manifest).

A user-level `~/.config/opencode/learnings/` directory created by an earlier
deploy is left in place; `setup.sh` no longer creates or manages it. Retire it
with the retire route of `civiltekk-memory-skill`, or delete it by hand.

---

## Shipped user-level `AGENTS.md` slimmed to one-line rules (#814)

**Behavior change.** `deploy/.AGENTS.md` — the file that deploys to
`~/.config/opencode/AGENTS.md` and loads into every session — is now a single
heading plus eight one-line working rules. The detail that used to live there
(reply format, commit granularity, memory capture, skill installation routing,
subagent question protocol) stays in the skills that own it
(`civiltekk-git-commits-skill`, `civiltekk-memory-skill`,
`civiltekk-skills-assistant`, …); repo-specific conventions remain in the
repo-root `AGENTS.md`.

**Affected:** if you added rules of your own to your installed
`~/.config/opencode/AGENTS.md`, they are safe: setup keeps everything outside
the civiltekk markers (see the #794 entry below) and moves your text after
the shipped section on the one-time migration.

---

## Installed `AGENTS.md` gains a user-owned local section (#794)

**Behavior change.** `deploy/setup.sh` no longer overwrites the whole installed
`~/.config/opencode/AGENTS.md`. The shipped rules now live between
`<!-- civiltekk:begin -->` and `<!-- civiltekk:end -->` markers; everything
outside the markers is yours, and every deploy leaves it byte-identical. The
stale check compares only the shipped section, so a file whose markers hold
the current rules is reported "already up to date" even with local text
around them.

On the first run against an older, unmarked file, setup offers a one-time
migration (prompt, default yes; the old file is backed up first): sections
whose heading matches a previously shipped one are replaced, and everything
else — text above the first heading, code-fenced content, files with no
trailing newline — is kept verbatim after the end marker. Files with lone,
duplicated or reversed markers are left untouched with a warning and the
deploy continues. Without node on the machine, setup falls back to a plain
copy on a fresh install and never overwrites an existing file.

## Deploys install skills and subagents only on request (#815) — BREAKING

**What changed.** `deploy/setup.sh` runs no longer install the skill and
subagent catalog. A default, `--quick` or `--skills-only` deploy writes the
config (`opencode.json`, `AGENTS.md`) and plugins — plugins still install by
default, so secret masking stays on — and nothing else. `--all` keeps the old
behavior (full catalog); `--select` picks items; `npx … add <name>` installs
one. The menu gained add-on 8 and the wizard a "Skills and subagents" step
(none · choose items · full catalog); `setup.ps1` forwards `-All`.

**To keep the old behavior, add `--all`:**

```bash
./deploy/setup.sh --quick --yes --all     # or --skills-only --all, or bare --all --yes
```

**Existing installs keep updating.** A re-run without `--all` refreshes what
you already have: the installer's `update --prune` pass re-copies entries
whose source changed and prunes entries removed from this repo's registry. It
never restores items deleted outside the installer — those are reported as
`missing`; clear the stale records with `./deploy/setup.sh --uninstall
missing`, or reinstall with `--all` / `--select`. Uninstalled items (#816)
stay uninstalled across re-runs.

**Commands configured but not usable on a bare install.** The deployed
config ships these commands; each needs its catalog entry installed first
(`--all` covers all of them, or `npx github:darellchua2/civiltekk-opencode-claude-skills add <entry>`):

| Command | Needs installed |
|---|---|
| `/run-plan` | `plan-execution-skill` (+ `verification-loop-skill`; the inline worker family is pulled in via `requiresSkills`) |
| `/create-ticket` | `ticketing-skill` |
| `/review-arch` | `architecture-review-subagent` (its `reviewer-baseline-skill` requirement is pulled in automatically) |
| `/review-inline` | `architecture-review-skill` (+ `reviewer-baseline-skill`) |
| `/worktree-pipeline-preview` | `worktree-pipeline-skill` |

---

## The opencode setup and migration skills retired (#822) — BREAKING

**What's gone.** `opencode-repo-setup-skill`, `opencode-v2-migration-skill`
and its `opencode-v2-migration-subagent` are removed from the catalog.
OpenCode v2 ships a built-in `opencode` skill that reads the current official
docs, so our two catalog copies only duplicated it and could go stale:

| Removed | Use instead |
|---|---|
| `opencode-repo-setup-skill` (guided per-repo MCP opt-in, AGENTS.md rule blocks, model pins) | the built-in `opencode` skill for config questions; per-project MCP enable = write the FULL server entry into the project `opencode.json` (a bare `{"disabled":false}` stub is inert) or the `mcp` route of `civiltekk-skills-assistant` |
| `opencode-v2-migration-skill` + `opencode-v2-migration-subagent` | the built-in `opencode` skill, then the official Migrate from V1 guide: https://opencode.ai/docs/migrate-v1/ |

The built-in `opencode` skill ships with OpenCode itself; on other harnesses,
work from the docs at https://opencode.ai/docs/.

**Remove an installed copy** — `--uninstall` prints the per-item plan first
and backs the files up (rollback via `--rollback <timestamp>`); `--dry-run`
previews only:

```bash
./deploy/setup.sh --dry-run --uninstall opencode-repo-setup-skill,opencode-v2-migration-skill,opencode-v2-migration-subagent   # preview
./deploy/setup.sh --uninstall opencode-repo-setup-skill,opencode-v2-migration-skill,opencode-v2-migration-subagent             # remove
```

or through the installer at any time:
`npx github:darellchua2/civiltekk-opencode-claude-skills remove <name>`.
There is nothing to `add` — the replacement ships with OpenCode itself.

**A setup re-run converges automatically.** An install whose manifest still
lists these names re-runs without error: the refresh pass first snapshots
your installed skills and agents to the run's backup (`content-backup/`),
then prunes the three registry-removed entries — files and manifest rows —
and prints them (`registry-removed (present locally): …`, `pruned: …`);
nothing is removed silently. Your deployed `opencode.json` keeps the two
stale allow rules until the next accepted config overwrite (or a fresh
copy); they are inert — each names a skill that is no longer installed.

## `linting-subagent` replaced by the worker + `linting-workflow-skill` (#832) — BREAKING

**What's gone.** `linting-subagent` is removed from the catalog. It repeated
rules that `linting-workflow-skill` and `language-linting-skill` already
carry; in live runs the worker loaded with the workflow skill gave the same
lint results, and the rules now live in one place. The rules that existed
only in the agent file moved into `linting-workflow-skill`: Java and C#
detection, several languages in one repo, no global tool installs, no
auto-fix over uncommitted changes without approval, and the report format.
The skill now also commits only when asked.

| Removed | Use instead |
|---|---|
| `linting-subagent` | `civiltekk-worker-subagent` told to load `linting-workflow-skill` (install both — the worker pulls no skills); inline sessions: `linting-inline-skill`, or the project's own lint command |

**Install the replacement** (one `add` takes both names; dry-run first, then again without `--dry-run`):

```bash
npx github:darellchua2/civiltekk-opencode-claude-skills add civiltekk-worker-subagent linting-workflow-skill --dry-run
```

The worker installs no skills by itself (it allows every skill by wildcard),
so the skill must ride the same request — or be added separately.

**Example request:** "Spawn `civiltekk-worker-subagent` with
`linting-workflow-skill`: lint the changed files, auto-fix what is safe, and
report remaining issues by severity." The delegation must name the skill —
the worker loads only what it is told, and reports the failure instead of
improvising if the skill isn't installed.

**Remove an installed copy** — `--uninstall` prints the per-item plan first
and backs the files up (`--dry-run` previews only):

```bash
./deploy/setup.sh --dry-run --uninstall linting-subagent   # preview
./deploy/setup.sh --uninstall linting-subagent             # remove
```

or through the installer at any time:
`npx github:darellchua2/civiltekk-opencode-claude-skills remove linting-subagent`.
A setup re-run converges the same way as #822: the refresh pass snapshots,
then prunes the registry-removed entry and prints it.

`plan-execution-skill` `--gate` and `opencode-tooling-subagent` no longer
name the agent — lint work routes to the worker plus the skill, with the
inline fallback above on harnesses without subagents.

#!/usr/bin/env bats

# Tests for installer/init.mjs (opencode-init) — the project-scoped selective installer.
# Covers the flag path (primary contract); the interactive TUI is not tested here
# (needs a real TTY). See PLANS/PLAN-GIT-286 Phase 5.4.

REPO="$(cd "$(dirname "$BATS_TEST_FILENAME")/.." && pwd)"
INIT="node ${REPO}/installer/init.mjs"
REG="${REPO}/installer/registry.json"
OC="${REPO}/deploy/opencode.json"

# JSON helper: extract a value/length via python3 (already a setup.sh dependency).
jq_len() { python3 -c "import sys,json; print(len(json.load(sys.stdin)))"; }
jq_get() { python3 -c "import sys,json; d=json.load(sys.stdin); print($1)"; }

# #800 shared-repo fixture: a root opencode.json the repo owns (deny-all +
# two allows, as a real repo config carries) and a foreign skill dir outside
# the installer's selection and its previous manifest.
write_shared_fixture() {
  cat > "$TMP_PROJ/opencode.json" <<'EOC'
{
  "permissions": [
    { "action": "skill", "resource": "*", "effect": "deny" },
    { "action": "skill", "resource": "x-folding", "effect": "allow" },
    { "action": "subagent", "resource": "code-review-subagent", "effect": "allow" }
  ]
}
EOC
  mkdir -p "$TMP_PROJ/.agents/skills/x-folding"
  printf -- '---\nname: x-folding\ndescription: skill owned by the repo, not the installer\n---\n\n# x-folding\n' > "$TMP_PROJ/.agents/skills/x-folding/SKILL.md"
}

# #800 last-match-wins evaluator (OpenCode v2 convention): walk the rule lists
# in load order — root config first, then the generated .opencode config —
# matching with fnmatch; LAST match wins, default allow. Subagent rules are
# read from agents.build.permissions, every other action from `permissions`.
eval_permission() { # <root_cfg> <oc_cfg> <action> <resource> -> allow|deny|ask
  EVAL_ROOT_CFG="$1" EVAL_OC_CFG="$2" EVAL_ACTION="$3" EVAL_RESOURCE="$4" python3 - <<'PYEOF'
import json, fnmatch, os
root = json.load(open(os.environ["EVAL_ROOT_CFG"]))
try:
    oc = json.load(open(os.environ["EVAL_OC_CFG"]))
except FileNotFoundError:
    oc = {}
action, resource = os.environ["EVAL_ACTION"], os.environ["EVAL_RESOURCE"]
if action == "subagent":
    lists = [
        ((root.get("agents") or {}).get("build") or {}).get("permissions") or [],
        ((oc.get("agents") or {}).get("build") or {}).get("permissions") or [],
    ]
else:
    lists = [root.get("permissions") or [], oc.get("permissions") or []]
verdict = "allow"
for rules in lists:
    for r in rules:
        if r.get("action") == action and fnmatch.fnmatch(resource, r.get("resource", "*")):
            verdict = r.get("effect", "allow")
print(verdict)
PYEOF
}

setup() {
  export TMP_PROJ="$(mktemp -d)"
  git -C "$TMP_PROJ" init -q
}
teardown() { rm -rf "$TMP_PROJ"; }

@test "registry.json exists with correct agent/skill counts" {
  [ -f "$REG" ]
  agents=$(jq_get "len(d['agents'])" < "$REG")
  skills=$(jq_get "len(d['skills'])" < "$REG")
  echo "agents=$agents skills=$skills" >&3
  # Count-agnostic: registry must match disk. BT-157. Enumeration is -maxdepth 1
  # to match build-registry.mjs (non-recursive): agents/overlays/*.md are body
  # fragments, not agents (#576 step 3.2 — semantics-preserving alignment).
  disk_agents=$(find "${REPO}/agents" -maxdepth 1 -name '*.md' 2>/dev/null | wc -l | tr -d ' ')
  disk_skills=$(find "${REPO}/skills" -name 'SKILL.md' 2>/dev/null | wc -l | tr -d ' ')
  [ "$agents" = "$disk_agents" ]
  [ "$skills" = "$disk_skills" ]
}

@test "--list agents is valid JSON matching registry count" {
  count=$($INIT --list agents 2>/dev/null | jq_len)
  [ "$count" = "$(jq_get "len(d['agents'])" < "$REG")" ]
}

@test "--list agents --category review filters to reviewers" {
  count=$($INIT --list agents --category review 2>/dev/null | jq_len)
  [ "$count" = "3" ]
}

@test "--list skills is valid JSON matching registry count" {
  count=$($INIT --list skills 2>/dev/null | jq_len)
  [ "$count" = "$(jq_get "len(d['skills'])" < "$REG")" ]
}

@test "--list categories is valid non-empty JSON" {
  count=$($INIT --list categories 2>/dev/null | jq_len)
  [ "$count" -gt 10 ]
}

@test "--list presets shows all 10 presets" {
  count=$($INIT --list presets 2>/dev/null | jq_len)
  [ "$count" = "10" ]
}

@test "--describe code-review-subagent returns skills+delegates+model" {
  out=$($INIT --describe code-review-subagent 2>/dev/null)
  skills=$(echo "$out" | jq_get "len(d['requiresSkills'])")
  delegates=$(echo "$out" | jq_get "len(d['delegatesTo'])")
  model=$(echo "$out" | jq_get "d['resolvedModel']")
  echo "skills=$skills delegates=$delegates model=$model" >&3
  [ "$skills" = "11" ]
  [ "$delegates" -ge 4 ]
  # #823 removed the availability field (it came from the deleted repo model
  # list); the resolved model itself stays.
  [ -n "$model" ]
  ! echo "$out" | grep -q "Availab"
}

@test "--expand review resolves transitive closure (4 agents incl. image-analyzer)" {
  agents=$($INIT --expand review 2>/dev/null | jq_get "len(d['agents'])")
  has_img=$($INIT --expand review 2>/dev/null | jq_get "'image-analyzer-subagent' in d['agents']")
  echo "agents=$agents has_image-analyzer=$has_img" >&3
  [ "$agents" = "4" ]
  [ "$has_img" = "True" ]
}

@test "install review --yes lands exactly 4 agents + 21 skills + codegraph (resolver deps)" {
  run $INIT --project "$TMP_PROJ" --preset review --yes
  [ "$status" -eq 0 ]
  agent_files=$(ls "$TMP_PROJ/.opencode/agents/" | wc -l)
  skill_dirs=$(ls "$TMP_PROJ/.agents/skills/" | wc -l)
  [ "$agent_files" -eq 4 ]
  [ "$skill_dirs" -eq 21 ]
}

@test "each installed agent has a model: frontmatter line" {
  $INIT --project "$TMP_PROJ" --preset review --yes >/dev/null 2>&1
  grep -q "^model:" "$TMP_PROJ/.opencode/agents/code-review-subagent.md"
}

@test "generated opencode.json is v2-shaped: skill deny-all first + scoped subagent permissions + builtins" {
  $INIT --project "$TMP_PROJ" --preset review --yes >/dev/null 2>&1
  python3 -c "
import json
d=json.load(open('$TMP_PROJ/.opencode/opencode.json'))
# top-level permissions: skill deny-all must be the FIRST rule (v2 last-match-wins)
p=d['permissions']
assert p[0]=={'action':'skill','resource':'*','effect':'deny'}, 'skill *:deny must be first, got '+json.dumps(p[0])
assert any(r.get('resource')=='reviewer-baseline-skill' and r.get('effect')=='allow' for r in p), 'review preset must allow reviewer-baseline-skill'
# scoped subagent permissions: deny-all FIRST, then per-agent allows
sub=[r for r in d['agents']['build']['permissions'] if r['action']=='subagent']
assert sub[0]=={'action':'subagent','resource':'*','effect':'deny'}, 'subagent *:deny must be first'
assert any(r['resource']=='code-review-subagent' and r['effect']=='allow' for r in sub), 'missing code-review-subagent subagent allow'
assert set(['build','plan','explore','general']).issubset(d['agents']), 'missing builtin agent blocks'
print('ok')"
}

# ---- #800: a shared repo (its own opencode.json/skills) keeps its own allows ----

@test "shared repo: root opencode.json allows survive a project add (#800)" {
  write_shared_fixture
  run bash -c "$INIT --project '$TMP_PROJ' --preset review --yes 2>&1 >/dev/null"
  [ "$status" -eq 0 ]
  echo "$output" | grep -F "note: existing project config/skills detected — generated rules are allow-only, no deny-all (#800)"
  [ -f "$TMP_PROJ/.opencode/opencode.json" ]
  # last-match-wins across root + .opencode: the repo's own allow must survive
  [ "$(eval_permission "$TMP_PROJ/opencode.json" "$TMP_PROJ/.opencode/opencode.json" skill x-folding)" = "allow" ]
  [ "$(eval_permission "$TMP_PROJ/opencode.json" "$TMP_PROJ/.opencode/opencode.json" subagent code-review-subagent)" = "allow" ]
}

@test "shared repo: generated config carries no deny-all (#800)" {
  write_shared_fixture
  $INIT --project "$TMP_PROJ" --preset review --yes >/dev/null 2>&1
  python3 -c "
import json
d=json.load(open('$TMP_PROJ/.opencode/opencode.json'))
p=d['permissions']
assert not any(r.get('action')=='skill' and r.get('resource')=='*' and r.get('effect')=='deny' for r in p), 'skill deny-all leaked: '+json.dumps(p)
sub=d['agents']['build']['permissions']
assert not any(r.get('action')=='subagent' and r.get('resource')=='*' and r.get('effect')=='deny' for r in sub), 'subagent deny-all leaked: '+json.dumps(sub)
print('ok')"
}

@test "generated config carries no instructions key (#800)" {
  run bash -c "$INIT --project '$TMP_PROJ' --preset review --yes 2>&1 >/dev/null"
  [ "$status" -eq 0 ]
  # clean slate: the shared-repo note must NOT fire
  [[ "$output" != *"note: existing project config/skills detected"* ]]
  python3 -c "
import json
d=json.load(open('$TMP_PROJ/.opencode/opencode.json'))
assert 'instructions' not in d, 'instructions key must be absent, got '+json.dumps(d.get('instructions'))
print('ok')"
}

@test "shared repo: re-run heals an earlier deny-all (#800)" {
  # run 1 on a clean slate: the installer writes today's deny-all-first shape
  $INIT --project "$TMP_PROJ" --preset review --yes >/dev/null 2>&1
  grep -q '"effect": "deny"' "$TMP_PROJ/.opencode/opencode.json"  # precondition: the deny-all is really there
  # the repo grows its own root config + a foreign skill, then a re-run
  write_shared_fixture
  run bash -c "$INIT --project '$TMP_PROJ' --preset review --yes 2>&1 >/dev/null"
  [ "$status" -eq 0 ]
  echo "$output" | grep -F "note: existing project config/skills detected — generated rules are allow-only, no deny-all (#800)"
  # regeneration must strip what the installer wrote earlier (last-match-wins)
  [ "$(eval_permission "$TMP_PROJ/opencode.json" "$TMP_PROJ/.opencode/opencode.json" skill x-folding)" = "allow" ]
  [ "$(eval_permission "$TMP_PROJ/opencode.json" "$TMP_PROJ/.opencode/opencode.json" subagent code-review-subagent)" = "allow" ]
  python3 -c "
import json
d=json.load(open('$TMP_PROJ/.opencode/opencode.json'))
assert 'instructions' not in d, 'instructions must heal away, got '+json.dumps(d.get('instructions'))
print('ok')"
}

@test "--dry-run writes nothing into the project" {
  $INIT --project "$TMP_PROJ" --preset core --yes --dry-run >/dev/null 2>&1
  [ ! -d "$TMP_PROJ/.opencode" ]
}

@test "non-TTY without --yes exits non-zero" {
  run $INIT --project "$TMP_PROJ" --preset core
  [ "$status" -ne 0 ]
}

@test "re-run install is idempotent (no error, same counts)" {
  $INIT --project "$TMP_PROJ" --preset review --yes >/dev/null 2>&1
  run $INIT --project "$TMP_PROJ" --preset review --yes
  [ "$status" -eq 0 ]
  agent_files=$(ls "$TMP_PROJ/.opencode/agents/" | wc -l)
  [ "$agent_files" -eq 4 ]
}

@test "--prune removes previously-installed entries absent from the new set" {
  $INIT --project "$TMP_PROJ" --preset review --yes >/dev/null 2>&1
  before=$(ls "$TMP_PROJ/.opencode/agents/" | wc -l)
  [ "$before" -eq 4 ]
  # switch to docs (disjoint agents) with --prune
  $INIT --project "$TMP_PROJ" --preset docs --yes --prune >/dev/null 2>&1
  # code-review-subagent should be gone (not in docs closure)
  [ ! -f "$TMP_PROJ/.opencode/agents/code-review-subagent.md" ]
}

@test "manifest is written and lists installed agents/skills" {
  $INIT --project "$TMP_PROJ" --preset core --yes >/dev/null 2>&1
  [ -f "$TMP_PROJ/.opencode/.opencode-init.manifest.json" ]
  m_agents=$(jq_get "len(d['agents'])" < "$TMP_PROJ/.opencode/.opencode-init.manifest.json")
  [ "$m_agents" -ge 1 ]
}

@test "clean-slate warning fires when ~/.config/opencode/agents is non-empty" {
  # This machine has a global deploy (51 agents). The summary (stderr) must mention it.
  run bash -c "$INIT --project '$TMP_PROJ' --preset core --dry-run 2>&1 >/dev/null"
  echo "$output" | grep -qi "GLOBAL DEPLOY DETECTED"
}

@test "--permit seeds deny-all-first build subagent rules incl. explore/general (v2)" {
  export HOME="$TMP_PROJ/home"
  mkdir -p "$HOME"
  $INIT add code-review-subagent --permit --yes >/dev/null 2>&1
  local cfg="$HOME/.config/opencode/opencode.json"
  [ -f "$cfg" ]
  jq_get "json.dumps(d['agents']['build']['permissions'][0])" < "$cfg" > "$TMP_PROJ/first.json"
  grep -q '"action": "subagent"' "$TMP_PROJ/first.json"
  grep -q '"resource": "\*"' "$TMP_PROJ/first.json"
  grep -q '"effect": "deny"' "$TMP_PROJ/first.json"
  jq_get "any(r['resource'] == 'explore' and r['effect'] == 'allow' for r in d['agents']['build']['permissions'])" < "$cfg" | grep -q True
  jq_get "any(r['resource'] == 'general' and r['effect'] == 'allow' for r in d['agents']['build']['permissions'])" < "$cfg" | grep -q True
  jq_get "any(r['resource'] == 'code-review-subagent' and r['effect'] == 'allow' for r in d['agents']['build']['permissions'])" < "$cfg" | grep -q True
}

@test "--permit does not inject explore/general into existing v2 permissions arrays" {
  export HOME="$TMP_PROJ/home"
  mkdir -p "$HOME/.config/opencode"
  cat > "$HOME/.config/opencode/opencode.json" <<'EOC'
{
  "permissions": [],
  "agents": {
    "build": {
      "permissions": [
        { "action": "subagent", "resource": "*", "effect": "allow" }
      ]
    }
  }
}
EOC
  $INIT add code-review-subagent --permit --yes >/dev/null 2>&1
  local cfg="$HOME/.config/opencode/opencode.json"
  jq_get "len([r for r in d['agents']['build']['permissions'] if r['resource'] == 'explore'])" < "$cfg" | grep -q '^0$'
  jq_get "len([r for r in d['agents']['build']['permissions'] if r['resource'] == 'code-review-subagent'])" < "$cfg" | grep -q '^1$'
}

@test "--target claude writes only ~/.claude/skills/<skill> (#377)" {
  export HOME="$TMP_PROJ/home"
  mkdir -p "$HOME"
  $INIT add tdd-workflow-skill --target claude --yes >/dev/null 2>&1
  [ -f "$HOME/.claude/skills/tdd-workflow-skill/SKILL.md" ]
  [ ! -d "$HOME/.config/opencode/skills/tdd-workflow-skill" ]
}

@test "--target claude with an agent: installs translated agent to ~/.claude/agents (#457 flips #377)" {
  export HOME="$TMP_PROJ/home"
  mkdir -p "$HOME"
  run bash -c "$INIT add tdd-subagent --target claude --yes 2>&1 >/dev/null"
  [ "$status" -eq 0 ]
  local F="$HOME/.claude/agents/tdd-subagent.md"
  [ -f "$F" ]
  grep -q '^name: tdd-subagent' "$F"
  ! grep -q "agent(s) skipped" <<< "$output"
}

@test "--format claude alias still works with deprecation warning (#377)" {
  export HOME="$TMP_PROJ/home"
  mkdir -p "$HOME"
  run bash -c "$INIT add tdd-workflow-skill --format claude --yes 2>&1 >/dev/null"
  [ "$status" -eq 0 ]
  echo "$output" | grep -q "deprecated"
  [ -f "$HOME/.claude/skills/tdd-workflow-skill/SKILL.md" ]
}

# ---- #401: project-scope installs honor agent-overrides.json (project > global > tier) ----

@test "project install honors a global agent-overrides.json pin (#401a)" {
  export HOME="$TMP_PROJ/home"
  mkdir -p "$HOME/.config/opencode"
  echo '{"explorer-subagent": {"model": "test/global-pin"}}' > "$HOME/.config/opencode/agent-overrides.json"
  $INIT add explorer-subagent --project "$TMP_PROJ" --yes >/dev/null 2>&1
  grep -q "^model: test/global-pin$" "$TMP_PROJ/.opencode/agents/explorer-subagent.md"
}

@test "project-level pin outranks the global pin (#401b)" {
  export HOME="$TMP_PROJ/home"
  mkdir -p "$HOME/.config/opencode"
  echo '{"explorer-subagent": {"model": "test/global-pin"}}' > "$HOME/.config/opencode/agent-overrides.json"
  mkdir -p "$TMP_PROJ/.opencode"
  echo '{"explorer-subagent": {"model": "test/project-pin"}, "code-review-subagent": {"model": "test/other-pin"}}' > "$TMP_PROJ/.opencode/agent-overrides.json"
  $INIT add explorer-subagent --project "$TMP_PROJ" --yes >/dev/null 2>&1
  grep -q "^model: test/project-pin$" "$TMP_PROJ/.opencode/agents/explorer-subagent.md"
  ! grep -q "test/global-pin" "$TMP_PROJ/.opencode/agents/explorer-subagent.md"
  ! grep -q "test/other-pin" "$TMP_PROJ/.opencode/agents/explorer-subagent.md"
}

@test "project install with no pins injects the tier default by value (#401c)" {
  export HOME="$TMP_PROJ/home"
  mkdir -p "$HOME"
  $INIT add explorer-subagent --project "$TMP_PROJ" --yes >/dev/null 2>&1
  grep -q "^model: zai-coding-plan/glm-5.3-flash$" "$TMP_PROJ/.opencode/agents/explorer-subagent.md"
}

# ---- #412: project models.json is conflict-gated like opencode.json (no clobber) ----

@test "hand-authored models.json survives project install with a --force hint (#412a)" {
  export HOME="$TMP_PROJ/home"
  mkdir -p "$HOME" "$TMP_PROJ/.opencode"
  echo '{"tiers": {"fast": "hand/authored"}}' > "$TMP_PROJ/.opencode/models.json"
  run $INIT add explorer-subagent --project "$TMP_PROJ" --yes
  [ "$status" -eq 0 ]
  echo "$output" | grep -q "conflict (skipped, use --force).*models.json"
  grep -q "hand/authored" "$TMP_PROJ/.opencode/models.json"
  ! grep -q "glm-5.3-flash" "$TMP_PROJ/.opencode/models.json"
}

@test "--force overwrites models.json and the manifest claims it (#412b)" {
  export HOME="$TMP_PROJ/home"
  mkdir -p "$HOME" "$TMP_PROJ/.opencode"
  echo '{"tiers": {"fast": "hand/authored"}}' > "$TMP_PROJ/.opencode/models.json"
  $INIT add explorer-subagent --project "$TMP_PROJ" --yes --force >/dev/null 2>&1
  grep -q '"\$comment"' "$TMP_PROJ/.opencode/models.json"
  [ "$(jq_get "d['modelsPath']" < "$TMP_PROJ/.opencode/.opencode-init.manifest.json")" = "$TMP_PROJ/.opencode/models.json" ]
}

@test "previously-generated models.json re-installs silently (#412c)" {
  export HOME="$TMP_PROJ/home"
  mkdir -p "$HOME"
  $INIT add explorer-subagent --project "$TMP_PROJ" --yes >/dev/null 2>&1
  run $INIT add explorer-subagent --project "$TMP_PROJ" --yes
  [ "$status" -eq 0 ]
  [[ "$output" != *"conflict (skipped"* ]]
  grep -q "glm-5.3-flash" "$TMP_PROJ/.opencode/models.json"
}

@test "hand-authored models.json keeps protection across re-installs (#412d)" {
  export HOME="$TMP_PROJ/home"
  mkdir -p "$HOME" "$TMP_PROJ/.opencode"
  echo '{"tiers": {"fast": "hand/authored"}}' > "$TMP_PROJ/.opencode/models.json"
  # run 1: warn + skip; manifest must NOT claim the file (claim only what we wrote)
  $INIT add explorer-subagent --project "$TMP_PROJ" --yes >/dev/null 2>&1
  [ "$(jq_get "d.get('modelsPath')" < "$TMP_PROJ/.opencode/.opencode-init.manifest.json")" = "None" ]
  # run 2: warning repeats, file still intact — no silent clobber
  run $INIT add code-review-subagent --project "$TMP_PROJ" --yes
  [ "$status" -eq 0 ]
  echo "$output" | grep -q "conflict (skipped, use --force).*models.json"
  grep -q "hand/authored" "$TMP_PROJ/.opencode/models.json"
}

@test "hand-authored opencode.json survives re-installs too (configPath twin, #412)" {
  export HOME="$TMP_PROJ/home"
  mkdir -p "$HOME" "$TMP_PROJ/.opencode"
  echo '{"mcp": {"myserver": {"type": "local", "command": ["echo"]}}}' > "$TMP_PROJ/.opencode/opencode.json"
  $INIT add explorer-subagent --project "$TMP_PROJ" --yes >/dev/null 2>&1
  run $INIT add code-review-subagent --project "$TMP_PROJ" --yes
  [ "$status" -eq 0 ]
  echo "$output" | grep -q "conflict (skipped, use --force).*opencode.json"
  grep -q "myserver" "$TMP_PROJ/.opencode/opencode.json"
  [ "$(jq_get "d.get('configPath')" < "$TMP_PROJ/.opencode/.opencode-init.manifest.json")" = "None" ]
}

@test "project update migrates pre-flip .opencode/skills copies (#561)" {
  run $INIT add tdd-workflow-skill --project "$TMP_PROJ" --yes
  [ "$status" -eq 0 ]
  [ -d "$TMP_PROJ/.agents/skills/tdd-workflow-skill" ]
  # simulated pre-flip leftover (installed before the #561 destination flip)
  mkdir -p "$TMP_PROJ/.opencode/skills/tdd-workflow-skill"
  run $INIT add tdd-workflow-skill --project "$TMP_PROJ" --yes
  [ "$status" -eq 0 ]
  echo "$output" | grep -q "migrated from .opencode/skills"
  [ ! -e "$TMP_PROJ/.opencode/skills/tdd-workflow-skill" ]
  [ -d "$TMP_PROJ/.agents/skills/tdd-workflow-skill" ]
}

@test "prune removes legacy-dir copies of pruned skills (#561)" {
  run $INIT add tdd-workflow-skill --project "$TMP_PROJ" --yes
  [ "$status" -eq 0 ]
  [ -d "$TMP_PROJ/.agents/skills/tdd-workflow-skill" ]
  # simulated pre-flip leftover
  mkdir -p "$TMP_PROJ/.opencode/skills/tdd-workflow-skill"
  # prune-only mode: empty selection removes everything manifest-owned
  run $INIT --project "$TMP_PROJ" --prune
  [ "$status" -eq 0 ]
  echo "$output" | grep -q "legacy .opencode/skills"
  [ ! -e "$TMP_PROJ/.agents/skills/tdd-workflow-skill" ]
  [ ! -e "$TMP_PROJ/.opencode/skills/tdd-workflow-skill" ]
}

@test "--prune --dry-run prunes nothing (#750)" {
  # #750: doPrune never read opts.dryRun — the same gap one verb away. A preset
  # switch previewed with --prune --dry-run deleted every entry the new preset
  # does not hold, then printed "dryRun": true. The real prune stays pinned by
  # the #561 case above (positive control against an over-gate).
  export HOME="$TMP_PROJ/home"
  mkdir -p "$HOME"
  $INIT add tdd-workflow-skill --project "$TMP_PROJ" --yes >/dev/null 2>&1
  local skill_dir="$TMP_PROJ/.agents/skills/tdd-workflow-skill"
  local manifest="$TMP_PROJ/.opencode/.opencode-init.manifest.json"
  [ -d "$skill_dir" ]
  local before
  before=$(cat "$manifest")
  # core does not hold tdd-workflow-skill, so a real --prune deletes it
  run bash -c "$INIT --project '$TMP_PROJ' --preset core --yes --prune --dry-run 2>/dev/null"
  [ "$status" -eq 0 ]
  # stdout is the one dry-run JSON doc; the would-prune list goes to stderr
  echo "$output" | python3 -c "
import json, sys
doc = json.load(sys.stdin)
assert doc['dryRun'] is True and 'tdd-workflow-skill' not in doc['skills'], doc
"
  run $INIT --project "$TMP_PROJ" --preset core --yes --prune --dry-run
  echo "$output" | grep -q "dry run: nothing removed"
  echo "$output" | grep -q "skills/tdd-workflow-skill/"
  # prune-only mode passes through the same gate
  run $INIT --project "$TMP_PROJ" --prune --dry-run
  echo "$output" | grep -q "dry run: nothing removed"
  [ -d "$skill_dir" ]
  [ "$(cat "$manifest")" = "$before" ]
}

@test "add -g/--global installs user scope (npx-skills alias, #563)" {
  export HOME="$TMP_PROJ/home"
  mkdir -p "$HOME"
  run $INIT add tdd-workflow-skill -g --yes
  [ "$status" -eq 0 ]
  [ -d "${HOME}/.config/opencode/skills/tdd-workflow-skill" ]
  run $INIT add code-principles-skill --global --yes
  [ "$status" -eq 0 ]
  [ -d "${HOME}/.config/opencode/skills/code-principles-skill" ]
}

@test "add -g --project conflicts and exits non-zero (#563)" {
  run $INIT add tdd-workflow-skill -g --project "$TMP_PROJ" --yes
  [ "$status" -ne 0 ]
  echo "$output" | grep -q "cannot combine --global with --project"
  [ ! -d "$TMP_PROJ/.agents/skills/tdd-workflow-skill" ]
  run $INIT add tdd-workflow-skill --project "$TMP_PROJ" -g --yes
  [ "$status" -ne 0 ]
  echo "$output" | grep -q "cannot combine --global with --project"
}

@test "--target auto with no harnesses detected exits non-zero (#564)" {
  export HOME="$TMP_PROJ/empty-home"
  mkdir -p "$HOME"
  run $INIT add tdd-workflow-skill --target auto --yes
  [ "$status" -ne 0 ]
  echo "$output" | grep -q "no harness config directories detected"
}

@test "--target auto installs to detected harnesses only (#564)" {
  export HOME="$TMP_PROJ/home"
  mkdir -p "$HOME/.agents"
  run $INIT add tdd-workflow-skill --target auto --yes
  [ "$status" -eq 0 ]
  echo "$output" | grep -q "detected agents"
  [ -d "${HOME}/.agents/skills/tdd-workflow-skill" ]
  [ ! -e "${HOME}/.config/opencode/skills/tdd-workflow-skill" ]
}

@test "--target auto --project dedupes downgraded targets (#564)" {
  export HOME="$TMP_PROJ/home"
  mkdir -p "$HOME/.agents" "$HOME/.claude"
  run $INIT add tdd-workflow-skill --project "$TMP_PROJ" --target auto --yes
  [ "$status" -eq 0 ]
  [ -d "$TMP_PROJ/.agents/skills/tdd-workflow-skill" ]
  # agents+claude both downgrade to the opencode project target — one install
  [ ! -e "${HOME}/.agents/skills/tdd-workflow-skill" ]
  [ ! -e "${HOME}/.claude/skills/tdd-workflow-skill" ]
}

@test "-y and -p aliases work; --project -y value-eat is safe (#564)" {
  run $INIT add tdd-workflow-skill --project "$TMP_PROJ" -y
  [ "$status" -eq 0 ]
  [ -d "$TMP_PROJ/.agents/skills/tdd-workflow-skill" ]
  cd "$TMP_PROJ"
  export HOME="$TMP_PROJ/home2"
  mkdir -p "$HOME"
  run $INIT add code-principles-skill -p -y
  [ "$status" -eq 0 ]
  [ -d "$TMP_PROJ/.agents/skills/code-principles-skill" ]
  [ ! -e "$TMP_PROJ/-y" ]
}

@test "rm alias removes a user-scope install (#564)" {
  export HOME="$TMP_PROJ/home"
  mkdir -p "$HOME"
  run $INIT add tdd-workflow-skill -g --yes
  [ "$status" -eq 0 ]
  run $INIT rm tdd-workflow-skill
  [ "$status" -eq 0 ]
  [ ! -e "${HOME}/.config/opencode/skills/tdd-workflow-skill" ]
}

@test "remove --dry-run prints the plan and writes nothing (#750)" {
  # #750: cmdRemove never read opts.dryRun, so a preview of a skill-set switch
  # deleted installed skills for real. The real remove stays pinned by the #564
  # rm-alias case above (positive control against an over-gate).
  export HOME="$TMP_PROJ/home"
  mkdir -p "$HOME"
  $INIT add tdd-workflow-skill -g --yes >/dev/null 2>&1
  local skill_dir="$HOME/.config/opencode/skills/tdd-workflow-skill"
  local manifest="$HOME/.config/opencode/.skill-manifest.json"
  [ -d "$skill_dir" ]
  local before
  before=$(cat "$manifest")
  run $INIT remove tdd-workflow-skill --dry-run
  [ "$status" -eq 0 ]
  echo "$output" | grep -q '"dryRun": true'
  # bats merges stderr into $output — strip notices so python parses pure JSON
  echo "$output" | sed -n '/^{/,$p' | python3 -c "
import json, sys
plan = json.load(sys.stdin)
assert plan['dryRun'] is True and plan['scope'] == 'user', plan
assert plan['paths'] == ['$skill_dir'], plan
assert plan['manifest']['skills'] is True, plan
assert plan['manifest']['entry']['type'] == 'skill' and 'opencode' in plan['manifest']['entry']['targets'], plan
"
  [ -d "$skill_dir" ]
  grep -q 'tdd-workflow-skill' "$manifest"
  [ "$(cat "$manifest")" = "$before" ]
  # every dry-run outcome is one JSON doc, names the manifest does not know too
  run $INIT remove no-such-skill --dry-run
  [ "$status" -eq 0 ]
  echo "$output" | grep -q '"dryRun": true'
}

# --- #813: remove only deletes copies at manifest-recorded targets ----------

@test "remove keeps a same-named skill it never installed (#813)" {
  # data-loss scenario: a user-authored skill at an unrecorded target must
  # survive remove — only recorded copies are installer-owned
  export HOME="$TMP_PROJ/home"
  mkdir -p "$HOME"
  $INIT add tdd-workflow-skill -g --yes >/dev/null 2>&1
  mkdir -p "$HOME/.claude/skills/tdd-workflow-skill"
  printf -- '---\nname: tdd-workflow-skill\ndescription: user-authored, not the installer\n---\n\n# mine\n' > "$HOME/.claude/skills/tdd-workflow-skill/SKILL.md"
  local mine
  mine=$(cat "$HOME/.claude/skills/tdd-workflow-skill/SKILL.md")
  run $INIT remove tdd-workflow-skill
  [ "$status" -eq 0 ]
  [ ! -e "${HOME}/.config/opencode/skills/tdd-workflow-skill" ]
  [ -f "$HOME/.claude/skills/tdd-workflow-skill/SKILL.md" ]
  [ "$(cat "$HOME/.claude/skills/tdd-workflow-skill/SKILL.md")" = "$mine" ]
  echo "$output" | grep -q "left in place (not installed by this tool): $HOME/.claude/skills/tdd-workflow-skill"
}

@test "remove keeps a same-named agent it never installed (#813)" {
  export HOME="$TMP_PROJ/home"
  mkdir -p "$HOME"
  $INIT add code-review-subagent -g --yes --no-deps >/dev/null 2>&1
  mkdir -p "$HOME/.claude/agents"
  printf -- '---\nname: code-review-subagent\ndescription: user-authored agent\n---\n\nmine\n' > "$HOME/.claude/agents/code-review-subagent.md"
  local mine
  mine=$(cat "$HOME/.claude/agents/code-review-subagent.md")
  run $INIT remove code-review-subagent
  [ "$status" -eq 0 ]
  [ ! -e "${HOME}/.config/opencode/agents/code-review-subagent.md" ]
  [ "$(cat "$HOME/.claude/agents/code-review-subagent.md")" = "$mine" ]
  echo "$output" | grep -q "left in place (not installed by this tool): $HOME/.claude/agents/code-review-subagent.md"
}

@test "remove --dry-run lists only recorded targets plus leftInPlace (#813)" {
  export HOME="$TMP_PROJ/home"
  mkdir -p "$HOME"
  $INIT add tdd-workflow-skill -g --yes >/dev/null 2>&1
  mkdir -p "$HOME/.claude/skills/tdd-workflow-skill"
  printf 'x' > "$HOME/.claude/skills/tdd-workflow-skill/SKILL.md"
  run $INIT remove tdd-workflow-skill --dry-run
  [ "$status" -eq 0 ]
  # bats merges stderr into $output — strip notices so python parses pure JSON
  echo "$output" | sed -n '/^{/,$p' | python3 -c "
import json, sys
plan = json.load(sys.stdin)
assert plan['paths'] == ['$HOME/.config/opencode/skills/tdd-workflow-skill'], plan
assert plan['leftInPlace'] == ['$HOME/.claude/skills/tdd-workflow-skill'], plan
"
  [ -d "${HOME}/.config/opencode/skills/tdd-workflow-skill" ]
  [ -f "$HOME/.claude/skills/tdd-workflow-skill/SKILL.md" ]
}

@test "remove on a legacy manifest cleans the opencode copy only (#813)" {
  # pre-#379 manifest: name arrays, no entries — nothing is recorded, so the
  # opencode default is the only copy removal may touch
  export HOME="$TMP_PROJ/home"
  mkdir -p "$HOME/.config/opencode/skills/tdd-workflow-skill" "$HOME/.claude/skills/tdd-workflow-skill"
  printf 'installed\n' > "$HOME/.config/opencode/skills/tdd-workflow-skill/SKILL.md"
  printf 'mine\n' > "$HOME/.claude/skills/tdd-workflow-skill/SKILL.md"
  cat > "$HOME/.config/opencode/.skill-manifest.json" <<'EOM'
{
  "generatedAt": "2025-01-01T00:00:00.000Z",
  "tool": "opencode-skill",
  "agents": [],
  "skills": ["tdd-workflow-skill"]
}
EOM
  run $INIT remove tdd-workflow-skill
  [ "$status" -eq 0 ]
  [ ! -e "$HOME/.config/opencode/skills/tdd-workflow-skill" ]
  [ "$(cat "$HOME/.claude/skills/tdd-workflow-skill/SKILL.md")" = "mine" ]
}

@test "list/ls command spellings mirror --list (#564)" {
  run $INIT list skills
  [ "$status" -eq 0 ]
  list_out="$output"
  run $INIT --list skills
  [ "$status" -eq 0 ]
  [ "$output" = "$list_out" ]
  run $INIT ls categories
  [ "$status" -eq 0 ]
  run $INIT ls
  [ "$status" -ne 0 ]
  echo "$output" | grep -q "specify a category"
}

@test "--target auto does not self-inflate from the installer's own manifest dir (#564 review)" {
  export HOME="$TMP_PROJ/home"
  mkdir -p "$HOME/.claude"
  # a claude-target install creates ~/.config/opencode/ for its manifest —
  # the auto probe must not read that synthetic signal as "opencode installed"
  run $INIT add tdd-workflow-skill --target claude --yes
  [ "$status" -eq 0 ]
  [ -d "${HOME}/.config/opencode" ]
  run $INIT add code-principles-skill --target auto --yes
  [ "$status" -eq 0 ]
  echo "$output" | grep -q "detected claude"
  [ ! -e "${HOME}/.config/opencode/skills/code-principles-skill" ]
  [ -d "${HOME}/.claude/skills/code-principles-skill" ]
}

@test "add --prune is rejected explicitly on all add paths (#567)" {
  run $INIT add tdd-workflow-skill --prune --yes
  [ "$status" -eq 2 ]
  echo "$output" | grep -q "'--prune' is not an add flag"
  run $INIT add tdd-workflow-skill --project "$TMP_PROJ" --prune --yes
  [ "$status" -eq 2 ]
  echo "$output" | grep -q "'--prune' is not an add flag"
  [ ! -d "$TMP_PROJ/.agents/skills/tdd-workflow-skill" ]
  run $INIT add --all --prune --yes
  [ "$status" -eq 2 ]
  echo "$output" | grep -q "'--prune' is not an add flag"
  # auto-target loop forwards opts through the spread — the guard must still fire
  export HOME="$TMP_PROJ/home"
  mkdir -p "$HOME/.claude"
  run $INIT add tdd-workflow-skill --target auto --prune --yes
  [ "$status" -eq 2 ]
  echo "$output" | grep -q "'--prune' is not an add flag"
}

@test "--target auto --dry-run emits one aggregated doc, multi-detected (#568)" {
  export HOME="$TMP_PROJ/home"
  mkdir -p "$HOME/.agents" "$HOME/.claude"
  run $INIT add tdd-workflow-skill --target auto --dry-run
  [ "$status" -eq 0 ]
  # bats merges stderr into $output — strip notices so python parses pure JSON
  echo "$output" | sed -n '/^{/,$p' | python3 -c "
import json, sys
d = json.load(sys.stdin)
assert d['dryRun'] is True and d['auto'] is True and d['scope'] == 'user', d
assert len(d['targets']) == 2, d
assert [t['target'] for t in d['targets']] == ['agents', 'claude'], d
assert all(t['skills'] == ['tdd-workflow-skill'] for t in d['targets']), d
"
  [ ! -e "${HOME}/.agents/skills/tdd-workflow-skill" ]
  [ ! -e "${HOME}/.claude/skills/tdd-workflow-skill" ]
}

@test "--target auto --dry-run wraps single-detected too (#568)" {
  export HOME="$TMP_PROJ/home2"
  mkdir -p "$HOME/.claude"
  run $INIT add tdd-workflow-skill --target auto --dry-run
  [ "$status" -eq 0 ]
  echo "$output" | sed -n '/^{/,$p' | python3 -c "
import json, sys
d = json.load(sys.stdin)
assert d['auto'] is True and len(d['targets']) == 1 and d['targets'][0]['target'] == 'claude', d
"
}

@test "--target auto --project --dry-run aggregates deduped targets (#568)" {
  export HOME="$TMP_PROJ/home3"
  mkdir -p "$HOME/.agents" "$HOME/.claude"
  run $INIT add tdd-workflow-skill --project "$TMP_PROJ" --target auto --dry-run
  [ "$status" -eq 0 ]
  echo "$output" | sed -n '/^{/,$p' | python3 -c "
import json, sys
d = json.load(sys.stdin)
assert d['auto'] is True and d['scope'] == 'project', d
assert len(d['targets']) == 1, d
assert d['targets'][0]['dryRun'] is True, d
"
  [ ! -d "$TMP_PROJ/.agents/skills/tdd-workflow-skill" ]
  [ ! -e "${HOME}/.agents/skills/tdd-workflow-skill" ]
}

@test "explicit --target --dry-run keeps its plain unwrapped doc (#568)" {
  export HOME="$TMP_PROJ/home4"
  mkdir -p "$HOME/.claude"
  run $INIT add tdd-workflow-skill --target claude --dry-run
  [ "$status" -eq 0 ]
  echo "$output" | sed -n '/^{/,$p' | python3 -c "
import json, sys
d = json.load(sys.stdin)
assert d['dryRun'] is True and d['target'] == 'claude', d
assert 'auto' not in d and 'targets' not in d, d
"
}

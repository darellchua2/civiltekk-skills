#!/usr/bin/env bats

# civiltekk-worker-subagent (#824): one generic subagent that loads whichever
# skill the caller names. Pins the frontmatter contract (permission rules and
# their order — the last matching rule wins, so `skill * allow` must beat the
# global `skill * deny` in deploy/opencode.json while `subagent * deny` holds),
# the fast tier, the body budget (a non-empty body replaces the provider's
# base prompt — keep it under 400 tokens, measured as characters / 4 per
# PLAN-824), and the install surface (on request only, never a default deploy).

REPO="$(cd "$(dirname "$BATS_TEST_FILENAME")/.." && pwd)"
INIT="node ${REPO}/installer/init.mjs"
AGENT="agents/civiltekk-worker-subagent.md"

# frontmatter_rules — print the agent's permissions array as JSON via the
# repo's own parser, so the test sees the exact shipped rule shapes.
frontmatter_rules() {
  node --input-type=module -e '
import { readFileSync } from "node:fs";
import { parseFrontmatter } from "'"${REPO}"'/installer/build-registry.mjs";
const lines = readFileSync(process.argv[1], "utf8").split(/\r?\n/);
const close = lines.findIndex((l, i) => i > 0 && l.trim() === "---");
const fm = parseFrontmatter(lines.slice(1, close));
console.log(JSON.stringify(fm.permissions || null));
' "${REPO}/${AGENT}"
}

@test "worker_agent_file_exists_in_subagent_mode" {
  [ -f "$AGENT" ]
  grep -q '^mode: subagent$' "$AGENT"
}

@test "worker_permission_rules_present_in_beating_order" {
  # The exact rules, in the exact order. Order decides which rule wins: the
  # agent's rules apply after the global ones, so the trailing `skill * allow`
  # overrides the deployed `skill * deny` for every skill, and nothing after
  # the `subagent * deny` may re-allow a subagent launch.
  run frontmatter_rules
  [ "$status" -eq 0 ]
  python3 -c "
import json, sys
rules = json.loads(sys.argv[1])
assert rules == [
    {'action': 'read', 'resource': 'mcp:*', 'effect': 'deny'},
    {'action': 'subagent', 'resource': '*', 'effect': 'deny'},
    {'action': 'skill', 'resource': '*', 'effect': 'allow'},
], rules
" "$output"
}

@test "worker_body_stays_under_400_tokens" {
  [ -f "$AGENT" ]
  # Body = everything after the closing --- fence. Token estimate is
  # characters / 4 (PLAN-824 Design), so the budget is 1599 chars.
  body_chars=$(awk 'f{print} /^---$/{c++; if (c == 2) f = 1}' "$AGENT" | wc -c | tr -d ' ')
  echo "body chars: ${body_chars} (est. $((body_chars / 4)) tokens)" >&3
  [ "$((body_chars / 4))" -lt 400 ]
}

@test "worker_body_keeps_the_rules_live_runs_proved_necessary" {
  # Without the first, the worker called hidden skills missing because they are
  # not in its skill list. Without the second, it committed because the lint
  # skill has a commit step.
  grep -q 'even if it is not in your list of available skills' "$AGENT"
  grep -q 'Commit, push, publish or open a PR only if the caller asked for it' "$AGENT"
}

@test "worker_tier_is_fast" {
  python3 -c "
import json, sys
tiers = json.load(open(sys.argv[1]))['tiers']
assert tiers.get('civiltekk-worker-subagent') == 'fast', tiers.get('civiltekk-worker-subagent')
" "${REPO}/installer/agent-tiers.json"
}

@test "init_add_installs_worker_injected_with_the_fast_model" {
  H="$(mktemp -d)"
  export HOME="$H"
  run $INIT add civiltekk-worker-subagent --yes
  [ "$status" -eq 0 ]
  local installed="$H/.config/opencode/agents/civiltekk-worker-subagent.md"
  [ -f "$installed" ]
  grep -q '^model: zai-coding-plan/glm-5.3-flash$' "$installed"
  # The blanket `skill *` rule is not a named dependency: nothing else installs.
  [ -z "$(find "$H/.config/opencode/skills" -name 'SKILL.md' 2>/dev/null)" ]
  rm -rf "$H"
}

@test "worker_not_installed_by_a_default_setup_run" {
  H="$(mktemp -d)"
  run env -u ZAI_API_KEY HOME="$H" bash -c "
    source '${REPO}/deploy/setup.sh' >/dev/null 2>&1
    trap - ERR
    check_dependencies(){ return 0; }; command_exists(){ return 0; }
    validate_opencode_install(){ return 0; }; check_network(){ return 0; }
    main
  " </dev/null
  [ "$status" -eq 0 ]
  [ ! -e "$H/.config/opencode/agents/civiltekk-worker-subagent.md" ]
  rm -rf "$H"
}

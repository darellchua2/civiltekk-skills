#!/usr/bin/env bats

# Tests for agent/skill count drift prevention (PLAN-GIT-312, D1+D2).
# Verifies count_agents()/Get-AgentCount exist, match disk reality, and
# no stale hardcoded agent-count literals remain in setup scripts.
# Peer to test_markitdown_skill.bats skill-count coverage (PLAN-GIT-264).

SKILLS_DIR="skills"
AGENTS_DIR="agents"

# =============================================================================
# Agent count — dynamic function vs disk
# =============================================================================

@test "agent_count_matches_disk" {
  actual=$(find "$AGENTS_DIR" -maxdepth 1 -name "*.md" | wc -l | tr -d ' ')
  echo "Actual agent count: $actual" >&3

  # setup.sh: source count_agents() and verify output == disk
  source <(sed -n '/^count_agents()/,/^}/p' deploy/setup.sh)
  setup_count=$(count_agents "$AGENTS_DIR" | tr -d ' ')
  echo "setup.sh count_agents output: $setup_count" >&3
  [ "$setup_count" = "$actual" ]
}

@test "agent_count_no_stale_hardcoded_in_setup_sh" {
  # Banner should use $(count_agents ...) interpolation, not literal numbers
  ! grep -qE 'AGENTS \([0-9]+\)' deploy/setup.sh
  ! grep -qE 'Configured [0-9]+ agents:' deploy/setup.sh
}

@test "agent_count_no_stale_hardcoded_in_setup_ps1" {
  ! grep -qE 'AGENTS \([0-9]+\)' deploy/setup.ps1
  ! grep -qE 'Configured [0-9]+ agents:' deploy/setup.ps1
}

@test "setup_ps1_thin_launcher_delegates_counting_to_bash" {
  # #474: setup.ps1 is a thin launcher — agent counting lives in setup.sh
  # (count_agents, pinned above); the ps1 performs no selection logic.
  grep -q 'setup.sh' deploy/setup.ps1
  run grep -q 'function Get-AgentCount' deploy/setup.ps1
  [ "$status" -ne 0 ]
}

# =============================================================================
# Skill count — regression guard (mirrors test_markitdown_skill.bats)
# =============================================================================

@test "skill_count_matches_disk" {
  actual=$(find "$SKILLS_DIR" -maxdepth 2 -name SKILL.md | wc -l | tr -d ' ')
  echo "Actual skill count: $actual" >&3

  source <(sed -n '/^count_skills()/,/^}/p' deploy/setup.sh)
  setup_count=$(count_skills "$SKILLS_DIR" | tr -d ' ')
  echo "setup.sh count_skills output: $setup_count" >&3
  [ "$setup_count" = "$actual" ]
}

# =============================================================================
# README count literals — derived numbers must match the file (#659)
# Pinned-phrase contract: each grep anchors its number to a README count
# context. A PR that rewords one of these phrases updates this list in the
# same PR — never grep bare numbers (false-green class #423/#512).
# =============================================================================

readme_count_assert() { # $1 = path to the README under test
    local readme="$1"
    local disk lean
    disk=$(find "$SKILLS_DIR" -maxdepth 2 -name SKILL.md | wc -l | tr -d ' ')
    lean=$(node -e "console.log(require(process.cwd() + '/deploy/skill-profiles.json').lean.length)")

    # skill-total contexts (same derivation as skill_count_matches_disk above)
    # every check fail-fast: a bare sequence would return only the LAST grep's
    # status and mask earlier misses (#423/#512 false-green class).
    grep -qE "\*\*${disk} ready-to-load skills" "$readme" || return 1
    grep -qE "\+ ${disk} skills\." "$readme" || return 1
    grep -qE "# ${disk} skill directories" "$readme" || return 1
    grep -qE "${disk} skills stay on disk" "$readme" || return 1
    grep -qE "Skill catalog — ${disk} skills by category" "$readme" || return 1
    grep -qE "Current count: \*\*${disk}\*\*" "$readme" || return 1
    # primary-visible context (lean array length)
    grep -qE "\(${lean} primary-visible skills" "$readme" || return 1
}

@test "readme_skill_total_and_lean_match_derived" {
    readme_count_assert "README.md"
}

@test "readme_stale_literal_fails" {
    # Negative fixture: a corrupted count must fail the helper — proves the
    # guard can fail (mirrors skill_profiles.bats' phantom-rule fixture).
    d="$(mktemp -d)"
    sed -E "s/Current count: \*\*[0-9]+\*\*/Current count: **0**/" README.md > "$d/README.md"
    grep -q 'Current count: \*\*0\*\*' "$d/README.md"   # corruption landed
    run readme_count_assert "$d/README.md"
    [ "$status" -ne 0 ]
    rm -rf "$d"
}

# =============================================================================
# README derived counts — reviewer union, review-preset closure, protocol (#751)
# Each literal is DERIVED through the repo's own tooling and pinned to its
# README phrase (same pinned-phrase contract as readme_count_assert above).
# Three different quantities; never collapse them into one number:
#   preset   — what `--preset review` installs: resolveSelection over the
#              registry, presets and dependency map (row convention from #622)
#   union    — named `skill` allow rules across the 4 reviewer agents
#   protocol — skills whose frontmatter says metadata.protocol:
#              autoresearch-opt-in
# =============================================================================

# Prints "<union> <preset> <protocol>". Throws (prints nothing, non-zero) when
# a reviewer file is missing or has no frontmatter, so a caller can never pass
# on an empty or under-counted value.
readme_derived_counts() {
    node --input-type=module -e '
import { readFileSync, readdirSync, existsSync } from "node:fs";
import { join } from "node:path";
const { parseFrontmatter } = await import("./installer/build-registry.mjs");
const { resolveSelection } = await import("./installer/init.mjs");

// frontmatterLines() is not exported from build-registry.mjs; same fences.
const frontmatter = (file) => {
  const lines = readFileSync(file, "utf8").split(/\r?\n/);
  if (lines[0].trim() !== "---") return null;
  const close = lines.findIndex((line, i) => i > 0 && line.trim() === "---");
  return close === -1 ? null : parseFrontmatter(lines.slice(1, close));
};

const reviewers = ["code-review-subagent", "architecture-review-subagent",
                   "language-reviewer-subagent", "uiux-reviewer-subagent"];
const union = new Set();
for (const stem of reviewers) {
  const fm = frontmatter(join("agents", stem + ".md"));
  if (!fm || !Array.isArray(fm.permissions)) throw new Error(stem + ": no permissions frontmatter");
  for (const rule of fm.permissions) {
    if (rule && rule.action === "skill" && rule.effect === "allow" && rule.resource !== "*") union.add(rule.resource);
  }
}

const protocol = readdirSync("skills")
  .filter((dir) => existsSync(join("skills", dir, "SKILL.md")))
  .filter((dir) => (frontmatter(join("skills", dir, "SKILL.md"))?.metadata || {}).protocol === "autoresearch-opt-in")
  .length;

const registry = JSON.parse(readFileSync("installer/registry.json", "utf8"));
const depMap = JSON.parse(readFileSync("installer/dependency-map.json", "utf8"));
// init.mjs does not export loadPresets(); same pack-*.json + name filter.
registry.__presets = {};
for (const file of readdirSync("installer/presets").filter((name) => /^pack-(.+)\.json$/.test(name))) {
  const preset = JSON.parse(readFileSync(join("installer/presets", file), "utf8"));
  if (preset && preset.name) registry.__presets[preset.name] = preset;
}

console.log(union.size, resolveSelection({ presets: ["review"] }, registry, depMap).skills.length, protocol);
'
}

readme_derived_count_assert() { # $1 = path to the README under test
    local readme="$1"
    local union preset protocol
    read -r union preset protocol < <(readme_derived_counts) || return 2
    [[ "$union" =~ ^[0-9]+$ && "$preset" =~ ^[0-9]+$ && "$protocol" =~ ^[0-9]+$ ]] || return 2
    # every check fail-fast (#423/#512 false-green class), fixed strings so the
    # table pipes and the apostrophe need no escaping
    grep -qF "| \`review\` | Code quality gates (code/architecture/language reviewers + ${preset} skills) |" "$readme" || return 1
    grep -qF "the 4 reviewer agents' ${union}-skill union" "$readme" || return 1
    grep -qF "that ${protocol} skills can opt into" "$readme" || return 1
}

@test "readme_reviewer_union_preset_closure_and_protocol_match_disk" {
  # #751: three README literals, three different quantities. The derivation
  # prints its values so a red run shows which number moved.
  local union preset protocol
  read -r union preset protocol < <(readme_derived_counts)
  echo "derived: union=${union} preset=${preset} protocol=${protocol}" >&3
  readme_derived_count_assert "README.md"
}

@test "readme_derived_counts_guard_fails_on_each_drifted_literal" {
  # Negative fixture for the derived guard (#751). The helper is fail-fast, so
  # one corrupted copy would prove only the first phrase: each literal is
  # bumped on its own. The scratch file is built from the derived values, not
  # from README.md, so the fixture holds whether or not README.md is correct.
  local union preset protocol d good
  read -r union preset protocol < <(readme_derived_counts)
  d="$(mktemp -d)"
  good="${d}/good.md"
  printf '| `review` | Code quality gates (code/architecture/language reviewers + %s skills) |\n' "$preset" > "$good"
  printf "the 4 reviewer agents' %s-skill union\nthat %s skills can opt into\n" "$union" "$protocol" >> "$good"
  readme_derived_count_assert "$good"   # positive control: the derived values pass

  sed -E "s/reviewers \+ ${preset} skills/reviewers + $((preset + 1)) skills/" "$good" > "$d/preset.md"
  grep -qF "reviewers + $((preset + 1)) skills" "$d/preset.md"   # corruption landed
  run readme_derived_count_assert "$d/preset.md"
  [ "$status" -ne 0 ]

  sed -E "s/agents' ${union}-skill union/agents' $((union + 1))-skill union/" "$good" > "$d/union.md"
  grep -qF "agents' $((union + 1))-skill union" "$d/union.md"   # corruption landed
  run readme_derived_count_assert "$d/union.md"
  [ "$status" -ne 0 ]

  sed -E "s/that ${protocol} skills can opt into/that $((protocol + 1)) skills can opt into/" "$good" > "$d/protocol.md"
  grep -qF "that $((protocol + 1)) skills can opt into" "$d/protocol.md"   # corruption landed
  run readme_derived_count_assert "$d/protocol.md"
  [ "$status" -ne 0 ]
  rm -rf "$d"
}

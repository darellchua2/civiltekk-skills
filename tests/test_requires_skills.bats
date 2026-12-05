#!/usr/bin/env bats

# Tests for the requiresSkills installer edge (#439, PLANS/PLAN-439.md).
# dependency-map.json skill->skill auto-install: `add <skill>` installs the
# declared prerequisite with a visible notice; --no-deps opts out; dry-run and
# the user-scope manifest list the auto-added skill; the map entries are
# pinned to the guard's handoff pairs (source of truth per AGENTS.md
# §Skill Isolation Contract). Every HANDOFF<n>_OWNER/HANDOFF<n>_TARGETS pair
# in tests/test_skill_isolation.bats is DERIVED from its var block (#752),
# never enumerated here, so a pair added to the guard cannot go unwired. The
# derivation is the isolation guard's own: the parser block is byte-identical
# in both files and strict, so a malformed var block fails the pin too.

REPO="$(cd "$(dirname "$BATS_TEST_FILENAME")/.." && pwd)"
INIT="node ${REPO}/installer/init.mjs"
DEPMAP="${REPO}/installer/dependency-map.json"
GUARD="${REPO}/tests/test_skill_isolation.bats"

MODIFIER="plan-execution-skill"
SLIDE="testing-inline-skill"

setup() {
  export TMP_HOME="$(mktemp -d)"
  export HOME="$TMP_HOME"
}
teardown() { rm -rf "$TMP_HOME"; }

@test "requires_skills_add_auto_installs_prerequisite_with_notice" {
  run bash -c "$INIT add $MODIFIER --yes 2>&1"
  [ "$status" -eq 0 ]
  # Notice pinned to the emitted prefix (init.mjs console.error) — exact
  # enough to catch silent auto-install, loose enough not to pin prose.
  echo "$output" | grep -q "also installing required skill: $SLIDE"
  [ -d "$HOME/.config/opencode/skills/$MODIFIER" ]
  [ -d "$HOME/.config/opencode/skills/$SLIDE" ]
}

@test "requires_skills_manifest_tracks_auto_added_skill" {
  $INIT add "$MODIFIER" --yes >/dev/null 2>&1
  python3 - "$HOME/.config/opencode/.skill-manifest.json" "$MODIFIER" "$SLIDE" <<'PYEOF'
import json, sys
m = json.load(open(sys.argv[1]))
for name in sys.argv[2:4]:
    assert name in m["skills"], f"{name} missing from manifest skills"
    assert m["entries"][name]["type"] == "skill", f"{name} entry type wrong"
print("ok")
PYEOF
}

@test "requires_skills_no_deps_installs_only_named_skill" {
  run bash -c "$INIT add $MODIFIER --no-deps --yes 2>&1"
  [ "$status" -eq 0 ]
  ! echo "$output" | grep -q "also installing"
  [ -d "$HOME/.config/opencode/skills/$MODIFIER" ]
  [ ! -d "$HOME/.config/opencode/skills/$SLIDE" ]
}

@test "requires_skills_dry_run_lists_auto_added_skill" {
  run bash -c "$INIT add $MODIFIER --dry-run 2>/dev/null"
  [ "$status" -eq 0 ]
  echo "$output" | python3 -c "
import sys, json
d = json.load(sys.stdin)
for name in sys.argv[1:3]:
    assert name in d['skills'], f'{name} missing from dry-run skills'
" "$MODIFIER" "$SLIDE"
}

# The map==guard pin. Derives every HANDOFF<n>_OWNER/HANDOFF<n>_TARGETS pair from
# the guard file with the SAME strict parser the isolation guard uses (the
# block is byte-identical in both files, pinned by
# requires_skills_handoff_parser_is_the_isolation_guards_parser) and compares
# the pairs with dependency-map.json requiresSkills in both directions. Prints
# one line per difference and exits 1 on any.
# $1 = guard path (tests/test_skill_isolation.bats or a doctored copy),
# $2 = dependency-map path.
handoff_map_diff() {
  python3 - "$1" "$2" <<'PYEOF'
import json, re, sys

guard_path, depmap_path = sys.argv[1:3]

# HANDOFF-PAIRS-BEGIN
# Strict parser for the guard's var block. The SAME block lives verbatim in
# both guards (tests/test_skill_isolation.bats and
# tests/test_requires_skills.bats); test_requires_skills.bats pins it
# byte-identical. Every breach is a problem, nothing is skipped: a pair number
# defined twice, a half-defined pair, an OWNER not naming exactly one skill,
# an OWNER declared by two pairs, a HANDOFF line that is not a strict
# OWNER/TARGETS definition. Pairs are returned sorted by number, numerically.
def parse_pairs(guard_path):
    owner_re = re.compile(r'^HANDOFF([0-9]+)_OWNER="([^"]*)"$')
    targets_re = re.compile(r'^HANDOFF([0-9]+)_TARGETS="([^"]*)"$')
    owners, targets, problems = {}, {}, []
    with open(guard_path, encoding="utf-8") as fh:
        lines = fh.read().splitlines()
    for lineno, line in enumerate(lines, 1):
        m = owner_re.match(line)
        if m:
            if m.group(1) in owners:
                problems.append("HANDOFF%s_OWNER is defined twice" % m.group(1))
            owners[m.group(1)] = m.group(2).split()
            continue
        m = targets_re.match(line)
        if m:
            if m.group(1) in targets:
                problems.append("HANDOFF%s_TARGETS is defined twice" % m.group(1))
            targets[m.group(1)] = m.group(2).split()
            continue
        if re.match(r"(export\s+)?HANDOFF", line.strip()):
            problems.append(
                "guard line %d is not a strict HANDOFF<n>_OWNER or "
                "HANDOFF<n>_TARGETS definition: %s" % (lineno, line)
            )
    pairs, number_of = [], {}
    for num in sorted(set(owners) | set(targets), key=int):
        if num not in owners or num not in targets:
            problems.append(
                "guard pair HANDOFF%s is half-defined (needs both OWNER and TARGETS)" % num
            )
            continue
        if len(owners[num]) != 1:
            problems.append(
                "guard pair HANDOFF%s OWNER must name exactly one skill (got: %s)"
                % (num, " ".join(owners[num]) or "(empty)")
            )
            continue
        owner = owners[num][0]
        if owner in number_of:
            problems.append(
                "guard pair HANDOFF%s reuses OWNER %s, already declared by "
                "HANDOFF%s (one pair per owner)" % (num, owner, number_of[owner])
            )
            continue
        number_of[owner] = num
        pairs.append((num, owner, targets[num]))
    return pairs, problems


def load_pairs(guard_path):
    "The pairs of a well-formed var block; any problem fails closed (exit 1)."
    pairs, problems = parse_pairs(guard_path)
    if problems:
        print("Malformed handoff var block in %s:" % guard_path)
        print("\n".join(problems))
        sys.exit(1)
    return pairs
# HANDOFF-PAIRS-END

pairs = load_pairs(guard_path)
problems = []
by_owner = {owner: targets for _, owner, targets in pairs}
got = json.load(open(depmap_path)).get("requiresSkills", {})
for num, owner, want in pairs:
    if got.get(owner) != want:
        problems.append("guard pair HANDOFF%s (%s -> %s) has no matching requiresSkills entry (map has: %s)" % (
            num, owner, " ".join(want) or "(empty)", " ".join(got.get(owner, [])) or "(none)"))
for owner, deps in sorted(got.items()):
    if owner not in by_owner:
        problems.append("requiresSkills entry %s -> %s has no guard handoff pair" % (owner, " ".join(deps)))
if problems:
    print("\n".join(problems))
    sys.exit(1)
print("ok: %d handoff pairs mirrored (%s)" % (len(pairs), ", ".join("HANDOFF%s" % num for num, _, _ in pairs)))
PYEOF
}

@test "requires_skills_map_entry_matches_isolation_guard_handoff_pair" {
  # AGENTS.md §Skill Isolation Contract: the guard's uniform owner->targets
  # pairs are the source of truth — the installer edges must be exactly those
  # handoffs (owner -> targets), never drift. The pairs are derived from the
  # guard's var block, so a pair added there without its map entry fails this
  # pin (#752).
  run handoff_map_diff "$GUARD" "$DEPMAP"
  [ "$status" -eq 0 ]
  echo "$output"
  # impliesMcp values must be real MCP server keys (dependency-map $comment claim)
  python3 - "$DEPMAP" "${REPO}/deploy/opencode.json" <<'PYEOF'
import json, sys
d = json.load(open(sys.argv[1]))
oc = json.load(open(sys.argv[2]))
servers = set((oc.get("mcp") or {}).get("servers") or {})
for skill, mcps in d.get("impliesMcp", {}).items():
    for m in mcps:
        assert m in servers, "%s implies unknown MCP server %s" % (skill, m)
print("ok")
PYEOF
}

@test "requires_skills_map_pin_fails_on_a_guard_pair_the_map_lacks_negative_fixture" {
  # #752: the pin derives the pairs, so a pair declared in the guard without
  # its dependency-map entry must fail it. Proved on a COPY of the guard
  # carrying a scratch HANDOFF9 pair the map knows nothing about.
  scratch="${TMP_HOME}/guard-copy.bats"
  cp "$GUARD" "$scratch"
  printf '%s\n' 'HANDOFF9_OWNER="scratch-owner-skill"' 'HANDOFF9_TARGETS="scratch-target-skill"' >> "$scratch"
  run handoff_map_diff "$scratch" "$DEPMAP"
  [ "$status" -ne 0 ]
  echo "$output"
  echo "$output" | grep -qx "guard pair HANDOFF9 (scratch-owner-skill -> scratch-target-skill) has no matching requiresSkills entry (map has: (none))"
}

@test "requires_skills_map_pin_fails_on_a_map_entry_the_guard_lacks_negative_fixture" {
  # The other direction: a requiresSkills entry with no guard pair is an
  # undeclared cross-skill dependency and must fail the pin too.
  scratch="${TMP_HOME}/depmap-copy.json"
  node -e "
const fs=require('fs');
const d=JSON.parse(fs.readFileSync('${DEPMAP}','utf8'));
d.requiresSkills['scratch-map-owner-skill']=['scratch-map-target-skill'];
fs.writeFileSync('${scratch}',JSON.stringify(d,null,2));"
  run handoff_map_diff "$GUARD" "$scratch"
  [ "$status" -ne 0 ]
  echo "$output"
  echo "$output" | grep -qx "requiresSkills entry scratch-map-owner-skill -> scratch-map-target-skill has no guard handoff pair"
}

# Strictness of the var-block parse, fail-closed: the SAME shapes and expected
# messages tests/test_skill_isolation.bats pins for its own scan. The map
# handed to the pin is empty, so only the var block can make it fail.
assert_var_block_rejected() { # $1 = shape; $2 = expected message; $3... = var block lines
  local shape="$1" want="$2"
  shift 2
  local block="${TMP_HOME}/var-block.bats" empty_map="${TMP_HOME}/empty-map.json"
  printf '%s\n' "$@" > "$block"
  printf '%s\n' '{"requiresSkills": {}}' > "$empty_map"
  run handoff_map_diff "$block" "$empty_map"
  [ "$status" -ne 0 ] || { echo "shape '${shape}': malformed var block was accepted"; return 1; }
  echo "shape '${shape}': ${output}"
  echo "$output" | grep -q "^Malformed handoff var block in " || { echo "shape '${shape}': no fail-closed banner"; return 1; }
  echo "$output" | grep -qF -- "$want" || { echo "shape '${shape}': expected '${want}'"; return 1; }
}

@test "requires_skills_var_block_number_defined_twice_fails_closed" {
  assert_var_block_rejected "number defined twice" "HANDOFF8_OWNER is defined twice" \
    'HANDOFF8_OWNER="first-skill"' 'HANDOFF8_OWNER="second-skill"' 'HANDOFF8_TARGETS="target-skill"'
}

@test "requires_skills_var_block_half_defined_pair_fails_closed" {
  assert_var_block_rejected "half-defined pair" "guard pair HANDOFF8 is half-defined (needs both OWNER and TARGETS)" \
    'HANDOFF8_OWNER="owner-skill"'
}

@test "requires_skills_var_block_owner_not_exactly_one_skill_fails_closed" {
  assert_var_block_rejected "OWNER naming two skills" "guard pair HANDOFF8 OWNER must name exactly one skill (got: first-skill second-skill)" \
    'HANDOFF8_OWNER="first-skill second-skill"' 'HANDOFF8_TARGETS="target-skill"'
}

@test "requires_skills_var_block_shared_owner_fails_closed" {
  # Pair numbers iterate sorted numerically (2 before 10), so 10 is the pair
  # that reuses the owner whatever order the lines are written in.
  assert_var_block_rejected "two pairs share an OWNER" "guard pair HANDOFF10 reuses OWNER shared-skill, already declared by HANDOFF2 (one pair per owner)" \
    'HANDOFF10_OWNER="shared-skill"' 'HANDOFF10_TARGETS="t10-skill"' 'HANDOFF2_OWNER="shared-skill"' 'HANDOFF2_TARGETS="t2-skill"'
}

@test "requires_skills_var_block_non_strict_handoff_line_fails_closed" {
  assert_var_block_rejected "non-strict HANDOFF line" 'guard line 1 is not a strict HANDOFF<n>_OWNER or HANDOFF<n>_TARGETS definition: HANDOFF8_OWNERS="first-skill second-skill"' \
    'HANDOFF8_OWNERS="first-skill second-skill"'
}

@test "requires_skills_var_block_well_formed_scratch_pairs_are_accepted" {
  # Control for the five shapes above; also pins the numeric pair order (2, 10)
  # whatever order the lines are written in.
  block="${TMP_HOME}/var-block.bats"
  scratch_map="${TMP_HOME}/scratch-map.json"
  printf '%s\n' 'HANDOFF10_OWNER="second-skill"' 'HANDOFF10_TARGETS="t10-skill"' \
    'HANDOFF2_OWNER="first-skill"' 'HANDOFF2_TARGETS="t2-skill"' > "$block"
  printf '%s\n' '{"requiresSkills": {"first-skill": ["t2-skill"], "second-skill": ["t10-skill"]}}' > "$scratch_map"
  run handoff_map_diff "$block" "$scratch_map"
  [ "$status" -eq 0 ] || { echo "$output"; return 1; }
  [ "$output" = "ok: 2 handoff pairs mirrored (HANDOFF2, HANDOFF10)" ]
}

@test "requires_skills_handoff_parser_is_the_isolation_guards_parser" {
  # "The same strict rules in both" is mechanical: both guards carry the
  # parser verbatim between the HANDOFF-PAIRS marker comments. A drift in
  # either fails here, and so does a missing marker (two empty extractions
  # would otherwise diff clean).
  parser_block() { awk '/^# HANDOFF-PAIRS-BEGIN$/{f=1; next} /^# HANDOFF-PAIRS-END$/{f=0} f' "$1"; }
  guard_block="$(parser_block "$GUARD")"
  pin_block="$(parser_block "$BATS_TEST_FILENAME")"
  [ -n "$guard_block" ] || { echo "HANDOFF-PAIRS markers missing in the guard"; return 1; }
  [ -n "$pin_block" ] || { echo "HANDOFF-PAIRS markers missing in this file"; return 1; }
  if [ "$guard_block" != "$pin_block" ]; then
    echo "the handoff pair parser differs between the two guards:"
    diff <(printf '%s\n' "$guard_block") <(printf '%s\n' "$pin_block")
    return 1
  fi
  echo "parser block identical in both guards ($(printf '%s\n' "$guard_block" | wc -l) lines)"
}

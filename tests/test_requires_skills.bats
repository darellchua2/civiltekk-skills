#!/usr/bin/env bats

# Tests for the requiresSkills installer edge (#439, PLANS/PLAN-439.md).
# dependency-map.json skill->skill auto-install: `add <skill>` installs the
# declared prerequisite with a visible notice; --no-deps opts out; dry-run and
# the user-scope manifest list the auto-added skill; the map entries are
# pinned to the guard's handoff pairs (source of truth per AGENTS.md
# §Skill Isolation Contract). Every HANDOFF<n>_OWNER/HANDOFF<n>_TARGETS pair
# in tests/test_skill_isolation.bats is DERIVED from its var block (#752),
# never enumerated here, so a pair added to the guard cannot go unwired.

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

# The map==guard pin. Derives every ^HANDOFF[0-9]+_(OWNER|TARGETS)= pair from
# the guard file and compares it with dependency-map.json requiresSkills in
# both directions. Prints one line per difference and exits 1 on any.
# $1 = guard path (tests/test_skill_isolation.bats or a doctored copy),
# $2 = dependency-map path.
handoff_map_diff() {
  python3 - "$1" "$2" <<'PYEOF'
import json, re, sys

guard_path, depmap_path = sys.argv[1:3]
owner_re = re.compile(r'^HANDOFF([0-9]+)_OWNER="([^"]*)"$')
targets_re = re.compile(r'^HANDOFF([0-9]+)_TARGETS="([^"]*)"$')
owners, targets, problems = {}, {}, []
with open(guard_path, encoding="utf-8") as fh:
    for line in fh:
        line = line.rstrip("\n")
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

pairs = {}
numbers = sorted(set(owners) | set(targets), key=int)
for num in numbers:
    if num not in owners or num not in targets:
        problems.append("guard pair HANDOFF%s is half-defined (needs both OWNER and TARGETS)" % num)
        continue
    if len(owners[num]) != 1:
        problems.append("guard pair HANDOFF%s OWNER must name exactly one skill (got: %s)" % (num, " ".join(owners[num]) or "(empty)"))
        continue
    pairs[owners[num][0]] = (num, targets[num])

got = json.load(open(depmap_path)).get("requiresSkills", {})
for owner, (num, want) in sorted(pairs.items()):
    if got.get(owner) != want:
        problems.append("guard pair HANDOFF%s (%s -> %s) has no matching requiresSkills entry (map has: %s)" % (
            num, owner, " ".join(want) or "(empty)", " ".join(got.get(owner, [])) or "(none)"))
for owner, deps in sorted(got.items()):
    if owner not in pairs:
        problems.append("requiresSkills entry %s -> %s has no guard handoff pair" % (owner, " ".join(deps)))
if problems:
    print("\n".join(problems))
    sys.exit(1)
print("ok: %d handoff pairs mirrored (%s)" % (len(pairs), ", ".join("HANDOFF%s" % n for n in numbers)))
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

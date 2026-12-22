#!/usr/bin/env bats

# Uninstall picker core (#816): the removable inventory, multi-name remove,
# required-by warnings, the reserved `missing` name, and plugin companion
# lifetime. This code deletes user files — every test runs in a throwaway
# HOME, and the assertions pin what must SURVIVE as hard as what is removed.

REPO="$(cd "$(dirname "$BATS_TEST_FILENAME")/.." && pwd)"
INIT="node ${REPO}/installer/init.mjs"
MODULE="${REPO}/installer/uninstall-items.mjs"
MANIFEST="${HOME}/.config/opencode/.skill-manifest.json"

setup() {
  export UNINSTALL_HOME="$(mktemp -d)"
  export HOME="$UNINSTALL_HOME"
  MANIFEST="${UNINSTALL_HOME}/.config/opencode/.skill-manifest.json"
  mkdir -p "${UNINSTALL_HOME}/.config/opencode"
}

teardown() { rm -rf "$UNINSTALL_HOME"; }

# json_ok <python-assert-script>: parse the JSON tail of $output (bats merges
# stderr — strip notices so python sees a pure document).
json_ok() {
  echo "$output" | sed -n '/^{/,$p' | python3 -c "$1"
}

hand_made_skill() {
  # a user-authored dir the installer never recorded — must survive everything
  mkdir -p "${UNINSTALL_HOME}/.config/opencode/skills/my-own-skill"
  printf -- '---\nname: my-own-skill\ndescription: user-authored, not the installer\n---\n\n# mine\n' \
    > "${UNINSTALL_HOME}/.config/opencode/skills/my-own-skill/SKILL.md"
}

write_manifest() { # <json on stdin>
  mkdir -p "$(dirname "$MANIFEST")"
  cat > "$MANIFEST"
}

###############################################################################
# inventory (--list removable)
###############################################################################

@test "inventory lists recorded items and never a hand-made skill dir" {
  run $INIT add tdd-workflow-skill --yes
  [ "$status" -eq 0 ]
  hand_made_skill
  run $INIT --list removable
  [ "$status" -eq 0 ]
  json_ok "
import json, sys
inv = json.load(sys.stdin)
assert [r['name'] for r in inv['skills']] == ['tdd-workflow-skill'], inv['skills']
assert inv['agents'] == [], inv['agents']
assert inv['missing']['count'] == 0, inv['missing']
assert 'my-own-skill' not in json.dumps(inv), 'hand-made dir must never be listed'
"
}

@test "inventory aggregates fully-gone records into one missing row" {
  write_manifest <<'EOM'
{
  "tool": "opencode-skill",
  "agents": [],
  "skills": ["gone-skill", "kept-skill"],
  "entries": {
    "gone-skill": { "type": "skill", "targets": { "opencode": "sha256:x" } },
    "kept-skill": { "type": "skill", "targets": { "opencode": "sha256:y" } }
  }
}
EOM
  mkdir -p "${UNINSTALL_HOME}/.config/opencode/skills/kept-skill"
  printf 'body\n' > "${UNINSTALL_HOME}/.config/opencode/skills/kept-skill/SKILL.md"
  run $INIT --list removable
  [ "$status" -eq 0 ]
  json_ok "
import json, sys
inv = json.load(sys.stdin)
assert [r['name'] for r in inv['skills']] == ['kept-skill'], inv['skills']
assert inv['missing']['skills'] == ['gone-skill'], inv['missing']
assert inv['missing']['count'] == 1, inv['missing']
"
}

@test "a partly missing entry is listed, not treated as gone" {
  # opencode copy deleted, claude copy still on disk: the record is alive
  write_manifest <<'EOM'
{
  "tool": "opencode-skill",
  "agents": [],
  "skills": ["halfgone-skill"],
  "entries": {
    "halfgone-skill": { "type": "skill", "targets": { "opencode": "sha256:x", "claude": "sha256:y" } }
  }
}
EOM
  mkdir -p "${UNINSTALL_HOME}/.claude/skills/halfgone-skill"
  printf 'claude copy\n' > "${UNINSTALL_HOME}/.claude/skills/halfgone-skill/SKILL.md"
  run $INIT --list removable
  [ "$status" -eq 0 ]
  json_ok "
import json, sys
inv = json.load(sys.stdin)
assert [r['name'] for r in inv['skills']] == ['halfgone-skill'], inv['skills']
assert inv['skills'][0]['targets'] == {'opencode': False, 'claude': True}, inv['skills'][0]
assert inv['missing']['count'] == 0, inv['missing']
"
  # removal still reaches the surviving recorded target only
  run $INIT remove halfgone-skill
  [ "$status" -eq 0 ]
  [ ! -e "${UNINSTALL_HOME}/.claude/skills/halfgone-skill" ]
  ! grep -q 'halfgone-skill' "$MANIFEST"
}

###############################################################################
# multi-name remove
###############################################################################

@test "two comma-separated names remove both and nothing else" {
  run $INIT add tdd-workflow-skill --yes
  [ "$status" -eq 0 ]
  run $INIT add code-principles-skill --yes
  [ "$status" -eq 0 ]
  hand_made_skill
  run $INIT remove tdd-workflow-skill,code-principles-skill
  [ "$status" -eq 0 ]
  [ ! -e "${UNINSTALL_HOME}/.config/opencode/skills/tdd-workflow-skill" ]
  [ ! -e "${UNINSTALL_HOME}/.config/opencode/skills/code-principles-skill" ]
  [ -f "${UNINSTALL_HOME}/.config/opencode/skills/my-own-skill/SKILL.md" ]
  run cat "$MANIFEST"
  json_ok "
import json, sys
m = json.load(sys.stdin)
assert m['skills'] == [], m['skills']
assert m['entries'] == {}, m['entries']
"
}

@test "one unknown name among several removes nothing and exits non-zero" {
  run $INIT add tdd-workflow-skill --yes
  [ "$status" -eq 0 ]
  local before
  before=$(cat "$MANIFEST")
  run $INIT remove tdd-workflow-skill no-such-thing
  [ "$status" -ne 0 ]
  echo "$output" | grep -q "no-such-thing"
  [ -d "${UNINSTALL_HOME}/.config/opencode/skills/tdd-workflow-skill" ]
  [ "$(cat "$MANIFEST")" = "$before" ]
}

@test "requiredBy names the remaining owner in the multi dry-run" {
  # both reviewers require reviewer-baseline-skill: selecting the skill must
  # warn with BOTH owners, and the dry run must delete nothing. --no-deps
  # keeps the manifest exactly the four names under test.
  run $INIT add reviewer-baseline-skill --yes
  [ "$status" -eq 0 ]
  run $INIT add code-review-subagent --yes --no-deps
  [ "$status" -eq 0 ]
  run $INIT add architecture-review-subagent --yes --no-deps
  [ "$status" -eq 0 ]
  run $INIT add tdd-workflow-skill --yes
  [ "$status" -eq 0 ]
  run $INIT remove reviewer-baseline-skill tdd-workflow-skill --dry-run
  [ "$status" -eq 0 ]
  json_ok "
import json, sys
plan = json.load(sys.stdin)
assert plan['dryRun'] is True and plan['scope'] == 'user', plan.keys()
assert plan['requiredBy'].get('reviewer-baseline-skill') == ['architecture-review-subagent', 'code-review-subagent'], plan['requiredBy']
assert 'tdd-workflow-skill' not in plan['requiredBy'], plan['requiredBy']
names = [i['name'] for i in plan['items']]
assert names == ['reviewer-baseline-skill', 'tdd-workflow-skill'], names
assert plan['items'][0]['paths'], 'existing recorded copy must be listed in paths'
"
  [ -d "${UNINSTALL_HOME}/.config/opencode/skills/reviewer-baseline-skill" ]
}

@test "requiredBy warns (stderr) and single-name removal still proceeds" {
  run $INIT add code-review-subagent --yes
  [ "$status" -eq 0 ]
  # single-name non-dry remove: the warning rides stderr, removal proceeds
  run $INIT remove reviewer-baseline-skill
  [ "$status" -eq 0 ]
  [[ "$output" == *"needed by"*"code-review-subagent"* ]]
  [ ! -e "${UNINSTALL_HOME}/.config/opencode/skills/reviewer-baseline-skill" ]
}

###############################################################################
# the reserved `missing` name
###############################################################################

@test "remove missing clears only records with no files left anywhere" {
  write_manifest <<'EOM'
{
  "tool": "opencode-skill",
  "agents": ["gone-agent"],
  "skills": ["gone-skill", "kept-skill"],
  "entries": {
    "gone-agent": { "type": "agent", "targets": { "opencode": "sha256:a" } },
    "gone-skill": { "type": "skill", "targets": { "opencode": "sha256:x" } },
    "kept-skill": { "type": "skill", "targets": { "opencode": "sha256:y" } }
  }
}
EOM
  mkdir -p "${UNINSTALL_HOME}/.config/opencode/skills/kept-skill"
  printf 'body\n' > "${UNINSTALL_HOME}/.config/opencode/skills/kept-skill/SKILL.md"
  run $INIT remove missing
  [ "$status" -eq 0 ]
  run cat "$MANIFEST"
  json_ok "
import json, sys
m = json.load(sys.stdin)
assert m['skills'] == ['kept-skill'], m['skills']
assert m['agents'] == [], m['agents']
assert set(m['entries'].keys()) == {'kept-skill'}, m['entries']
"
  [ -f "${UNINSTALL_HOME}/.config/opencode/skills/kept-skill/SKILL.md" ]
}

@test "remove missing does not touch records that still have a file" {
  write_manifest <<'EOM'
{
  "tool": "opencode-skill",
  "agents": [],
  "skills": ["kept-skill", "gone-skill"],
  "entries": {
    "kept-skill": { "type": "skill", "targets": { "opencode": "sha256:y", "claude": "sha256:z" } },
    "gone-skill": { "type": "skill", "targets": { "opencode": "sha256:x" } }
  }
}
EOM
  # opencode copy gone, claude copy alive → NOT cleared
  mkdir -p "${UNINSTALL_HOME}/.claude/skills/kept-skill"
  printf 'claude copy\n' > "${UNINSTALL_HOME}/.claude/skills/kept-skill/SKILL.md"
  run $INIT remove missing
  [ "$status" -eq 0 ]
  run cat "$MANIFEST"
  json_ok "
import json, sys
m = json.load(sys.stdin)
assert m['skills'] == ['kept-skill'], m['skills']
assert set(m['entries'].keys()) == {'kept-skill'}, m['entries']
"
  [ -f "${UNINSTALL_HOME}/.claude/skills/kept-skill/SKILL.md" ]
}

###############################################################################
# name validation — this command deletes files, so the gate runs first
###############################################################################

@test "names with path separators or dot-dot are rejected before any delete" {
  run $INIT add tdd-workflow-skill --yes
  [ "$status" -eq 0 ]
  local before
  before=$(cat "$MANIFEST")
  run $INIT remove ../evil
  [ "$status" -ne 0 ]
  run $INIT remove "foo/bar"
  [ "$status" -ne 0 ]
  run $INIT remove ".."
  [ "$status" -ne 0 ]
  # one invalid name among valid ones must still remove NOTHING
  run $INIT remove tdd-workflow-skill "../evil"
  [ "$status" -ne 0 ]
  [ -d "${UNINSTALL_HOME}/.config/opencode/skills/tdd-workflow-skill" ]
  [ "$(cat "$MANIFEST")" = "$before" ]
}

###############################################################################
# plugin removal and companions
###############################################################################

@test "plugin removal leaves user-editable config in place and says so" {
  mkdir -p "${UNINSTALL_HOME}/.config/opencode/plugins"
  printf '// plugin\n' > "${UNINSTALL_HOME}/.config/opencode/plugins/opencode-vibeguard-v2.ts"
  printf '{ "patterns": [] }\n' > "${UNINSTALL_HOME}/.config/opencode/plugins/vibeguard.config.json"
  write_manifest <<'EOM'
{
  "tool": "opencode-skill",
  "agents": [],
  "skills": [],
  "plugins": ["opencode-vibeguard-v2.ts", "vibeguard.config.json"],
  "entries": {}
}
EOM
  run $INIT remove opencode-vibeguard-v2.ts
  [ "$status" -eq 0 ]
  [ ! -e "${UNINSTALL_HOME}/.config/opencode/plugins/opencode-vibeguard-v2.ts" ]
  [ -f "${UNINSTALL_HOME}/.config/opencode/plugins/vibeguard.config.json" ]
  echo "$output" | grep -q "left in place (user-editable config).*vibeguard.config.json"
  run cat "$MANIFEST"
  json_ok "
import json, sys
m = json.load(sys.stdin)
assert m['plugins'] == ['vibeguard.config.json'], m['plugins']
"
}

@test "plugin removal takes unshared companions with it" {
  mkdir -p "${UNINSTALL_HOME}/.config/opencode/plugins"
  printf '// plugin\n' > "${UNINSTALL_HOME}/.config/opencode/plugins/opencode-ponytail-scoped.ts"
  mkdir -p "${UNINSTALL_HOME}/.config/opencode/plugins/ponytail"
  printf 'x\n' > "${UNINSTALL_HOME}/.config/opencode/plugins/ponytail/engine.md"
  printf 'attr\n' > "${UNINSTALL_HOME}/.config/opencode/plugins/ATTRIBUTION.md"
  write_manifest <<'EOM'
{
  "tool": "opencode-skill",
  "agents": [],
  "skills": [],
  "plugins": ["opencode-ponytail-scoped.ts", "ponytail/", "ATTRIBUTION.md"],
  "entries": {}
}
EOM
  run $INIT remove opencode-ponytail-scoped.ts
  [ "$status" -eq 0 ]
  [ ! -e "${UNINSTALL_HOME}/.config/opencode/plugins/opencode-ponytail-scoped.ts" ]
  [ ! -e "${UNINSTALL_HOME}/.config/opencode/plugins/ponytail" ]
  [ ! -e "${UNINSTALL_HOME}/.config/opencode/plugins/ATTRIBUTION.md" ]
}

@test "plugin removal keeps a companion a remaining skill still needs" {
  mkdir -p "${UNINSTALL_HOME}/.config/opencode/plugins"
  printf '// plugin\n' > "${UNINSTALL_HOME}/.config/opencode/plugins/opencode-ponytail-scoped.ts"
  mkdir -p "${UNINSTALL_HOME}/.config/opencode/plugins/ponytail"
  printf 'x\n' > "${UNINSTALL_HOME}/.config/opencode/plugins/ponytail/engine.md"
  printf 'attr\n' > "${UNINSTALL_HOME}/.config/opencode/plugins/ATTRIBUTION.md"
  mkdir -p "${UNINSTALL_HOME}/.config/opencode/skills/civiltekk-ponytail-audit-skill"
  printf 'body\n' > "${UNINSTALL_HOME}/.config/opencode/skills/civiltekk-ponytail-audit-skill/SKILL.md"
  write_manifest <<'EOM'
{
  "tool": "opencode-skill",
  "agents": [],
  "skills": ["civiltekk-ponytail-audit-skill"],
  "plugins": ["opencode-ponytail-scoped.ts", "ponytail/", "ATTRIBUTION.md"],
  "entries": {
    "civiltekk-ponytail-audit-skill": { "type": "skill", "targets": { "opencode": "sha256:x" } }
  }
}
EOM
  run $INIT remove opencode-ponytail-scoped.ts
  [ "$status" -eq 0 ]
  [ ! -e "${UNINSTALL_HOME}/.config/opencode/plugins/opencode-ponytail-scoped.ts" ]
  [ -d "${UNINSTALL_HOME}/.config/opencode/plugins/ponytail" ]
  [ -f "${UNINSTALL_HOME}/.config/opencode/plugins/ATTRIBUTION.md" ]
}

# --- review round 1 (wrong deletions / lost records) -------------------------

@test "companion needed-check is pure and honors both edge kinds" {
  # synthetic dep map: the same companion shared by a plugin AND a skill —
  # each remaining consumer alone must keep it, none must let it go
  node -e '
    import("'"$MODULE"'").then((m) => {
      const dm = {
        shipsPlugins: { "skill-x": ["shared.json"] },
        pluginCompanions: { "a.ts": ["shared.json"], "b.ts": ["shared.json"] },
      };
      const need = (remaining) => m.artifactStillNeeded("shared.json", remaining, dm);
      if (need({ skills: [], plugins: [] }) !== false) throw new Error("nothing remains: must be removable");
      if (need({ skills: ["skill-x"], plugins: [] }) !== true) throw new Error("remaining skill must keep it");
      if (need({ skills: [], plugins: ["b.ts"] }) !== true) throw new Error("remaining plugin must keep it");
      if (m.isUserConfigArtifact("vibeguard.config.json") !== true) throw new Error("config must be user-editable class");
      if (m.isUserConfigArtifact("ponytail/") || m.isUserConfigArtifact("ATTRIBUTION.md")) throw new Error("non-config artifacts misclassified");
    });
  '
}

@test "names are allowlisted: flags-as-names and odd tokens rejected" {
  node -e '
    import("'"$MODULE"'").then((m) => {
      const bad = ["--dry-run", "-y", "a b", ".hidden", "..", "a/b", "", "a..b"];
      for (const n of bad) if (m.invalidRemovalName(n) === null) throw new Error("accepted: " + JSON.stringify(n));
      for (const n of ["ok", "ok-skill", "opencode-vibeguard-v2.ts", "ATTRIBUTION.md", "a_1.b-c"]) {
        if (m.invalidRemovalName(n) !== null) throw new Error("rejected: " + JSON.stringify(n));
      }
    });
  '
  # the CLI gate: a flag-looking token inside a name arg must never reach the
  # removal path (today it leaked --dry-run into the real call and exited 0)
  run $INIT add code-principles-skill --yes
  [ "$status" -eq 0 ]
  run $INIT remove "code-principles-skill --dry-run"
  [ "$status" -ne 0 ]
  [ -d "${UNINSTALL_HOME}/.config/opencode/skills/code-principles-skill" ]
}

@test "a hand-written plugin is neither listed nor removed" {
  # plugins/opencode-mine.ts: user-authored, not in the catalog, not in the
  # manifest — the installer has no record owning it, so it must never show
  # up in the picker inventory and never be deleted
  mkdir -p "${UNINSTALL_HOME}/.config/opencode/plugins"
  printf '// mine\n' > "${UNINSTALL_HOME}/.config/opencode/plugins/opencode-mine.ts"
  # a catalog-shipped plugin on disk IS removable (the repo ships it)
  printf '// catalog\n' > "${UNINSTALL_HOME}/.config/opencode/plugins/opencode-vibeguard-v2.ts"
  run $INIT --list removable
  [ "$status" -eq 0 ]
  json_ok "
import json, sys
inv = json.load(sys.stdin)
names = [r['name'] for r in inv['plugins']]
assert 'opencode-mine.ts' not in names, names
assert 'opencode-vibeguard-v2.ts' in names, names
"
  run $INIT remove opencode-mine.ts
  [ -f "${UNINSTALL_HOME}/.config/opencode/plugins/opencode-mine.ts" ]
}

@test "unreadable dirs abort instead of reporting records gone" {
  run $INIT add tdd-workflow-skill --yes
  [ "$status" -eq 0 ]
  chmod 000 "${UNINSTALL_HOME}/.config/opencode/skills"
  run $INIT --list removable
  [ "$status" -ne 0 ]
  run $INIT remove missing
  [ "$status" -ne 0 ]
  run $INIT remove tdd-workflow-skill --dry-run
  [ "$status" -ne 0 ]
  chmod 755 "${UNINSTALL_HOME}/.config/opencode/skills"
  grep -q 'tdd-workflow-skill' "$MANIFEST"
}

@test "an unknown recorded target is never treated as gone" {
  write_manifest <<'EOM'
{
  "tool": "opencode-skill",
  "agents": [],
  "skills": ["futuretarget-skill"],
  "entries": {
    "futuretarget-skill": { "type": "skill", "targets": { "futuretarget": "sha256:x" } }
  }
}
EOM
  run $INIT --list removable
  [ "$status" -eq 0 ]
  json_ok "
import json, sys
inv = json.load(sys.stdin)
assert inv['skills'], 'entry with an unknown target must stay listed'
row = inv['skills'][0]
assert row['name'] == 'futuretarget-skill', row
assert row.get('unknownTargets') == ['futuretarget'], row
assert inv['missing']['count'] == 0, inv['missing']
"
  run $INIT remove missing
  [ "$status" -eq 0 ]
  run cat "$MANIFEST"
  json_ok "
import json, sys
m = json.load(sys.stdin)
assert m['skills'] == ['futuretarget-skill'], m['skills']
"
}

@test "a missing entries record falls back to the opencode target" {
  # manifest.skills knows the name but entries lost the record (pre-#379
  # shape mixed into a modern manifest): cmdRemove probes opencode for it,
  # so the inventory must probe the same way — a file there is NOT gone
  write_manifest <<'EOM'
{
  "tool": "opencode-skill",
  "agents": [],
  "skills": ["unrecorded-skill"],
  "entries": {}
}
EOM
  mkdir -p "${UNINSTALL_HOME}/.config/opencode/skills/unrecorded-skill"
  printf 'body\n' > "${UNINSTALL_HOME}/.config/opencode/skills/unrecorded-skill/SKILL.md"
  run $INIT --list removable
  [ "$status" -eq 0 ]
  json_ok "
import json, sys
inv = json.load(sys.stdin)
assert [r['name'] for r in inv['skills']] == ['unrecorded-skill'], inv['skills']
assert inv['missing']['count'] == 0, inv['missing']
"
}

@test "a dangling symlink is present and removable as a link" {
  write_manifest <<'EOM'
{
  "tool": "opencode-skill",
  "agents": [],
  "skills": ["danglink-skill"],
  "entries": {
    "danglink-skill": { "type": "skill", "targets": { "opencode": "sha256:x" } }
  }
}
EOM
  mkdir -p "${UNINSTALL_HOME}/.config/opencode/skills"
  ln -s /nonexistent/target "${UNINSTALL_HOME}/.config/opencode/skills/danglink-skill"
  run $INIT --list removable
  [ "$status" -eq 0 ]
  json_ok "
import json, sys
inv = json.load(sys.stdin)
assert [r['name'] for r in inv['skills']] == ['danglink-skill'], inv['skills']
assert inv['skills'][0]['targets'] == {'opencode': True}, inv['skills'][0]
assert inv['missing']['count'] == 0, inv['missing']
"
  # removal deletes the LINK, never any target contents
  run $INIT remove danglink-skill
  [ "$status" -eq 0 ]
  [ ! -L "${UNINSTALL_HOME}/.config/opencode/skills/danglink-skill" ]
}

@test "a name that is both a skill and an agent loses neither file" {
  mkdir -p "${UNINSTALL_HOME}/.config/opencode/skills/dual-thing" "${UNINSTALL_HOME}/.config/opencode/agents"
  printf 'skill body\n' > "${UNINSTALL_HOME}/.config/opencode/skills/dual-thing/SKILL.md"
  printf 'agent body\n' > "${UNINSTALL_HOME}/.config/opencode/agents/dual-thing.md"
  write_manifest <<'EOM'
{
  "tool": "opencode-skill",
  "agents": ["dual-thing"],
  "skills": ["dual-thing"],
  "entries": {
    "dual-thing": { "type": "skill", "targets": { "opencode": "sha256:x", "claude": "sha256:y" } }
  }
}
EOM
  run $INIT remove dual-thing
  [ "$status" -eq 0 ]
  [ ! -e "${UNINSTALL_HOME}/.config/opencode/skills/dual-thing" ]
  [ ! -e "${UNINSTALL_HOME}/.config/opencode/agents/dual-thing.md" ]
  run cat "$MANIFEST"
  json_ok "
import json, sys
m = json.load(sys.stdin)
assert m['skills'] == [] and m['agents'] == [], m
assert m['entries'] == {}, m['entries']
"
}

@test "duplicate names collapse to one removal" {
  run $INIT add tdd-workflow-skill --yes
  [ "$status" -eq 0 ]
  run $INIT remove tdd-workflow-skill,tdd-workflow-skill
  [ "$status" -eq 0 ]
  [ ! -e "${UNINSTALL_HOME}/.config/opencode/skills/tdd-workflow-skill" ]
  equal=$(echo "$output" | grep -c "removed 'tdd-workflow-skill' from user scope.")
  [ "$equal" = "1" ]
}

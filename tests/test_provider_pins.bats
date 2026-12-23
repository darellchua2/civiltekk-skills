#!/usr/bin/env bats

# Preset pin shape checks (#468 regression, #823 scope). The repo model list
# is gone — OpenCode and the provider decide what is
# valid — so pins are no longer checked against a catalog. What stays pinned
# is internal consistency of the shipped data files: every preset is an object
# with a `primary`, and every pin is in provider/model form. Offline by
# design; nothing here reads or writes the real $HOME.

PRESETS="installer/provider-presets.json"
DEFAULTS="installer/models.default.json"

# Scratch dirs a test creates, removed by teardown(). A test must not install
# its own EXIT trap: in bats 1.13.0 that replaces the trap bats uses to report
# a failing test, which then prints no "not ok" line, only the warning
# "Executed N-1 instead of expected N tests".
SCRATCH_DIRS=()

teardown() {
  local dir
  for dir in "${SCRATCH_DIRS[@]}"; do rm -rf "$dir"; done
}

# Shared checker: exits non-zero listing every malformed preset or pin.
# argv: <presets.json> [tier-map.json]
PIN_CHECK='
const fs = require("fs");
// node -e has NO script-name argv slot: argv = [execPath, ...args] => slice(1).
const [presetsFile, tierMapFile] = process.argv.slice(1);
const pp = JSON.parse(fs.readFileSync(presetsFile, "utf8"));
const presets = pp.presets || pp;
const broken = [];
for (const [name, p] of Object.entries(presets)) {
  if (name.startsWith("$")) continue;
  if (!p || typeof p !== "object" || Array.isArray(p)) {
    broken.push(`${name}: preset entry is not an object — cannot check pins`);
    continue;
  }
  if (!p.primary) {
    // A preset object without .primary escapes every check below — fail loudly
    // instead (the claude-haiku-4-6 class of silent green).
    broken.push(`${name}: preset object has no "primary" pin`);
    continue;
  }
  const pins = [p.primary, ...Object.values(p.tiers || {})];
  for (const pin of pins) {
    const slash = pin.indexOf("/");
    if (slash < 1) { broken.push(`${name}: not provider/model form: ${pin}`); continue; }
  }
}
if (tierMapFile) {
  const tm = JSON.parse(fs.readFileSync(tierMapFile, "utf8"));
  const pins = [tm.primary, ...Object.values(tm.tiers || {})];
  for (const pin of pins) {
    if (pin.indexOf("/") < 1) broken.push(`models.default.json: not provider/model form: ${pin}`);
  }
}
if (broken.length) throw new Error("malformed pins:\n  " + broken.join("\n  "));
'

@test "every_preset_is_an_object_with_a_primary_and_model_form_pins" {
  node -e "$PIN_CHECK" "$PRESETS"
}

@test "models_default_json_pins_are_provider_model_form" {
  node -e "$PIN_CHECK" "$PRESETS" "$DEFAULTS"
}

@test "induced_broken_pin_fails_the_check" {
  # Negative fixture: reintroduce the historical #468 breakage shape on a copy
  # (a bare model id with no provider prefix) — the checker must catch it.
  local dir
  dir="$(mktemp -d)"
  SCRATCH_DIRS+=("$dir")
  cp "$PRESETS" "$dir/presets.json"
  node -e '
    const fs = require("fs");
    const f = process.argv[1];
    const pp = JSON.parse(fs.readFileSync(f, "utf8"));
    pp.anthropic.tiers.fast = "claude-haiku-4";
    fs.writeFileSync(f, JSON.stringify(pp, null, 2) + "\n");
  ' "$dir/presets.json"
  run node -e "$PIN_CHECK" "$dir/presets.json"
  [ "$status" -ne 0 ]
  [[ "$output" == *"anthropic: not provider/model form: claude-haiku-4"* ]]
}

@test "malformed_preset_shapes_fail_the_check" {
  # Committed fixture for the fail-loudly branches (round-2 review): a
  # primary-less preset object must be reported, never silently skipped —
  # that silent-skip is exactly what let the historical breakage through.
  local dir
  dir="$(mktemp -d)"
  SCRATCH_DIRS+=("$dir")
  cat > "$dir/presets.json" <<'JSON'
{
  "zai": { "primary": "zai-coding-plan/glm-5.3", "tiers": {} },
  "broken-shape": { "label": "no primary key here" },
  "not-an-object": "whoops"
}
JSON
  run node -e "$PIN_CHECK" "$dir/presets.json"
  [ "$status" -ne 0 ]
  [[ "$output" == *'broken-shape: preset object has no "primary" pin'* ]]
  [[ "$output" == *"not-an-object: preset entry is not an object"* ]]
}

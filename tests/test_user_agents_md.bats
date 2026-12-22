#!/usr/bin/env bats
# Shipped user-level AGENTS.md shape pin (#814).
# deploy/.AGENTS.md ships into every session (~/.config/opencode/AGENTS.md);
# the ticket pins it to one heading plus eight one-line rules so detail stays
# in the skills that own it and the file cannot quietly grow back.

setup() {
  FILE="$(cd "$(dirname "$BATS_TEST_FILENAME")/.." && pwd)/deploy/.AGENTS.md"
}

@test "user_agents_md: file exists and is non-empty" {
  [ -s "$FILE" ]
}

@test "user_agents_md: exactly one heading, the pinned one" {
  local headings
  headings="$(grep -c '^#' "$FILE")"
  [ "$headings" -eq 1 ]
  head -n 1 "$FILE" | grep -qx '# Working Rules'
}

@test "user_agents_md: exactly eight rule lines and nothing else" {
  # 9 non-blank lines total: 1 heading + 8 rules; every rule starts with "- ".
  local nonblank rules
  nonblank="$(grep -c -v '^[[:space:]]*$' "$FILE")"
  [ "$nonblank" -eq 9 ]
  rules="$(grep -c '^- ' "$FILE")"
  [ "$rules" -eq 8 ]
}

@test "user_agents_md: no organisation-specific names" {
  # Names are assembled from split strings so this test file does not
  # itself advertise them; matching is case-insensitive. Covers this
  # repo's org plus downstream "…tekk" catalog brands.
  local brand owner betekk canvastekk
  brand="civil""tekk"
  owner="darell""chua2"
  betekk="be""tekk"
  canvastekk="canvas""tekk"
  ! grep -qi -e "$brand" -e "$owner" -e "$betekk" -e "$canvastekk" "$FILE"
}

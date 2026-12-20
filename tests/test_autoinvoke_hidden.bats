#!/usr/bin/env bats
# autoinvoke-hidden guard (#799) — pins the `opencode/autoinvoke: false`
# metadata flag that hides by-name-only skills from the OpenCode skill list:
#   (a) every by-name-only skill carries the flag inside frontmatter metadata
#   (b) every flagged skill is named by exact ID in another file under skills/
#       or agents/ (a hidden skill with no by-ID loader is unreachable) — the
#       guard takes a root argument so it also runs against the fixture tree
#   (c) installer/build-registry.mjs parseFrontmatter reads the flag as the
#       string "false" under metadata
# Uses POSIX grep (+ -F/-x), NOT rg — CI runners don't ship ripgrep (#515 CI fix).

setup() {
  ROOT="$(cd "$(dirname "$BATS_TEST_FILENAME")/.." && pwd)"
  FIXTURE_ROOT="$ROOT/tests/fixtures/autoinvoke"
}

# The 17 by-name-only skills (PLAN-799): family A (inline/baseline/review
# delegates) + family B (dependency skills consumer configs allow by ID).
AUTOINVOKE_SKILLS="
requirements-inline-skill
testing-inline-skill
linting-inline-skill
civiltekk-documentation-inline-skill
responsive-audit-inline-skill
code-review-inline-skill
architecture-review-skill
reviewer-baseline-skill
language-review-checklists-skill
blast-radius-skill
civiltekk-nextjs-skill
civiltekk-test-generation-skill
semantic-release-convention-skill
tdd-workflow-skill
domain-modeling-skill
linting-workflow-skill
coverage-readme-workflow-skill
"

# frontmatter_lines FILE — print SKILL.md frontmatter body (between the --- fences)
frontmatter_lines() {
  awk 'NR==1 && /^---$/{next} /^---$/{exit} {print}' "$1"
}

# metadata_block FILE — print the indented body of the frontmatter `metadata:` block
metadata_block() {
  awk '
    NR==1 && /^---$/{next}
    /^---$/{exit}
    /^metadata:[[:space:]]*$/ {inmeta=1; next}
    inmeta && /^[[:space:]]/{print; next}
    inmeta {exit}
  ' "$1"
}

# has_autoinvoke_flag FILE — success if the metadata block pins the flag
has_autoinvoke_flag() {
  metadata_block "$1" | grep -Fxq '  opencode/autoinvoke: false'
}

# autoinvoke_orphans ROOT — print the ID of every skill under ROOT/skills whose
# metadata pins the flag but that no OTHER file under ROOT/skills or ROOT/agents
# names by exact ID (one per line).
autoinvoke_orphans() {
  local root="$1" files f id
  files="$(find "$root/skills" -name 'SKILL.md' 2>/dev/null)"
  while IFS= read -r f; do
    [ -z "$f" ] && continue
    has_autoinvoke_flag "$f" || continue
    id="$(basename "$(dirname "$f")")"
    if ! grep -rlF -- "$id" "$root/skills" "$root/agents" 2>/dev/null \
        | grep -vxF -- "$f" | grep -q .; then
      printf '%s\n' "$id"
    fi
  done <<< "$files"
}

@test "autoinvoke: every by-name-only skill carries opencode/autoinvoke: false in metadata" {
  local missing="" id f
  while IFS= read -r id; do
    [ -z "$id" ] && continue
    f="$ROOT/skills/$id/SKILL.md"
    if [ ! -f "$f" ] || ! has_autoinvoke_flag "$f"; then
      missing="$missing $id"
    fi
  done <<< "$AUTOINVOKE_SKILLS"
  if [ -n "$missing" ]; then
    echo "by-name-only skills missing the opencode/autoinvoke: false pin:$missing" >&2
    return 1
  fi
}

@test "autoinvoke: every flagged skill is named by ID in another file (loader guard)" {
  [ -d "$ROOT/skills" ] || { echo "no skills dir at $ROOT/skills" >&2; return 1; }
  local n
  n="$(find "$ROOT/skills" -name 'SKILL.md' | wc -l)"
  if [ "$n" -lt 1 ]; then
    echo "0 SKILL.md files under $ROOT/skills — guard would pass vacuously" >&2
    return 1
  fi
  local orphans
  orphans="$(autoinvoke_orphans "$ROOT")"
  if [ -n "$orphans" ]; then
    echo "flagged skills with no by-ID loader:$orphans" >&2
    return 1
  fi
}

@test "autoinvoke: parseFrontmatter reads the flag as \"false\" under metadata" {
  local fm_file
  fm_file="$(mktemp "${TMPDIR:-/tmp}/autoinvoke-sample.XXXXXX")"
  cat > "$fm_file" <<'EOF'
---
name: sample-skill
description: sample
license: Apache-2.0
compatibility: opencode
metadata:
  opencode/autoinvoke: false
category: Sample
---
Body.
EOF
  run node --input-type=module -e "import { readFileSync } from 'node:fs'; import { parseFrontmatter } from './installer/build-registry.mjs'; const fm = parseFrontmatter(readFileSync(0, 'utf8').split(/\r?\n/)); const v = fm.metadata && fm.metadata['opencode/autoinvoke']; if (v !== 'false') { console.error('metadata[opencode/autoinvoke] = ' + JSON.stringify(v) + ' (expected string \"false\")'); process.exit(1); }" < "$fm_file"
  rm -f "$fm_file"
  if [ "$status" -ne 0 ]; then
    echo "parseFrontmatter did not read the flag as \"false\": $output" >&2
    return 1
  fi
}

@test "autoinvoke: guard (b) reports the fixture orphan-skill (flagged, referenced by nothing)" {
  [ -f "$FIXTURE_ROOT/skills/orphan-skill/SKILL.md" ] || { echo "fixture missing: $FIXTURE_ROOT/skills/orphan-skill/SKILL.md" >&2; return 1; }
  local orphans
  orphans="$(autoinvoke_orphans "$FIXTURE_ROOT")"
  if ! printf '%s\n' "$orphans" | grep -Fxq 'orphan-skill'; then
    echo "guard (b) did not report orphan-skill for $FIXTURE_ROOT; got: ${orphans:-<nothing>}" >&2
    return 1
  fi
}

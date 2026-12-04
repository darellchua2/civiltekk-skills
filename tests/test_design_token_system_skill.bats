#!/usr/bin/env bats

# design-token-system-skill contract guard (#743).
# Pins the frontmatter contract (name == directory, Apache-2.0), the model's
# load-bearing numbers (five tone roles, both contrast floors), the side files
# the SKILL.md load table names, and the colour helper's own unit check.
# Skill isolation is enforced separately by tests/test_skill_isolation.bats.

SKILL_DIR="skills/design-token-system-skill"
SKILL_MD="$SKILL_DIR/SKILL.md"

@test "dts: frontmatter contract (name==dir, license, compatibility, bounded description)" {
    [ -f "$SKILL_MD" ]
    grep -q '^name: design-token-system-skill$' "$SKILL_MD"
    grep -q '^license: Apache-2.0$' "$SKILL_MD"
    grep -q '^compatibility: opencode$' "$SKILL_MD"
    # The registry carries the folded description: check its real length there.
    run node -e "
    const s = require('./installer/registry.json').skills.find(x => x.name === 'design-token-system-skill');
    if (!s) process.exit(1);
    const n = s.description.length;
    if (n < 1 || n > 1024) process.exit(2);
    "
    [ "$status" -eq 0 ]
}

@test "dts: required sections present" {
    for section in "## What I do" "## When to use me" "## Model" \
                   "## Side files (load rules)" "## Workflow" "## Audit commands" \
                   "## Return Contract"; do
        grep -qF "$section" "$SKILL_MD"
    done
}

@test "dts: the model states five tone roles, both contrast floors, one variant source" {
    for role in solid on-solid subtle text border; do
        grep -q -- "--tone-X-$role" "$SKILL_MD"
    done
    grep -qF '4.5:1' "$SKILL_MD"
    grep -qF '3:1' "$SKILL_MD"
    grep -qF 'class-variance-authority' "$SKILL_MD"
    grep -qF 'prefers-reduced-motion' "$SKILL_MD"
}

@test "dts: side files the load table names exist" {
    for f in scripts/oklch-contrast.ts scripts/oklch-contrast.test.ts \
             templates/theme-contrast.test.ts templates/eslint-theme-rules.mjs; do
        [ -f "$SKILL_DIR/$f" ]
    done
}

@test "dts: contrast helper unit check (white on black 21:1, self 1:1, alpha compositing)" {
    # The .ts files rely on Node's native type stripping (22.18+ / 24; CI runs 24).
    node -e "require('node:module').stripTypeScriptTypes" || skip "this Node cannot strip TypeScript types"
    run node --test "$SKILL_DIR/scripts/oklch-contrast.test.ts"
    [ "$status" -eq 0 ]
}

@test "dts: lint template is valid JavaScript and defines the three rules" {
    run node --check "$SKILL_DIR/templates/eslint-theme-rules.mjs"
    [ "$status" -eq 0 ]
    for rule in no-hex-color no-arbitrary-scale no-dark-variant; do
        grep -qF "'$rule'" "$SKILL_DIR/templates/eslint-theme-rules.mjs"
    done
}

@test "dts: contrast-test template iterates every theme and fails closed" {
    local template="$SKILL_DIR/templates/theme-contrast.test.ts"
    grep -qF 'for (const selector of THEMES)' "$template"
    grep -qF 'is not defined in this theme block' "$template"
    grep -qF 'circular var() reference' "$template"
}

@test "dts: every bash snippet in SKILL.md carries the portability note" {
    # AGENTS.md §Portability contract rule 3 — review-enforced elsewhere; pinned here.
    local total noted
    total=$(grep -c '^```bash$' "$SKILL_MD")
    noted=$(grep -c '^# Requires bash' "$SKILL_MD")
    [ "$total" -gt 0 ]
    [ "$noted" -eq "$total" ]
}

@test "dts: lean profile + runtime allow rule" {
    run node -e "
    const lean = require('./deploy/skill-profiles.json').lean;
    const rules = require('./deploy/opencode.json').permissions;
    if (!lean.includes('design-token-system-skill')) process.exit(1);
    if (!rules.some(r => r.action === 'skill' && r.resource === 'design-token-system-skill' && r.effect === 'allow')) process.exit(2);
    "
    [ "$status" -eq 0 ]
}

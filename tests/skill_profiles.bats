#!/usr/bin/env bats
# GIT-333: skill-profile mechanism coverage (v2 shapes, PLAN-374).
#   1. every lean key in deploy/skill-profiles.json matches a real skill dir
#   2. lean ⊆ shipped skill allows in deploy/opencode.json (typo guard)
#   3. lean count == 53
#   4. apply-skill-profile.mjs lean rewrites a scratch deployed config to
#      exactly 53 allow rules + a skill deny-all-first; full leaves the
#      shipped permissions array verbatim. Non-skill rules are never touched.
#   5. every shipped skill allow resolves on the root skills/ surface (#607
#      retired the Docker-app second surface; single-surface contract)
#   6. the dead-allow guard itself fails on a phantom rule (negative fixture)
#   7. lean is closed under installer/dependency-map.json requiresSkills (#752:
#      deny-all-first means the profile refuses any required skill it omits)
#   8. the closure guard itself reports a removed required target (negative
#      fixture)
# Note: these tests intentionally do NOT assert the shipped skill-allow count
# (count-drift tests own disk counts; allowlist size is profile-dependent).

setup() {
    PROJECT_ROOT="$(cd "${BATS_TEST_DIRNAME}/.." && pwd)"
    TEST_HOME="$(mktemp -d)"
    teardown_set=true
}

teardown() {
    [ -n "${TEST_HOME:-}" ] && rm -rf "$TEST_HOME"
}

lean_keys() {
    node -e "console.log(require('${PROJECT_ROOT}/deploy/skill-profiles.json').lean.join('\n'))"
}

# #607: skill-allow resources in the config must resolve to a SKILL.md dir in
# the root skills/ surface (the single deployable surface — the former
# Docker-app project skills surface was removed with standalone mode, #607). Raw readdir is NOT enough, so membership is tested by SKILL.md presence.
dead_allows() { # $1 = opencode.json path; prints allow resources matching no surface
    node -e "
const fs=require('fs');
const dirs=(p)=>fs.readdirSync(p).filter(d=>fs.existsSync(p+'/'+d+'/SKILL.md'));
const union=new Set([...dirs('${PROJECT_ROOT}/skills')]);
const c=require('$1');
console.log(c.permissions.filter(r=>r.action==='skill'&&r.effect==='allow'&&r.resource!=='*').map(r=>r.resource).filter(r=>!union.has(r)).join(' '));"
}

# #752: lean is deny-all-first, so a skill the profile allows must not require
# a skill it refuses. Prints one "owner -> target" line per declared
# requiresSkills edge whose target is missing from the profile's lean list.
# Every lean member is checked, targets included, so the open edges of the
# transitive closure are covered too.
lean_closure_gaps() { # $1 = profiles path; $2 = dependency-map path
    node -e "
const lean=new Set(require('$1').lean);
const m=require('$2').requiresSkills||{};
for (const owner of lean) for (const t of m[owner]||[]) if (!lean.has(t)) console.log(owner+' -> '+t);"
}

@test "skill-profiles: lean is closed under requiresSkills" {
    bad=$(lean_closure_gaps "${PROJECT_ROOT}/deploy/skill-profiles.json" "${PROJECT_ROOT}/installer/dependency-map.json")
    [ -z "$bad" ] || { echo "required skill refused by lean (owner -> target): $bad"; return 1; }
}

@test "skill-profiles: closure guard reports a removed required target (negative fixture)" {
    # Un-close the first edge that is closed today: drop its target from a
    # scratch copy of the profile; the guard must report exactly that edge.
    scratch="${TEST_HOME}/profiles.json"
    pair=$(node -e "
const fs=require('fs');
const p=JSON.parse(fs.readFileSync('${PROJECT_ROOT}/deploy/skill-profiles.json','utf8'));
const m=require('${PROJECT_ROOT}/installer/dependency-map.json').requiresSkills||{};
const owner=p.lean.find(o=>(m[o]||[]).some(t=>p.lean.includes(t)));
if (!owner) { console.error('no closed requiresSkills edge in lean - nothing to un-close'); process.exit(1); }
const target=m[owner].find(t=>p.lean.includes(t));
fs.writeFileSync('${scratch}',JSON.stringify({...p,lean:p.lean.filter(k=>k!==target)},null,2));
console.log(owner+' '+target);")
    owner="${pair% *}"
    target="${pair#* }"
    bad=$(lean_closure_gaps "$scratch" "${PROJECT_ROOT}/installer/dependency-map.json")
    echo "removed ${target} from lean; guard reported: ${bad}"
    [ -n "$bad" ] || { echo "guard missed the removed target"; return 1; }
    echo "$bad" | grep -qx "${owner} -> ${target}" || { echo "guard did not report '${owner} -> ${target}' (got: '${bad}')"; return 1; }
}

@test "skill-profiles: lean has exactly 53 keys" {
    count=$(lean_keys | wc -l)
    [ "$count" -eq 53 ]
}

@test "skill-profiles: every lean key matches a skill dir on disk" {
    bad=$(lean_keys | while read -r k; do
        [ -d "${PROJECT_ROOT}/skills/${k}" ] || echo "$k"
    done)
    [ -z "$bad" ] || { echo "not on disk: $bad"; return 1; }
}

@test "skill-profiles: lean is a subset of the shipped skill allows" {
    bad=$(node -e "
const p=require('${PROJECT_ROOT}/deploy/skill-profiles.json');
const c=require('${PROJECT_ROOT}/deploy/opencode.json');
const allow=new Set(c.permissions.filter(r=>r.action==='skill'&&r.effect==='allow'&&r.resource!=='*').map(r=>r.resource));
console.log(p.lean.filter(k=>!allow.has(k)).join(' '));")
    [ -z "$bad" ] || { echo "not in shipped skill allows: $bad"; return 1; }
}

@test "skill-profiles: every shipped skill allow resolves on the root skills surface" {
    bad=$(dead_allows "${PROJECT_ROOT}/deploy/opencode.json")
    [ -z "$bad" ] || { echo "dead allow rules (no SKILL.md on root surface): $bad"; return 1; }
}

@test "skill-profiles: dead-allow guard fails on a phantom rule (negative fixture)" {
    scratch="${TEST_HOME}/opencode.json"
    node -e "
const fs=require('fs');
const c=JSON.parse(fs.readFileSync('${PROJECT_ROOT}/deploy/opencode.json','utf8'));
c.permissions.push({action:'skill',resource:'not-a-real-skill',effect:'allow'});
fs.writeFileSync('${scratch}',JSON.stringify(c,null,2));"
    bad=$(dead_allows "$scratch")
    [ "$bad" = "not-a-real-skill" ] || { echo "guard missed phantom (got: '${bad}')"; return 1; }
}

@test "apply-skill-profile: lean rewrites scratch config to 53 allows + deny-all-first" {
    scratch="${TEST_HOME}/opencode.json"
    cp "${PROJECT_ROOT}/deploy/opencode.json" "$scratch"
    non_skill_before=$(node -e "const c=require('$scratch');console.log(c.permissions.filter(r=>r.action!=='skill').length)")
    run node "${PROJECT_ROOT}/deploy/apply-skill-profile.mjs" \
        --config "$scratch" \
        --profiles "${PROJECT_ROOT}/deploy/skill-profiles.json" \
        --profile lean
    [ "$status" -eq 0 ]
    out=$(node -e "
const c=require('${scratch}');
const rules=c.permissions.filter(r=>r.action==='skill');
const allows=rules.filter(r=>r.resource!=='*');
const first=rules[0]||{};
const nonSkill=c.permissions.filter(r=>r.action!=='skill').length;
console.log(allows.length, first.resource==='*'&&first.effect==='deny'?'deny-ok':'no-deny', nonSkill===${non_skill_before}?'non-skill-ok':'non-skill-lost');")
    echo "result: $out"
    [ "$out" = "53 deny-ok non-skill-ok" ]
}

@test "apply-skill-profile: full is a verified no-op on a fresh copy" {
    scratch="${TEST_HOME}/opencode.json"
    cp "${PROJECT_ROOT}/deploy/opencode.json" "$scratch"
    before=$(node -e "const c=require('${scratch}');console.log(JSON.stringify(c.permissions))")
    run node "${PROJECT_ROOT}/deploy/apply-skill-profile.mjs" \
        --config "$scratch" \
        --profiles "${PROJECT_ROOT}/deploy/skill-profiles.json" \
        --profile full
    [ "$status" -eq 0 ]
    after=$(node -e "const c=require('${scratch}');console.log(JSON.stringify(c.permissions))")
    [ "$before" = "$after" ]
}

@test "apply-skill-profile: unknown profile and typo'd lean keys fail closed" {
    scratch="${TEST_HOME}/opencode.json"
    cp "${PROJECT_ROOT}/deploy/opencode.json" "$scratch"
    run node "${PROJECT_ROOT}/deploy/apply-skill-profile.mjs" --config "$scratch" \
        --profiles "${PROJECT_ROOT}/deploy/skill-profiles.json" --profile bogus
    [ "$status" -ne 0 ]

    # typo guard: a profiles file naming a key absent from the shipped allowlist must fail
    bad_profiles="${TEST_HOME}/bad-profiles.json"
    node -e "
const p=require('${PROJECT_ROOT}/deploy/skill-profiles.json');
p.lean=[...p.lean,'not-a-real-skill'];
require('fs').writeFileSync('${bad_profiles}',JSON.stringify(p,null,2));"
    run node "${PROJECT_ROOT}/deploy/apply-skill-profile.mjs" --config "$scratch" \
        --profiles "$bad_profiles" --profile lean
    [ "$status" -ne 0 ]
}

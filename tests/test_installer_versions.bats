#!/usr/bin/env bats

# Installer versioning contract (#667): latest-tag default install,
# --ref pinning, .skill-source.json provenance sidecar, manifest ref,
# `list installed` rows, sidecar-transparent hashing.

setup() {
    PROJECT_ROOT="$(cd "${BATS_TEST_DIRNAME}/.." && pwd)"
    TEST_HOME="$(mktemp -d)"
}

teardown() {
    [ -n "${TEST_HOME:-}" ] && rm -rf "$TEST_HOME"
}

inst() {
    HOME="$TEST_HOME" node "${PROJECT_ROOT}/installer/init.mjs" "$@"
}

tag_probe_ok() {
    git ls-remote --tags https://github.com/darellchua2/civiltekk-skills.git > /dev/null 2>&1
}

@test "parseTagLines: highest semver wins, peeled refs and non-semver ignored" {
    run node --input-type=module -e "
import { parseTagLines } from '${PROJECT_ROOT}/installer/init.mjs';
const out = ['abc123\trefs/tags/v1.2.3', 'abc124\trefs/tags/v10.0.0', 'abc124\trefs/tags/v10.0.0^{}', 'abc125\trefs/tags/v2.0.0', 'abc126\trefs/heads/main', 'abc127\trefs/tags/release-9'].join('\n');
const empty = parseTagLines('abc123\trefs/heads/main\n');
console.log(parseTagLines(out) + ' ' + empty);"
    [ "$output" = "v10.0.0 null" ]
}

@test "add --source . stamps .skill-source.json + manifest ref" {
    local ver
    ver="$(cat "${PROJECT_ROOT}/VERSION")"
    run inst add code-principles-skill --source . --target opencode --yes --no-deps
    [ "$status" -eq 0 ]
    local sc="${TEST_HOME}/.config/opencode/skills/code-principles-skill/.skill-source.json"
    [ -f "$sc" ]
    run node -e "
const m = JSON.parse(require('fs').readFileSync('${sc}', 'utf8'));
console.log([m.source.startsWith('github:'), m.ref === 'v${ver}', m.version === '${ver}', !!m.installedAt, Array.isArray(m.files) && m.files.includes('SKILL.md')].join(' '));"
    [ "$output" = "true true true true true" ]
    run node -e "
const m = JSON.parse(require('fs').readFileSync('${TEST_HOME}/.config/opencode/.skill-manifest.json', 'utf8'));
const e = m.entries['code-principles-skill'];
console.log(e.ref === 'v${ver}' && e.version === '${ver}');"
    [ "$output" = "true" ]
}

@test "sidecar is hash-transparent: update reports unchanged after add" {
    inst add code-principles-skill --source . --target opencode --yes --no-deps > /dev/null
    run inst update
    [ "$status" -eq 0 ]
    [[ "$output" != *"updated: code-principles-skill"* ]]
}

@test "list installed prints installed-vs-latest rows" {
    inst add code-principles-skill --source . --target opencode --yes --no-deps > /dev/null
    run inst list installed
    [ "$status" -eq 0 ]
    run node -e "
const rows = JSON.parse(require('child_process').execSync(
    'HOME=${TEST_HOME} node ${PROJECT_ROOT}/installer/init.mjs list installed 2>/dev/null').toString());
const r = rows.find((x) => x.name === 'code-principles-skill');
console.log(r && r.installedRef && typeof r.updateAvailable === 'boolean' ? 'row-ok' : 'row-missing');"
    [ "$output" = "row-ok" ]
}

@test "--ref <older-tag> pins the installed ref exactly" {
    tag_probe_ok || skip "network unreachable — ls-remote probe failed"
    run inst add ticketing-skill --ref v12.18.0 --target opencode --yes --no-deps
    [ "$status" -eq 0 ]
    local sc="${TEST_HOME}/.config/opencode/skills/ticketing-skill/.skill-source.json"
    [ -f "$sc" ]
    run node -e "
const m = JSON.parse(require('fs').readFileSync('${sc}', 'utf8'));
console.log(m.ref === 'v12.18.0' && m.version === '12.18.0');"
    [ "$output" = "true" ]
}

# #753: the router installs from the running tree only when that tree IS the
# resolved tag (its own clean checkout at the tag commit). Each case runs this
# branch's installer inside a clone of the latest tag and compares the
# installed SKILL.md with the tag's own copy.
latest_tag() {
    git ls-remote --tags https://github.com/darellchua2/civiltekk-skills.git \
        | node --input-type=module -e "
import { parseTagLines } from '${PROJECT_ROOT}/installer/init.mjs';
let s = ''; process.stdin.on('data', (d) => (s += d)).on('end', () => console.log(parseTagLines(s)));"
}

# $1 = destination; clones the latest tag there and swaps in this branch's
# installer/ (installer/ is outside the provenance check: skills, agents, VERSION).
tag_tree() {
    git -c advice.detachedHead=false clone -q --depth 1 --branch "$LATEST" \
        https://github.com/darellchua2/civiltekk-skills.git "$1"
    rm -rf "$1/installer" && cp -r "${PROJECT_ROOT}/installer" "$1/installer"
}

# $1 = tree to run; remaining args are passed to `add`.
add_from() {
    local tree="$1"; shift
    HOME="$TEST_HOME" node "$tree/installer/init.mjs" add ticketing-skill --target opencode --yes --no-deps "$@"
}

installed_matches_tag() { # compares with the tag's SKILL.md saved by provenance_setup
    local dst="${TEST_HOME}/.config/opencode/skills/ticketing-skill"
    cmp -s "${TEST_HOME}/released-SKILL.md" "$dst/SKILL.md" || return 1
    node -e "process.exit(JSON.parse(require('fs').readFileSync('$dst/.skill-source.json','utf8')).ref === '$LATEST' ? 0 : 1)"
}

provenance_setup() {
    tag_probe_ok || skip "network unreachable — ls-remote probe failed"
    LATEST="$(latest_tag)"
    [ -n "$LATEST" ] && [ "$LATEST" != "null" ]
    TAG="${TEST_HOME}/tag"
    tag_tree "$TAG"
    # kept outside the tree: an untracked file under skills/ would make it dirty
    cp "$TAG/skills/ticketing-skill/SKILL.md" "${TEST_HOME}/released-SKILL.md"
}

@test "provenance: a packed tree (no .git) claiming the latest tag clones it" {
    provenance_setup
    local packed="${TEST_HOME}/packed"
    mkdir -p "$packed" && (cd "$TAG" && tar --exclude=.git -cf - .) | (cd "$packed" && tar -xf -)
    [ "$(cat "$packed/VERSION")" = "${LATEST#v}" ]
    printf '\n<!-- unreleased edit (#753) -->\n' >> "$packed/skills/ticketing-skill/SKILL.md"
    run add_from "$packed"
    [ "$status" -eq 0 ]
    [[ "$output" == *"fetching ${LATEST} (running tree: ${LATEST}, not a clean checkout of the tag)"* ]]
    [[ "$output" != *"detached HEAD"* ]]
    installed_matches_tag
}

@test "provenance: a clean checkout of the tag installs in place with --ref" {
    provenance_setup
    run add_from "$TAG" --ref "$LATEST"
    [ "$status" -eq 0 ]
    [[ "$output" != *"fetching"* ]]
    installed_matches_tag
}

@test "provenance: the tag checkout with an edited skill clones the tag" {
    provenance_setup
    printf '\n<!-- unreleased edit (#753) -->\n' >> "$TAG/skills/ticketing-skill/SKILL.md"
    run add_from "$TAG" --ref "$LATEST"
    [ "$status" -eq 0 ]
    [[ "$output" == *"fetching ${LATEST}"* ]]
    installed_matches_tag
}

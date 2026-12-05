#!/usr/bin/env bats

# update against an npx tree (#757). npm pack leaves .gitignore and
# .npmignore out at any depth, so the npx copy of the catalog is thinner than
# a checkout. The content hash must not read that as a change, and a re-copy
# must not delete what its source cannot supply.
# HOME is sandboxed per test; the repo is packed once per file run.

REPO="$(cd "$(dirname "$BATS_TEST_FILENAME")/.." && pwd)"
SKILL=cad-viewer-skill # the only skill with a nested .gitignore

setup_file() {
  export PACK="$(mktemp -d)"
  # the pack and the npm cache stay outside the repo and outside the real HOME
  npm_config_cache="$PACK/npm-cache" npm pack --quiet --pack-destination "$PACK" "$REPO" >/dev/null
  tar -xzf "$PACK"/*.tgz -C "$PACK"
  export PACKED="$PACK/package"
  export TREE="$REPO"
}
teardown_file() { rm -rf "$PACK"; }

@test "precondition: npm pack leaves the nested ignore file out" {
  [ -f "${TREE}/skills/${SKILL}/scripts/viewer/.gitignore" ]
  [ ! -e "${PACKED}/skills/${SKILL}/scripts/viewer/.gitignore" ]
}

@test "tree and pack hash the same for every skill" {
  run node --input-type=module -e '
    const { readdirSync } = await import("node:fs");
    const { join } = await import("node:path");
    const { hashSkillDir } = await import(process.env.TREE + "/installer/init.mjs");
    const names = readdirSync(join(process.env.TREE, "skills")).filter((d) => !d.startsWith("_")).sort();
    const diff = [];
    for (const n of names) {
      const a = await hashSkillDir(join(process.env.TREE, "skills", n));
      const b = await hashSkillDir(join(process.env.PACKED, "skills", n));
      if (a !== b) diff.push(n);
    }
    console.log((diff.length ? "DIFF " : "same ") + names.length + " skills" + (diff.length ? ": " + diff.join(" ") : ""));
  '
  [ "$status" -eq 0 ]
  echo "$output" | grep -q "^same [0-9]* skills$"
}

setup() {
  export SANDBOX="$(mktemp -d)"
  export HOME="$SANDBOX"
  export SK="$HOME/.config/opencode/skills/$SKILL"
}
teardown() { rm -rf "$SANDBOX"; }

@test "update from the pack tree leaves an unchanged skill untouched (#757)" {
  run node "${REPO}/installer/init.mjs" add "$SKILL" --yes --no-deps
  [ "$status" -eq 0 ]
  [ -f "$SK/scripts/viewer/.gitignore" ]
  [ -f "$SK/.skill-source.json" ]
  run node "${PACKED}/installer/init.mjs" update --no-deps
  [ "$status" -eq 0 ]
  echo "$output" | grep -q "updated 0"
  [ -f "$SK/scripts/viewer/.gitignore" ]
  [ -f "$SK/.skill-source.json" ]
}

@test "the verdict does not follow the source: pack run, then checkout run" {
  run node "${REPO}/installer/init.mjs" add "$SKILL" --yes --no-deps
  [ "$status" -eq 0 ]
  run node "${PACKED}/installer/init.mjs" update --no-deps
  echo "$output" | grep -q "updated 0"
  run node "${REPO}/installer/init.mjs" update --no-deps
  [ "$status" -eq 0 ]
  echo "$output" | grep -q "updated 0"
}

@test "a change applied from the pack tree keeps the stamp and the ignore file" {
  run node "${REPO}/installer/init.mjs" add "$SKILL" --yes --no-deps
  [ "$status" -eq 0 ]
  # a newer release of the skill, in a private copy of the pack tree
  local tree="$SANDBOX/tree"
  cp -r "$PACKED" "$tree"
  printf '\nnew release line\n' >> "$tree/skills/$SKILL/SKILL.md"
  run node "$tree/installer/init.mjs" update --no-deps
  [ "$status" -eq 0 ]
  echo "$output" | grep -q "updated 1"
  grep -q "new release line" "$SK/SKILL.md"
  [ -f "$SK/scripts/viewer/.gitignore" ]
  [ -f "$SK/.skill-source.json" ]
}

@test "a change applied from a complete tree keeps the stamp" {
  run node "${REPO}/installer/init.mjs" add "$SKILL" --yes --no-deps
  [ "$status" -eq 0 ]
  # complete tree: the pack plus the ignore file npm left out
  local tree="$SANDBOX/tree"
  cp -r "$PACKED" "$tree"
  cp "${REPO}/skills/$SKILL/scripts/viewer/.gitignore" "$tree/skills/$SKILL/scripts/viewer/.gitignore"
  printf '\nnew release line\n' >> "$tree/skills/$SKILL/SKILL.md"
  run node "$tree/installer/init.mjs" update --no-deps
  [ "$status" -eq 0 ]
  echo "$output" | grep -q "updated 1"
  grep -q "new release line" "$SK/SKILL.md"
  [ -f "$SK/.skill-source.json" ]
}

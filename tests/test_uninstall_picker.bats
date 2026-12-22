#!/usr/bin/env bats

# Uninstall picker (#816): the multiSelect scrolling window (pure arithmetic),
# the exported row builder (grouped, "(needed by X)", none pre-ticked), and
# the select-uninstall flow's headless conventions in deploy/tui.mjs.

REPO="$(cd "$(dirname "$BATS_TEST_FILENAME")/.." && pwd)"
MODULE="${REPO}/installer/uninstall-items.mjs"
PRIMITIVES="${REPO}/installer/tui-primitives.mjs"
TUI="deploy/tui.mjs"

@test "selectWindow keeps the cursor visible: top, middle, bottom" {
  node -e '
    import("'"$PRIMITIVES"'").then((m) => {
      if (!m.selectWindow) throw new Error("selectWindow not exported");
      // top: at the first row the window starts at 0
      let w = m.selectWindow(10, 0, 3);
      if (w.start !== 0 || w.end !== 3) throw new Error("top: " + JSON.stringify(w));
      // middle: the cursor stays inside, window advances one past-center rule
      w = m.selectWindow(10, 4, 3);
      if (!(w.start <= 4 && w.end > 4)) throw new Error("middle misses cursor: " + JSON.stringify(w));
      // bottom: last row visible, window pinned to the end
      w = m.selectWindow(10, 9, 3);
      if (w.start !== 7 || w.end !== 10) throw new Error("bottom: " + JSON.stringify(w));
    });
  '
}

@test "selectWindow with a terminal shorter than the list" {
  node -e '
    import("'"$PRIMITIVES"'").then((m) => {
      // one-row terminal: the window is exactly the cursor
      let w = m.selectWindow(5, 2, 1);
      if (w.start !== 2 || w.end !== 3) throw new Error("rows=1: " + JSON.stringify(w));
      w = m.selectWindow(5, 4, 1);
      if (w.start !== 4 || w.end !== 5) throw new Error("rows=1 bottom: " + JSON.stringify(w));
      // a list at or under the window renders in full from the top
      w = m.selectWindow(2, 1, 10);
      if (w.start !== 0 || w.end !== 2) throw new Error("short list: " + JSON.stringify(w));
      w = m.selectWindow(0, 0, 5);
      if (w.start !== 0 || w.end !== 0) throw new Error("empty list: " + JSON.stringify(w));
    });
  '
}

@test "multiSelect uses the window and short lists render unchanged" {
  # the render path must go through selectWindow (no full-list draw), and the
  # row template line must be untouched
  grep -q "selectWindow(options.length, idx, rows)" "$REPO/installer/tui-primitives.mjs"
  grep -q '  ${mark} ${box} ${label}' "$REPO/installer/tui-primitives.mjs"
}

@test "uninstall rows are grouped by type with needed-by labels and none pre-ticked" {
  node -e '
    import("'"$MODULE"'").then((m) => {
      const inv = {
        skills: [{ name: "alpha-skill", type: "skill", targets: { opencode: true } }],
        agents: [{ name: "beta-agent", type: "agent", targets: { opencode: true } }],
        plugins: [{ name: "opencode-x.ts", type: "plugin", targets: { opencode: true } }],
        missing: { skills: ["gone-skill"], agents: [], plugins: [], count: 1 },
      };
      const rows = m.buildUninstallRows(inv, { "alpha-skill": ["beta-agent"] });
      if (rows.map((r) => r.type).join() !== "skill,agent,plugin,missing") throw new Error("group order: " + rows.map((r) => r.type));
      const skill = rows[0];
      if (skill.label !== "[skill] alpha-skill (needed by beta-agent)") throw new Error("label: " + skill.label);
      if (skill.checked !== false) throw new Error("row must never be pre-ticked");
      if (rows.some((r) => r.checked)) throw new Error("AC: none pre-ticked");
      if (!rows[3].label.startsWith("Clear 1 record(s) whose files are already gone")) throw new Error("missing row: " + rows[3].label);
      if (rows[3].name !== "missing") throw new Error("reserved name: " + rows[3].name);
      // no needed-by info: bare labels, still nothing ticked
      const plain = m.buildUninstallRows(inv, {});
      if (plain[0].label !== "[skill] alpha-skill") throw new Error("plain label: " + plain[0].label);
      if (plain.some((r) => r.checked)) throw new Error("plain rows pre-ticked");
      // nothing installed at all: no missing row, zero rows
      const empty = m.buildUninstallRows({ skills: [], agents: [], plugins: [], missing: { skills: [], agents: [], plugins: [], count: 0 } }, {});
      if (empty.length !== 0) throw new Error("empty inventory must list nothing");
    });
  '
}

@test "neededByMap derives owners from the real registry" {
  node -e '
    import("'"$MODULE"'").then(async (m) => {
      const fs = await import("node:fs");
      const registry = JSON.parse(fs.readFileSync("'"$REPO"'/installer/registry.json", "utf8"));
      const depMap = JSON.parse(fs.readFileSync("'"$REPO"'/installer/dependency-map.json", "utf8"));
      const inv = {
        skills: [{ name: "reviewer-baseline-skill", type: "skill", targets: { opencode: true } }],
        agents: [{ name: "code-review-subagent", type: "agent", targets: { opencode: true } }],
        plugins: [],
        missing: { skills: [], agents: [], plugins: [], count: 0 },
      };
      const neededBy = m.neededByMap(inv, registry, depMap);
      const owners = neededBy["reviewer-baseline-skill"] || [];
      if (!owners.includes("code-review-subagent")) throw new Error("owner missing: " + JSON.stringify(neededBy));
      if (neededBy["code-review-subagent"]) throw new Error("nothing needs the agent: " + JSON.stringify(neededBy));
    });
  '
}

@test "select-uninstall flow is registered and headless-safe" {
  # dispatch + usage line
  grep -q '"select-uninstall"' "$REPO/$TUI"
  grep -q "select-uninstall" "$REPO/$TUI"
  # non-TTY exits 2 before any prompt; empty selection writes nothing, exits 1
  grep -q "needs a TTY" "$REPO/$TUI"
  grep -q "nothing selected" "$REPO/$TUI"
}

@test "select-uninstall applies the catalog-ownership rule" {
  # a hand-written plugins/opencode-*.ts must never be listed: the picker
  # scans the repo's own plugins dir through scanPluginNames (#816 review)
  grep -q "catalogPluginNames" "$REPO/$TUI"
  grep -q "scanPluginNames" "$REPO/$TUI"
}

@test "select-uninstall non-TTY exits 2 and writes no file" {
  local d
  d="$(mktemp -d)"
  run bash -c "cd '$REPO' && node deploy/tui.mjs select-uninstall --out '$d/pick.json'" </dev/null
  [ "$status" -eq 2 ]
  [ ! -f "$d/pick.json" ]
  rm -rf "$d"
}

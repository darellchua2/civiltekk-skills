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
  # the render path must go through selectWindow (no full-list draw) and
  # truncate BEFORE colouring (round 2: fitting rows stay byte-identical via
  # the pure truncateText; only over-wide rows gain the ellipsis)
  grep -q "selectWindow(options.length, idx, rows)" "$REPO/installer/tui-primitives.mjs"
  grep -q '  ${mark} ${box} ${sel ? CY(label) : DIM(label)}' "$REPO/installer/tui-primitives.mjs"
  grep -q 'truncateText(o.label' "$REPO/installer/tui-primitives.mjs"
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

@test "truncateText keeps fitting rows byte-identical and clips long ones" {
  node -e '
    import("'"$PRIMITIVES"'").then((m) => {
      if (!m.truncateText) throw new Error("truncateText not exported");
      // rows that fit are returned untouched (byte-identical)
      if (m.truncateText("abc", 10) !== "abc") throw new Error("fitting row changed");
      if (m.truncateText("x".repeat(40), 40) !== "x".repeat(40)) throw new Error("exact-width row changed");
      // too long: ends with the ellipsis, never wider than the terminal
      const cut = m.truncateText("x".repeat(60), 40);
      if (cut.length > 40) throw new Error("wider than width: " + cut.length);
      if (!cut.endsWith("…")) throw new Error("no ellipsis");
      if (!cut.startsWith("x")) throw new Error("lost content head");
      // degenerate width: still one visible column
      if (m.truncateText("abcdef", 1).length !== 1) throw new Error("width 1 not respected");
    });
  '
}

@test "uninstall row labels cap the owner list at two plus N more" {
  node -e '
    import("'"$MODULE"'").then((m) => {
      const inv = {
        skills: [{ name: "alpha-skill", type: "skill", targets: { opencode: true } }],
        agents: [],
        plugins: [],
        missing: { skills: [], agents: [], plugins: [], count: 0 },
      };
      const many = m.buildUninstallRows(inv, { "alpha-skill": ["agent-a", "agent-b", "agent-c", "agent-d"] });
      if (!many[0].label.includes("(needed by agent-a, agent-b +2 more)")) throw new Error("many: " + many[0].label);
      if (many[0].label.includes("agent-c,") || many[0].label.includes("agent-c)")) throw new Error("third owner leaked: " + many[0].label);
      const two = m.buildUninstallRows(inv, { "alpha-skill": ["agent-a", "agent-b"] });
      if (!two[0].label.includes("(needed by agent-a, agent-b)")) throw new Error("two: " + two[0].label);
      if (two[0].label.includes("+")) throw new Error("stray +N: " + two[0].label);
      const one = m.buildUninstallRows(inv, { "alpha-skill": ["agent-a"] });
      if (!one[0].label.includes("(needed by agent-a)")) throw new Error("one: " + one[0].label);
    });
  '
}

@test "multiSelect truncates over-wide rows before colouring" {
  grep -q "truncateText" "$REPO/installer/tui-primitives.mjs"
  grep -q "columns" "$REPO/installer/tui-primitives.mjs"
}

@test "picker manifest load is strict, not silently-empty" {
  # readManifestStrict: missing file -> null (nothing installed); corrupt or
  # unreadable -> throws with a clear message (#816 review round 2)
  node -e '
    import("'"$MODULE"'").then(async (m) => {
      if (!m.readManifestStrict) throw new Error("readManifestStrict not exported");
      const fs = await import("node:fs");
      const os = await import("node:os");
      const d = fs.mkdtempSync(os.tmpdir() + "/pkr-");
      if (m.readManifestStrict(d + "/absent.json") !== null) throw new Error("absent must read as null");
      fs.writeFileSync(d + "/bad.json", "not json {{{");
      let threw = null;
      try { m.readManifestStrict(d + "/bad.json"); } catch (e) { threw = e; }
      if (!threw) throw new Error("corrupt manifest must throw");
      fs.writeFileSync(d + "/ok.json", "{\"tool\":\"opencode-skill\"}");
      const ok = m.readManifestStrict(d + "/ok.json");
      if (!ok || ok.tool !== "opencode-skill") throw new Error("valid manifest misread");
      fs.chmodSync(d + "/ok.json", 0o000);
      threw = null;
      try { m.readManifestStrict(d + "/ok.json"); } catch (e) { threw = e; }
      if (!threw) throw new Error("unreadable manifest must throw");
      fs.chmodSync(d + "/ok.json", 0o644);
      fs.rmSync(d, { recursive: true, force: true });
    });
  '
  # and the flow must exit with the ERROR code, not the cancel code
  grep -q "process.exit(3)" "$REPO/$TUI"
}

@test "select-uninstall non-TTY exits 2 and writes no file" {
  local d
  d="$(mktemp -d)"
  run bash -c "cd '$REPO' && node deploy/tui.mjs select-uninstall --out '$d/pick.json'" </dev/null
  [ "$status" -eq 2 ]
  [ ! -f "$d/pick.json" ]
  rm -rf "$d"
}

// installer/uninstall-items.mjs
//
// Pure helpers for the uninstall picker (#816): what may be listed for
// removal, required-by warnings, and plugin companion lifetime. Ownership
// per PLAN-816 Design: the installer (init.mjs cmdRemove) decides what is
// removable and deletes it; deploy/tui.mjs only collects names; setup.sh
// owns the mode, the backup and the confirmation.
//
// No writes, no network — the only I/O is existsSync/readdirSync on
// caller-passed paths (the same documented exception as deploy-plan-items.mjs).

import { existsSync, readdirSync } from "node:fs";
import { join } from "node:path";
import { resolveSelection } from "./init.mjs";

// Reserved inventory name for "records whose files are already gone" — one
// aggregated row, never a real catalog name. Removing it clears stale
// records only; it deletes no files.
export const MISSING_NAME = "missing";

/** Why the name can never address an installed copy, or null when usable.
 * Runs on EVERY requested name before any deletion: the manifest is JSON a
 * user can hand-edit, so the parser is the last line of defense. */
export function invalidRemovalName(name) {
  if (typeof name !== "string" || !name.trim()) return "empty name";
  if (name.includes("/") || name.includes("\\")) return "path separator";
  if (name.includes("..")) return "dot-dot";
  return null;
}

/** `["a,b", " c"]` → `["a","b","c"]` — names arrive space or comma separated. */
export function splitRemovalArgs(args) {
  return (args || []).flatMap((a) => String(a).split(",")).map((s) => s.trim()).filter(Boolean);
}

/** Catalog plugin files in a caller-passed plugins dir: `opencode-*.ts`
 * only — same rule as the deploy picker's scanPluginNames. */
export function scanUserPluginNames(pluginsDir) {
  const names = [];
  try {
    for (const f of readdirSync(pluginsDir)) {
      if (f.startsWith("opencode-") && f.endsWith(".ts")) names.push(f);
    }
  } catch { /* no plugins dir */ }
  return names;
}

/** `.config.json` companions are USER-EDITABLE CONFIG (vibeguard.config.json):
 * a removed plugin never takes them along — only the output reports them. */
export function isUserConfigArtifact(artifact) {
  const a = String(artifact);
  return !a.endsWith("/") && a.endsWith(".config.json");
}

/** Does anything that REMAINS still need this companion artifact? Skills
 * need it via shipsPlugins, plugins via pluginCompanions — depMap edges
 * only, never a forked walker. */
export function artifactStillNeeded(artifact, remaining, depMap) {
  for (const s of remaining.skills || []) if ((depMap?.shipsPlugins?.[s] || []).includes(artifact)) return true;
  for (const p of remaining.plugins || []) if ((depMap?.pluginCompanions?.[p] || []).includes(artifact)) return true;
  return false;
}

/**
 * Removable inventory from caller-passed data. Only installer-added items
 * are listed: manifest skills/agents at their RECORDED targets, plus catalog
 * plugin files found on disk ∪ the manifest's plugins. A hand-made dir is
 * never listed and never deleted. Records whose files are gone at EVERY
 * recorded target collapse into `missing` (one row); a partly missing entry
 * stays listed with per-target presence.
 */
export function buildRemovableInventory({ manifest, targets = {}, pluginsDir, depMap = {} }) {
  const entries = manifest?.entries || null;
  const companions = depMap.pluginCompanions || {};
  const presentAt = (name, type) => {
    const rec = entries?.[name]?.targets;
    // legacy manifests (pre-#379, no entries) predate per-target tracking —
    // opencode only, same rule cmdRemove applies
    const keys = rec ? Object.keys(rec) : (entries ? [] : ["opencode"]);
    const out = {};
    for (const t of keys) {
      const cfg = targets[t];
      const p = !cfg ? null
        : type === "agent" ? (cfg.agentsDir ? join(cfg.agentsDir, `${name}.md`) : null)
        : (cfg.skillsDir ? join(cfg.skillsDir, name) : null);
      out[t] = !!(p && existsSync(p));
    }
    return out;
  };

  const skills = [], agents = [], missingSkills = [], missingAgents = [];
  for (const name of [...(manifest?.skills || [])].sort()) {
    const at = presentAt(name, "skill");
    if (Object.values(at).some(Boolean)) skills.push({ name, type: "skill", targets: at });
    else missingSkills.push(name);
  }
  for (const name of [...(manifest?.agents || [])].sort()) {
    const at = presentAt(name, "agent");
    if (Object.values(at).some(Boolean)) agents.push({ name, type: "agent", targets: at });
    else missingAgents.push(name);
  }

  // plugins: catalog files present in the user plugins dir, plus the
  // manifest's plugins. Companions are never listed — they travel with
  // their plugin. A recorded plugin whose file is gone is a stale record.
  const diskPlugins = scanUserPluginNames(pluginsDir);
  const manifestPlugins = [...new Set(manifest?.plugins || [])];
  const isCompanion = (n) => Object.values(companions).some((arr) => arr.includes(n));
  const plugins = [], missingPlugins = [];
  for (const name of [...new Set([...diskPlugins, ...manifestPlugins])].sort()) {
    if (isCompanion(name)) continue;
    if (existsSync(join(pluginsDir, name))) plugins.push({ name, type: "plugin", targets: { opencode: true } });
    else if (manifestPlugins.includes(name)) missingPlugins.push(name);
  }

  return {
    skills,
    agents,
    plugins,
    missing: {
      skills: missingSkills,
      agents: missingAgents,
      plugins: missingPlugins,
      count: missingSkills.length + missingAgents.length + missingPlugins.length,
    },
  };
}

/**
 * For each SELECTED name, which installed entries that would REMAIN need it?
 * Closures come from resolveSelection — the installer's own resolver — so a
 * warning can never drift from what `add` installs. Warn-only data; callers
 * never block on it.
 */
export function requiredByFor(selected, installed, registry, depMap) {
  const out = {};
  const note = (name, owner) => { (out[name] ||= []).push(owner); };
  const remainingSkills = (installed.skills || []).filter((s) => !(selected.skills || []).includes(s));
  const remainingAgents = (installed.agents || []).filter((a) => !(selected.agents || []).includes(a));
  for (const s of remainingSkills) {
    const sel = resolveSelection({ skills: [s] }, registry, depMap);
    for (const picked of selected.skills || []) if (picked !== s && sel.skills.includes(picked)) note(picked, s);
    for (const picked of selected.agents || []) if (sel.agents.includes(picked)) note(picked, s);
    const ships = depMap?.shipsPlugins?.[s] || [];
    for (const picked of selected.plugins || []) if (ships.includes(picked)) note(picked, s);
  }
  for (const a of remainingAgents) {
    const sel = resolveSelection({ agents: [a] }, registry, depMap);
    for (const picked of selected.skills || []) if (sel.skills.includes(picked)) note(picked, a);
    for (const picked of selected.agents || []) if (picked !== a && sel.agents.includes(picked)) note(picked, a);
  }
  return out;
}

/** Picker labels: for EVERY listed item, which OTHER installed entries need
 * it. Same rule as requiredByFor — one closure implementation, O(n) resolver
 * runs over the installed set. */
export function neededByMap(inventory, registry, depMap) {
  const installed = {
    skills: inventory.skills.map((r) => r.name),
    agents: inventory.agents.map((r) => r.name),
    plugins: inventory.plugins.map((r) => r.name),
  };
  const out = {};
  for (const kind of ["skills", "agents", "plugins"]) {
    for (const name of installed[kind]) {
      const owners = requiredByFor({ [kind]: [name] }, installed, registry, depMap)[name];
      if (owners?.length) out[name] = owners;
    }
  }
  return out;
}

/** Picker rows: grouped skill → agent → plugin, then the reserved missing
 * row when there is anything to clear. Labels carry "(needed by X)";
 * checked:false everywhere — the picker never pre-ticks (#816 AC). */
export function buildUninstallRows(inventory, neededBy = {}) {
  const suffix = (name) => {
    const owners = neededBy[name];
    return owners?.length ? ` (needed by ${owners.join(", ")})` : "";
  };
  const rows = [];
  for (const s of inventory.skills) rows.push({ type: "skill", name: s.name, value: s.name, label: `[skill] ${s.name}${suffix(s.name)}`, checked: false });
  for (const a of inventory.agents) rows.push({ type: "agent", name: a.name, value: a.name, label: `[agent] ${a.name}${suffix(a.name)}`, checked: false });
  for (const p of inventory.plugins) rows.push({ type: "plugin", name: p.name, value: p.name, label: `[plugin] ${p.name}${suffix(p.name)}`, checked: false });
  if (inventory.missing.count > 0)
    rows.push({ type: "missing", name: MISSING_NAME, value: MISSING_NAME, label: `Clear ${inventory.missing.count} record(s) whose files are already gone`, checked: false });
  return rows;
}

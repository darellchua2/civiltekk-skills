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

import { existsSync, lstatSync, readFileSync, readdirSync } from "node:fs";
import { join } from "node:path";
import { resolveSelection } from "./init.mjs";

// The catalog plugin scanner is THE plugin-name rule (deploy-plan-items.mjs)
// — re-exported so init.mjs and deploy/tui.mjs scan the repo's own plugins
// dir through the same code instead of a forked copy.
export { scanPluginNames } from "./deploy-plan-items.mjs";

// Reserved inventory name for "records whose files are already gone" — one
// aggregated row, never a real catalog name. Removing it clears stale
// records only; it deletes no files.
export const MISSING_NAME = "missing";

/** Why the name can never address an installed copy, or null when usable.
 * Runs on EVERY requested name before any deletion: the manifest is JSON a
 * user can hand-edit, so the parser is the last line of defense. Allowlist
 * (bare catalog identifier) — a flag-shaped or spaced token must never
 * survive into the removal path. */
export function invalidRemovalName(name) {
  if (typeof name !== "string" || !name.trim()) return "empty name";
  if (name.includes("..")) return "dot-dot";
  if (!/^[A-Za-z0-9][A-Za-z0-9._-]*$/.test(name))
    return "not a bare catalog identifier (letters, digits, dot, dash, underscore only)";
  return null;
}

/** `["a,b", " c"]` → `["a","b","c"]` — names arrive space or comma separated;
 * duplicates collapse so `a,a` installs/removes once and prints once (#831). */
export function splitNameArgs(args) {
  return [...new Set(
    (args || []).flatMap((a) => String(a).split(",")).map((s) => s.trim()).filter(Boolean),
  )];
}

/**
 * Is the path absent? lstat (not stat, not existsSync — existsSync reports
 * unreadable dirs and dangling links as absent, which would clear live
 * records). Only ENOENT/ENOTDIR means absent; ANY other error throws, and
 * the caller must abort the whole command — files may exist that we cannot
 * see. A dangling link is PRESENT (lstat succeeds): it can be removed as a
 * link, never follow-deleted.
 */
export function pathPresent(p) {
  try {
    lstatSync(p);
    return true;
  } catch (e) {
    if (e && (e.code === "ENOENT" || e.code === "ENOTDIR")) return false;
    throw Object.assign(new Error(`cannot inspect ${p}: ${e.message}`), { code: e && e.code, path: p });
  }
}

/** Catalog plugin files in the USER plugins dir (opencode-*.ts). readdir
 * errors: only ENOENT/ENOTDIR means "no plugins dir"; anything else throws
 * (a permission problem must not read as "nothing installed"). */
export function scanUserPluginNames(pluginsDir) {
  let entries;
  try {
    entries = readdirSync(pluginsDir);
  } catch (e) {
    if (e && (e.code === "ENOENT" || e.code === "ENOTDIR")) return [];
    throw Object.assign(new Error(`cannot read ${pluginsDir}: ${e.message}`), { code: e && e.code });
  }
  return entries.filter((f) => f.startsWith("opencode-") && f.endsWith(".ts"));
}

/**
 * Strict manifest read for the PICKER (#816 review round 2): a missing file
 * is null (nothing installed — a clean home is fine), but a corrupt or
 * unreadable manifest must THROW — reading it as "nothing installed" would
 * let setup.sh report the failure as a user cancellation. Caller-passed
 * path; the picker's one I/O exception alongside the scans above.
 */
export function readManifestStrict(manifestPath) {
  if (!manifestPath) return null;
  let txt;
  try {
    txt = readFileSync(manifestPath, "utf8");
  } catch (e) {
    if (e && (e.code === "ENOENT" || e.code === "ENOTDIR")) return null;
    throw new Error(`manifest ${manifestPath} cannot be read (${e && e.code}): remove or fix it, then re-run`);
  }
  try {
    return JSON.parse(txt.replace(/^[ \t]*"\$comment"[ \t]*:.*$(\r?\n)?/gm, ""));
  } catch (e) {
    throw new Error(`manifest ${manifestPath} is not valid JSON (${e.message}): fix or remove it, then re-run`);
  }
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
 * ONE recorded-targets rule, shared by the inventory and by removal (review
 * round 1): no recorded entry probes the opencode target only (legacy
 * manifests predate per-target tracking — the same fallback cmdRemove has
 * always applied); unknown target keys are surfaced, NEVER counted absent
 * (files may exist where this version cannot see them); every probe is
 * pathPresent (lstat — see above). Returns
 * { keys, unknown, present: {target: bool}, paths: {target: absPath|null} }.
 */
export function probeRecordedTargets(name, type, entryTargets, targetsTable) {
  const keys = entryTargets ? Object.keys(entryTargets) : ["opencode"];
  const present = {}, paths = {}, unknown = [];
  for (const t of keys) {
    const cfg = targetsTable[t];
    if (!cfg) { unknown.push(t); continue; }
    const p = type === "agent"
      ? (cfg.agentsDir ? join(cfg.agentsDir, `${name}.md`) : null)
      : (cfg.skillsDir ? join(cfg.skillsDir, name) : null);
    paths[t] = p;
    present[t] = p ? pathPresent(p) : false;
  }
  return { keys, unknown, present, paths };
}

/**
 * Removable inventory from caller-passed data. Only installer-added items
 * are listed: manifest skills/agents at their RECORDED targets, plus plugins
 * that the repo catalog ships or the manifest records — a hand-written
 * plugin file is never listed and never removed. A hand-made skill dir is
 * never listed. Records whose files are gone at EVERY known recorded target
 * (and only known targets) collapse into `missing` (one row); a partly
 * missing entry stays listed with per-target presence. Throws on unreadable
 * paths — the caller aborts, it must never report a record gone.
 */
export function buildRemovableInventory({ manifest, targets = {}, pluginsDir, catalogPluginNames = [], depMap = {} }) {
  const entries = manifest?.entries || null;
  const companions = depMap.pluginCompanions || {};

  const skills = [], agents = [], missingSkills = [], missingAgents = [];
  const inventoryOf = (names, type, sink, missingSink) => {
    for (const name of [...(names || [])].sort()) {
      const probe = probeRecordedTargets(name, type, entries?.[name]?.targets ?? null, targets);
      const at = { ...probe.present };
      for (const t of probe.unknown) at[t] = null; // unknown target: presence unknowable here
      const gone = probe.unknown.length === 0 && !Object.values(probe.present).some(Boolean);
      if (gone) missingSink.push(name);
      else sink.push({ name, type, targets: at, ...(probe.unknown.length ? { unknownTargets: probe.unknown } : {}) });
    }
  };
  inventoryOf(manifest?.skills, "skill", skills, missingSkills);
  inventoryOf(manifest?.agents, "agent", agents, missingAgents);

  // plugins: catalog files found on disk + the manifest's plugins, MINUS
  // companions (they travel with their plugin). A disk file the catalog does
  // not ship and no record owns is the user's own — never listed. A recorded
  // plugin whose file is gone is a stale record.
  const diskPlugins = scanUserPluginNames(pluginsDir);
  const manifestPlugins = [...new Set(manifest?.plugins || [])];
  const catalog = new Set(catalogPluginNames || []);
  const isCompanion = (n) => Object.values(companions).some((arr) => arr.includes(n));
  const plugins = [], missingPlugins = [];
  for (const name of [...new Set([...diskPlugins, ...manifestPlugins])].sort()) {
    if (isCompanion(name)) continue;
    const present = pathPresent(join(pluginsDir, name));
    if (present) {
      if (!catalog.has(name) && !manifestPlugins.includes(name)) continue; // user's own
      plugins.push({ name, type: "plugin", targets: { opencode: true } });
    } else if (manifestPlugins.includes(name)) {
      missingPlugins.push(name);
    }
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
 * row when there is anything to clear. Labels carry "(needed by X)" —
 * capped at two owners plus "+N more" so a full catalog stays inside one
 * terminal line; checked:false everywhere — the picker never pre-ticks. */
export function buildUninstallRows(inventory, neededBy = {}) {
  const suffix = (name) => {
    const owners = neededBy[name] || [];
    if (!owners.length) return "";
    const shown = owners.slice(0, 2).join(", ");
    const rest = owners.length - shown.split(", ").length;
    return rest > 0 ? ` (needed by ${shown} +${rest} more)` : ` (needed by ${shown})`;
  };
  const rows = [];
  for (const s of inventory.skills) rows.push({ type: "skill", name: s.name, value: s.name, label: `[skill] ${s.name}${suffix(s.name)}`, checked: false });
  for (const a of inventory.agents) rows.push({ type: "agent", name: a.name, value: a.name, label: `[agent] ${a.name}${suffix(a.name)}`, checked: false });
  for (const p of inventory.plugins) rows.push({ type: "plugin", name: p.name, value: p.name, label: `[plugin] ${p.name}${suffix(p.name)}`, checked: false });
  if (inventory.missing.count > 0)
    rows.push({ type: "missing", name: MISSING_NAME, value: MISSING_NAME, label: `Clear ${inventory.missing.count} record(s) whose files are already gone`, checked: false });
  return rows;
}

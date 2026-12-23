#!/usr/bin/env node
// deploy/seed-provider-auth.mjs
//
// Provider credential seeding CLI (#677) — one node home for the writes that
// used to live in setup.sh shell heredocs:
//   resolve     preset → credential block (+ provider derivation fallback)
//   seed        merge-never-clobber write into ~/.local/share/opencode/auth.json
//   store       write the key into OpenCode's own credential store (#830),
//               auth.json kept as the bootstrap/fallback path
//   seed-codex  guarded TOML append of the Z.AI provider into ~/.codex/config.toml
//
// Zero external dependencies — Node built-ins only. Mirrors merge-packs.mjs
// conventions: ES module, async main(), camelCase arg parsing, exit codes
// 0 success / 1 bad args or IO.
//
// Secret hygiene: the key is read from the AUTH_KEY env var (never a CLI
// argument — argv is visible in `ps`), matching the #471 python heredoc it
// replaces.
//
// Usage:
//   node seed-provider-auth.mjs resolve \
//     --presets installer/provider-presets.json [--provider zai] \
//     [--models-map ~/.config/opencode/models.json] [--default-map installer/models.default.json]
//   node seed-provider-auth.mjs seed --auth-id zai [--file auth.json] [--dir dir]   # key via AUTH_KEY env
//   node seed-provider-auth.mjs store --auth-ids zai,zai-coding-plan [--check]      # key via AUTH_KEY env (#830)
//   node seed-provider-auth.mjs seed-codex [--config ~/.codex/config.toml]          # key NOT needed (env_key indirection)

import { readFile, writeFile, mkdir, appendFile, rename, chmod } from "node:fs/promises";
import { spawn } from "node:child_process";
import { randomBytes } from "node:crypto";
import { existsSync } from "node:fs";
import { homedir } from "node:os";
import { dirname, join } from "node:path";

// ─────────────────────────── arg parsing ────────────────────────────────
const camel = (s) => s.replace(/-([a-z])/g, (_, c) => c.toUpperCase());

function parseArgsCamel(argv) {
  const out = {};
  for (let i = 0; i < argv.length; i++) {
    if (!argv[i].startsWith("--")) continue;
    const key = camel(argv[i].slice(2));
    if (i + 1 < argv.length && !argv[i + 1].startsWith("--")) out[key] = argv[++i];
    else out[key] = true;
  }
  return out;
}

const readJsonMaybe = async (p) => {
  if (!p) return null;
  try {
    return JSON.parse(await readFile(p, "utf8"));
  } catch {
    return null;
  }
};

// ─────────────────────────── resolve ────────────────────────────────────
// Resolves the chosen provider (flag → models-map primary prefix → default
// map) and its credential block (preset name OR any auth_id match).
// Prints ONE JSON line: {"provider":"<name>","credential":{...}|null}
async function cmdResolve(opts) {
  let provider = opts.provider || "";
  if (!provider) {
    const map = (await readJsonMaybe(opts.modelsMap)) || (await readJsonMaybe(opts.defaultMap));
    const primary = map && (map.primary || (map.tiers && map.tiers.primary));
    if (primary) provider = String(primary).split("/")[0];
  }
  let credential = null;
  if (provider && opts.presets && existsSync(opts.presets)) {
    const pp = await readJsonMaybe(opts.presets);
    const presets = (pp && pp.presets) || pp || {};
    for (const [name, p] of Object.entries(presets)) {
      const c = p && p.credential;
      if (c && (p.primary || c.auth_ids) && (name === provider || (c.auth_ids || []).includes(provider))) {
        credential = c;
        break;
      }
    }
  }
  console.log(JSON.stringify({ provider, credential }));
}

// ─────────────────────────── seed ───────────────────────────────────────
// Merge-never-clobber auth.json write. A corrupt file is PARKED (.corrupt.bak),
// never silently replaced (#471 review). Output mode 0600 — API keys at rest.

// Read auth.json for an update, parking unparseable files (.corrupt.bak) so
// merge-never-clobber holds even for corrupt input (#471 review).
async function loadAuthMergeable(file) {
  let auth = {};
  try {
    const loaded = JSON.parse(await readFile(file, "utf8"));
    if (loaded && typeof loaded === "object" && !Array.isArray(loaded)) return loaded;
    throw new Error("auth.json is not an object");
  } catch (e) {
    if (e.code === "ENOENT") return auth; // fresh install — nothing to merge
    // Park the unparseable file loudly, start fresh.
    const backup = `${file}.corrupt.bak`;
    try {
      await rename(file, backup);
      console.error(`  warning: auth.json was unparseable — moved to ${backup}`);
    } catch {}
    return auth;
  }
}

// Merge-never-clobber write of {type:"api", key} for the given auth ids.
// 0600 at rest, even when the file pre-existed with looser perms.
async function writeAuthEntries(file, ids, key) {
  const auth = await loadAuthMergeable(file);
  for (const id of ids) auth[id] = { type: "api", key };
  await mkdir(dirname(file), { recursive: true });
  await writeFile(file, JSON.stringify(auth, null, 2) + "\n", { mode: 0o600 });
  try {
    await chmod(file, 0o600);
  } catch {}
}

async function cmdSeed(opts) {
  const authId = String(opts.authId || "").trim();
  const key = String(process.env.AUTH_KEY || "").trim();
  if (!authId || !key) {
    console.error("seed: --auth-id and AUTH_KEY env are required");
    process.exit(1);
  }
  const dir = opts.dir || join(process.env.XDG_DATA_HOME || join(homedir(), ".local", "share"), "opencode");
  const file = opts.file || join(dir, "auth.json");
  await writeAuthEntries(file, [authId], key);
  const auth = JSON.parse(await readFile(file, "utf8"));
  console.log("  auth.json providers: " + Object.keys(auth).sort().join(", "));
}

// ─────────────────────────── store ──────────────────────────────────────
// Store the provider key in OpenCode's OWN credential store (#830).
// auth.json alone broke on OpenCode v2: the file is read only while the
// database is being created, so on machines where OpenCode already ran the
// key never took effect — and later runs skipped the step because auth.json
// looked seeded. `store` talks to `opencode auth export/import/switch/logout
// --standalone` (verified against v2.6.5 with fake keys), one decision per
// auth id:
//
//   this key, active                 | log out stale setup-labelled     | unchanged
//                                    | leftovers                        |
//   active cred is setup's (label or | switch to this key when already  | replaced
//   legacy auth.json key)            | stored, else import + switch +   |
//                                    | logout of the old one            |
//   this key stored, user's choice   | leave it, print the switch       | inactive
//   active                           | command                          |
//   nothing active                   | import (+ switch when others     | added
//                                    | are stored)                      |
//   user's own credential active     | import nothing, print how to ADD | kept
//                                    | this key as another account      |
//
// "One setup stored" = the civiltekk-setup label, or a key equal to what
// auth.json held for that id before this run (how versions before #830
// stored it). OAuth credentials are never setup's.
//
// Review round 1: every result is classified from an `auth export` of the
// store AS IT IS after the steps ran. A failed or timed-out step never
// becomes a false "could not store … left untouched" when the store holds
// the key (that is replaced, with the logout command for whatever could not
// be removed), and an export that itself fails reports the state as
// unconfirmed (run setup again) instead of claiming anything. A run
// interrupted after the switch is cleaned up by the next one: inactive
// credentials with the civiltekk-setup label and a different key are logged
// out — never user-added credentials, never by matching auth.json.
//
// Support detection: `auth import --help` exits 0 naming the command on
// versions that have the auth CLI. A missing binary or an unknown command
// routes to the auth.json-only path (file-only); a timeout or a non-zero
// call on a version that HAS the command is a real failure — never a silent
// downgrade to file-only.
//
// Secret hygiene: the key rides the AUTH_KEY environment variable (never
// argv), is stripped from every child's environment, and the import payload
// (which contains it) travels on stdin — all new credentials in ONE import
// call. opencode output is collected but never echoed (it can embed the
// key). auth.json is still written (bootstrap for machines where OpenCode
// has not run yet) and stays the ONLY path when opencode is missing or
// predates auth import: result file-only.
const OC_TIMEOUT_MS = 60000;
const SETUP_LABEL = "civiltekk-setup";

// One `opencode` invocation, no shell. AUTH_KEY never reaches the child.
// stdout/stderr are collected for parsing only — callers must never print
// them (they can carry the key).
function runOc(args, input, timeoutMs) {
  const env = { ...process.env };
  delete env.AUTH_KEY;
  return new Promise((resolve) => {
    let settled = false;
    const settle = (r) => {
      if (!settled) {
        settled = true;
        resolve(r);
      }
    };
    let child;
    try {
      child = spawn("opencode", args, {
        env,
        timeout: timeoutMs,
        windowsHide: true,
        stdio: input === undefined ? ["ignore", "pipe", "pipe"] : ["pipe", "pipe", "pipe"],
      });
    } catch {
      settle({ missing: true, code: -1, stdout: "", stderr: "", timedOut: false });
      return;
    }
    let stdout = "";
    let stderr = "";
    child.stdout.on("data", (c) => { stdout += c; });
    child.stderr.on("data", (c) => { stderr += c; });
    // Only a missing binary is "missing"; every other spawn error — and the
    // timeout kill, which surfaces via close — is a failure, never a
    // file-only downgrade.
    child.on("error", (e) =>
      settle({ missing: !!(e && e.code === "ENOENT"), code: -1, stdout, stderr, timedOut: false }));
    child.on("close", (code, signal) =>
      settle({
        missing: false,
        code: code === null ? -1 : code,
        stdout,
        stderr,
        timedOut: signal === "SIGTERM",
      }));
    if (input !== undefined) {
      child.stdin.on("error", () => {}); // EPIPE when the child exits early — reported via exit code
      child.stdin.end(input);
    }
  });
}

// Support probe for the auth CLI: `auth import --help` exits 0 naming the
// command on versions that have it; older builds and missing binaries fail.
// "absent" routes to the auth.json-only path; anything else keeps failures
// honest (a probe timeout is "broken", not "absent").
async function probeAuthCli(timeoutMs) {
  const r = await runOc(["auth", "import", "--help"], undefined, timeoutMs);
  if (r.missing) return "absent";
  if (r.timedOut) return "broken";
  if (r.code === 0 && /(^|\s)import(\s|$)/.test(r.stdout)) return "supported";
  return "absent"; // command unknown → an opencode without the auth CLI
}

// One `auth export --standalone`. Returns the credential array ([] also
// covers empty output — the verified empty-store shape), or null when the
// store cannot be read right now (the caller then classifies honestly
// instead of guessing).
async function exportStore(timeoutMs) {
  const r = await runOc(["auth", "export", "--standalone"], undefined, timeoutMs);
  if (r.missing || r.timedOut || r.code !== 0) return null;
  const raw = r.stdout.trim();
  if (raw === "") return [];
  try {
    const parsed = JSON.parse(raw);
    if (Array.isArray(parsed)) return parsed;
  } catch {}
  return null;
}

const credKey = (c) =>
  c && c.value && c.value.type === "key" && typeof c.value.key === "string" ? c.value.key : null;

// "One setup stored" — see the table above.
const isOurs = (c, legacyKey) =>
  !!c && (c.label === SETUP_LABEL || (legacyKey && credKey(c) === legacyKey));

const newCred = (integration, key) => ({
  id: `cred_${randomBytes(6).toString("hex")}`,
  integrationID: integration,
  label: SETUP_LABEL,
  active: true, // honoured only for an integration's first credential
  value: { type: "key", key },
});

// Classify one id's result from the store AS IT IS (review round 1): the
// claim only counts when the export confirms it, and a failed step
// describes what really happened instead of a blanket "left untouched".
function classifyResult(p, verified, key) {
  if (p.result === "kept") return p; // no changes made — nothing to confirm
  if (verified === null) {
    return {
      id: p.id,
      result: "failed",
      note: "the stored credential state could not be confirmed (opencode did not answer) - run setup again to verify",
    };
  }
  const mine = verified.filter((c) => c && c.integrationID === p.id && credKey(c) === key);
  const activeMine = mine.some((c) => c.active === true);
  const stillThere = (credId) => verified.some((c) => c && c.integrationID === p.id && c.id === credId);
  const out = { id: p.id, result: p.result };
  if (p.switch) out.switch = p.switch;
  if (p.hint) out.hint = p.hint;

  if (p.result === "inactive") {
    return mine.length > 0 ? out : { id: p.id, result: "failed" };
  }
  if (!activeMine) {
    if (mine.length > 0) {
      // The key landed but could not be selected — hand over the command.
      return {
        id: p.id,
        result: "failed",
        note: `the key was imported for this provider but not activated - activate with: opencode auth switch ${p.id} ${mine[0].id}`,
      };
    }
    // Confirmed absent: nothing of ours is in the store.
    return { id: p.id, result: "failed" };
  }
  // The wanted key IS active — the claim holds; note whatever a failed step
  // left behind instead of pretending the store is clean.
  const notes = [];
  if (p.logoutId && stillThere(p.logoutId)) {
    notes.push(`the previous setup credential could not be logged out - remove it with: opencode auth logout ${p.id} ${p.logoutId}`);
  }
  if (p.leftovers) {
    const remaining = p.leftovers.filter(stillThere);
    if (remaining.length > 0) {
      notes.push(`stale setup credentials remain - remove with: ${remaining.map((c) => `opencode auth logout ${p.id} ${c}`).join("; ")}`);
    }
  }
  if (notes.length > 0) out.note = notes.join("; ");
  return out;
}

async function cmdStore(opts) {
  try {
    const ids = String(opts.authIds || "").split(",").map((s) => s.trim()).filter(Boolean);
    const check = opts.check === true;
    const key = String(process.env.AUTH_KEY || "").trim();
    if (ids.length === 0 || (!check && !key)) {
      console.error("store: --auth-ids (csv) is required; AUTH_KEY env is required without --check");
      process.exit(1);
    }
    // Per-call limit; the option exists for tests (default 60 s).
    const timeoutMs = Number(opts.timeoutMs) > 0 ? Number(opts.timeoutMs) : OC_TIMEOUT_MS;
    const dir = opts.dir || join(process.env.XDG_DATA_HOME || join(homedir(), ".local", "share"), "opencode");
    const file = opts.file || join(dir, "auth.json");
    const supported = await probeAuthCli(timeoutMs);

    // Legacy keys are read BEFORE anything is written: they mark the
    // credentials earlier versions seeded (see the "one setup stored" rule).
    const priorAuth = (await readJsonMaybe(file)) || {};
    const legacyKey = (id) => {
      const v = priorAuth[id];
      return v && typeof v.key === "string" ? v.key : null;
    };

    // --check: which ids does OpenCode's store already hold? setup.sh's
    // already-seeded shortcut asks the store, not auth.json (#830).
    // `readable` tells an unsupported opencode (opencode:false — the
    // file-only world) apart from a supported one whose store cannot be
    // read right now (readable:false — no shortcut claims from a failed
    // read).
    if (check) {
      const creds = supported === "supported" ? await exportStore(timeoutMs) : null;
      console.log(JSON.stringify({
        opencode: supported !== "absent",
        readable: creds !== null,
        ids: ids.map((id) => ({
          id,
          stored: creds !== null && creds.some((c) => c && c.integrationID === id),
        })),
      }));
      return;
    }

    if (supported === "absent") {
      // opencode missing or predates the auth CLI: auth.json stays the only
      // path — the key applies when OpenCode first starts.
      await writeAuthEntries(file, ids, key);
      console.log(JSON.stringify({ ids: ids.map((id) => ({ id, result: "file-only" })) }));
      return;
    }

    const before = await exportStore(timeoutMs);
    if (before === null) {
      // A supported version whose store cannot be read: change nothing
      // rather than act on a blind guess.
      console.log(JSON.stringify({
        ids: ids.map((id) => ({
          id,
          result: "failed",
          note: "the stored credential state could not be confirmed (opencode did not answer) - run setup again to verify",
        })),
      }));
      return;
    }

    // Decide per id (see the table above).
    const plans = [];
    for (const id of ids) {
      const stored = before.filter((c) => c && c.integrationID === id);
      const legacy = legacyKey(id);
      const active = stored.find((c) => c.active === true);
      const withKey = stored.find((c) => credKey(c) === key);
      if (active && credKey(active) === key) {
        // Wanted key already active — clean up stale setup-labelled
        // leftovers (a run interrupted after the switch), never user-added
        // credentials and never via auth.json matching.
        const leftovers = stored
          .filter((c) => c.active !== true && c.label === SETUP_LABEL && credKey(c) !== key)
          .map((c) => c.id);
        plans.push({ id, result: "unchanged", leftovers });
      } else if (active && isOurs(active, legacy)) {
        // The active slot is setup's — manage it fully. A stored credential
        // with this key (a run interrupted between import and switch) is
        // reused instead of imported again.
        if (withKey) {
          plans.push({ id, result: "replaced", switchTo: withKey.id, logoutId: active.id });
        } else {
          const entry = newCred(id, key);
          plans.push({ id, entry, switchTo: entry.id, logoutId: active.id, result: "replaced" });
        }
      } else if (withKey) {
        // The key is stored but the user selected something else — leave
        // their choice alone and print the switch command.
        plans.push({ id, result: "inactive", switch: `opencode auth switch ${id} ${withKey.id}` });
      } else if (!active) {
        const entry = newCred(id, key);
        plans.push({ id, entry, switchTo: stored.length > 0 ? entry.id : null, result: "added" });
      } else {
        // The user's own credential is active — never deselect it, never
        // suggest logging it out; tell them how to ADD this key instead.
        plans.push({
          id,
          result: "kept",
          hint: `opencode auth login ${id}, then choose this key's account with: opencode auth switch ${id}`,
        });
      }
    }

    // Act — ONE import carries every new credential; switches and logouts
    // are per credential. A failed or timed-out step is remembered and the
    // classification below describes the store as it really is.
    const stepFailed = {};
    const imports = plans.filter((p) => p.entry);
    if (imports.length > 0) {
      const imp = await runOc(
        ["auth", "import", "--standalone"],
        JSON.stringify(imports.map((p) => p.entry)),
        timeoutMs
      );
      if (imp.missing || imp.timedOut || imp.code !== 0) {
        for (const p of imports) stepFailed[p.id] = true;
      }
    }
    for (const p of plans) {
      if (!p.switchTo || stepFailed[p.id]) continue;
      const sw = await runOc(["auth", "switch", p.id, p.switchTo, "--standalone"], undefined, timeoutMs);
      if (sw.missing || sw.timedOut || sw.code !== 0) stepFailed[p.id] = true;
    }

    // Logouts run only when an export shows the store reachable — and the
    // replaced old credential only after it shows the NEW key active.
    const logoutPlans = plans.filter(
      (p) => !stepFailed[p.id] && ((p.logoutId && p.switchTo) || (p.leftovers && p.leftovers.length > 0))
    );
    if (logoutPlans.length > 0) {
      const reachable = await exportStore(timeoutMs);
      for (const p of logoutPlans) {
        if (reachable === null) {
          stepFailed[p.id] = true;
          continue;
        }
        const targets = [];
        if (p.logoutId) {
          const newActive = reachable.some(
            (c) => c && c.integrationID === p.id && c.id === p.switchTo && c.active === true
          );
          // Log out the old setup credential only on confirmation.
          if (newActive) targets.push(p.logoutId);
          else stepFailed[p.id] = true;
        }
        for (const leftoverId of p.leftovers || []) targets.push(leftoverId);
        for (const credId of targets) {
          const lo = await runOc(["auth", "logout", p.id, credId, "--standalone"], undefined, timeoutMs);
          if (lo.missing || lo.timedOut || lo.code !== 0) stepFailed[p.id] = true;
        }
      }
    }

    // After the changes, export once more and classify EVERYTHING from the
    // store as it is: confirmed claims count, failures describe what
    // actually happened, an unanswered store stays unconfirmed.
    const verified = await exportStore(timeoutMs);
    const finalOut = plans.map((p) => classifyResult(p, verified, key));

    // auth.json stays written for ids whose key is effective in the store
    // (bootstrap for machines where OpenCode has not run yet); kept and
    // failed ids leave both the store and the file untouched.
    const effective = finalOut
      .filter((o) => o.result === "added" || o.result === "replaced" || o.result === "unchanged" || o.result === "inactive")
      .map((o) => o.id);
    if (effective.length > 0) {
      await writeAuthEntries(file, effective, key);
    }

    console.log(JSON.stringify({ ids: finalOut }));
  } catch {
    // Never let a raw error out: execFile/spawn errors embed child output
    // and command lines, which can carry the key.
    console.error("store: internal error (details suppressed: they can carry the key)");
    process.exit(1);
  }
}

// ─────────────────────────── seed-codex ─────────────────────────────────
// Guarded append of the Z.AI provider block — never rewrites user content,
// never sets the global default model (activation is opt-in via
// `codex --profile zai`). Appending a table that already exists is a TOML
// parse error, so BOTH section shapes skip with a note instead of corrupting
// the file.
const CODEX_BLOCK = `
# --- Z.AI provider (added by opencode setup, #573) ---
# codex supports wire_api = "responses" only, so base_url points at Z.AI's
# OpenAI Responses endpoint. Source of truth for the endpoint (verified
# 2026-09-26): Z.AI devpack docs "Coding Endpoint" table lists
#   Protocol "OpenAI Responses" -> base https://api.z.ai/api/v1
# (https://docs.z.ai/devpack/tool/others). NOT the PAAS chat-completions
# base pi uses (api/paas/v4 speaks openai-completions, not Responses).
# If Z.AI revises this, update here + tests + README together.
# env_key names the env var codex reads per invocation - the key itself is
# never stored in this file.
[model_providers.zai]
name = "Z.AI"
base_url = "https://api.z.ai/api/v1"
env_key = "ZAI_API_KEY"

# Opt-in activation: \`codex --profile zai\` (global default model untouched).
[profiles.zai]
model_provider = "zai"
model = "glm-5.3"
`;

async function cmdSeedCodex(opts) {
  const file = opts.config || join(homedir(), ".codex", "config.toml");
  let current = "";
  try {
    current = await readFile(file, "utf8");
  } catch (e) {
    if (e.code !== "ENOENT") {
      console.error(`seed-codex: cannot read ${file}: ${e.message}`);
      process.exit(1);
    }
  }
  if (/^\[model_providers\.zai\]/m.test(current) || /^model_providers\.zai\./m.test(current)) {
    console.log(`codex config already defines [model_providers.zai] - leaving ${file} untouched`);
    return;
  }
  if (/^\[profiles\.zai\]/m.test(current) || /^profiles\.zai\./m.test(current)) {
    console.log(`codex config already defines [profiles.zai] - leaving ${file} untouched`);
    return;
  }
  await mkdir(join(file, ".."), { recursive: true });
  await appendFile(file, CODEX_BLOCK);
  console.log(`codex: zai provider appended to ${file} (activate: codex --profile zai)`);
}

// ─────────────────────────── dispatch ───────────────────────────────────
async function main() {
  const cmd = process.argv[2];
  const opts = parseArgsCamel(process.argv.slice(3));
  switch (cmd) {
    case "resolve": return cmdResolve(opts);
    case "seed": return cmdSeed(opts);
    case "store": return cmdStore(opts);
    case "seed-codex": return cmdSeedCodex(opts);
    default:
      console.error("usage: seed-provider-auth.mjs <resolve|seed|store|seed-codex> [opts]");
      process.exit(2);
  }
}

main().catch((e) => {
  console.error(`seed-provider-auth error: ${e && e.message ? e.message : e}`);
  process.exit(1);
});

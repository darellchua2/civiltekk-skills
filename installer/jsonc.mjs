// installer/jsonc.mjs
//
// One tolerant JSONC reader for everything that reads a USER-owned config
// (#823 round 1): a .jsonc — and a commented opencode.json — normally carries
// // and /* */ comments and trailing commas, and strings routinely hold URLs
// ("https://x") that a naive `//`-stripper would eat. setup.sh (via
// extract-models.mjs) and resolve-models.mjs both read through this module so
// the parser exists in exactly one place.
//
// Zero external dependencies - Node built-ins only.

// Remove // and /* */ comments and trailing commas from JSONC text without
// touching string contents. Everything else is preserved byte-for-byte, so
// `stripJsonc(t) !== t` is a reliable "this text carries JSONC syntax" test.
export function stripJsonc(txt) {
  let out = "";
  let i = 0;
  const n = txt.length;
  let inStr = false;
  while (i < n) {
    const c = txt[i];
    if (inStr) {
      out += c;
      if (c === "\\") {
        // escaped char (\" \\ \n \u2026) — copy it and its escape verbatim
        if (i + 1 < n) { out += txt[i + 1]; i += 2; continue; }
        i += 1;
        continue;
      }
      if (c === '"') inStr = false;
      i += 1;
      continue;
    }
    if (c === '"') { inStr = true; out += c; i += 1; continue; }
    if (c === "/" && txt[i + 1] === "/") {
      while (i < n && txt[i] !== "\n") i += 1; // keep the newline itself
      continue;
    }
    if (c === "/" && txt[i + 1] === "*") {
      i += 2;
      while (i < n && !(txt[i] === "*" && txt[i + 1] === "/")) i += 1;
      i += 2; // skip the closing */
      continue;
    }
    if (c === ",") {
      // trailing comma: dropped only when the next non-whitespace is } or ]
      let j = i + 1;
      while (j < n && (txt[j] === " " || txt[j] === "\t" || txt[j] === "\r" || txt[j] === "\n")) j += 1;
      if (j < n && (txt[j] === "}" || txt[j] === "]")) { i += 1; continue; }
    }
    out += c;
    i += 1;
  }
  return out;
}

// The repo's own data files document themselves with "$comment" FIELDS (valid
// JSON, so stripJsonc keeps them); the resolver has always dropped those lines
// at read time, and that behavior is preserved here.
function stripCommentFields(txt) {
  return txt.replace(/^[ \t]*"\$comment"[ \t]*:.*$(\r?\n)?/gm, "");
}

// Parse JSONC text. Throws on input that is not JSON even after comment
// removal — callers decide whether that is fatal.
export function parseJsonc(txt) {
  return JSON.parse(stripCommentFields(stripJsonc(txt)));
}

// The model slots of a config, raw values (string or {providerID, model,
// variant} object form). One definition shared by the capture runner
// (extract-models.mjs) and the resolver's per-slot precedence.
export function modelSlots(cfg) {
  const out = {};
  if (!cfg || typeof cfg !== "object" || Array.isArray(cfg)) return out;
  if (cfg.model !== undefined && cfg.model !== null && cfg.model !== "") out.model = cfg.model;
  const agents = (cfg.agents && typeof cfg.agents === "object") ? cfg.agents : {};
  for (const slot of ["explore", "general"]) {
    const a = agents[slot];
    if (a && typeof a === "object" && !Array.isArray(a) && a.model !== undefined && a.model !== null && a.model !== "")
      out[slot] = a.model;
  }
  return out;
}

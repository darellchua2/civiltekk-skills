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

// One JSON string, or one comment, or one trailing comma. Strings are matched
// first so their contents are never touched.
const COMMENTS = /"(?:\\[^]|[^"\\])*"|\/\/[^\n]*|\/\*[^]*?\*\//g;
const TRAILING_COMMAS = /"(?:\\[^]|[^"\\])*"|,(?=\s*[}\]])/g;
const keepStrings = (m) => (m[0] === '"' ? m : "");

// Remove // and /* */ comments and trailing commas from JSONC text without
// touching string contents. Comments go first: a comma may be separated from
// its closing bracket by a comment (`"a": 1, // note`). Everything else is
// preserved, so `stripJsonc(t) !== t` means "this text carries JSONC syntax".
export function stripJsonc(txt) {
  return txt.replace(COMMENTS, keepStrings).replace(TRAILING_COMMAS, keepStrings);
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
  return JSON.parse(stripCommentFields(stripJsonc(txt.replace(/^\uFEFF/, ""))));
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

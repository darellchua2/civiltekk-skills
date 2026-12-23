#!/usr/bin/env node
// installer/extract-models.mjs
//
// Capture the model slots of a config file into a JSON file (#823). setup.sh's
// capture_old_models calls this before the stock copy replaces the live
// config; resolve-models.mjs consumes the capture via --keep-models-from.
// Reading goes through installer/jsonc.mjs, so comments and trailing commas —
// the normal shape of a user's opencode.jsonc — are tolerated, and a URL
// inside a string survives. Exit 1 without writing anything when the file
// cannot be parsed at all: the caller warns and never guesses.
//
// Usage: node extract-models.mjs <config-file> <capture-file>

import { readFileSync, writeFileSync } from "node:fs";
import { parseJsonc, modelSlots } from "./jsonc.mjs";

const [src, dst] = process.argv.slice(2);
if (!src || !dst) {
  console.error("usage: extract-models.mjs <config-file> <capture-file>");
  process.exit(2);
}
let cfg;
try {
  cfg = parseJsonc(readFileSync(src, "utf8"));
} catch {
  process.exit(1);
}
try {
  writeFileSync(dst, JSON.stringify(modelSlots(cfg), null, 2) + "\n", "utf8");
} catch (e) {
  console.error(`cannot write ${dst}: ${e.message}`);
  process.exit(1);
}

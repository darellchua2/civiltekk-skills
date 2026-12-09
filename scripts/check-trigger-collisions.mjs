#!/usr/bin/env node
// Trigger-collision guard: no two skills may claim the same trigger phrase.
// Modes (case-insensitive): (a) `Triggers:`-line phrases; (b) first sentence
// of the description (exact match after whitespace normalization).
// Usage: node scripts/check-trigger-collisions.mjs <skills-dir> [more...]
// Exit 0 = clean, 1 = collisions found (offenders printed).
// ponytail: no fuzzy/noun-stem matching — exact comparisons only; a
// leading-n-words mode was rejected (flags the folding family's shared
// opener, which is house style). Add it with an exclusion list if a third
// collision class ever appears.
import fs from "node:fs";
import path from "node:path";

function descriptionsOf(dir) {
  const out = [];
  if (!fs.existsSync(dir)) return out;
  for (const s of fs.readdirSync(dir).sort()) {
    const p = path.join(dir, s, "SKILL.md");
    if (!fs.existsSync(p)) continue;
    const t = fs.readFileSync(p, "utf8");
    const m = t.match(/^description:\s*>-?\s*\n((?:[ \t]+.*\n?)+)/m);
    if (!m) continue;
    out.push({ skill: s, desc: m[1].replace(/^[ \t]+/gm, "").trim().replace(/\s+/g, " ") });
  }
  return out;
}

function firstSentence(d) {
  const s = d.split(/(?<=[.!?])\s/)[0];
  return (s || d).toLowerCase();
}

function main() {
  const dirs = process.argv.slice(2);
  if (!dirs.length) {
    console.error("usage: check-trigger-collisions.mjs <skills-dir> [more...]");
    process.exit(2);
  }
  const triggers = new Map();
  const sentences = new Map();
  const collisions = [];
  for (const dir of dirs) {
    for (const { skill, desc } of descriptionsOf(dir)) {
      const tm = desc.match(/Triggers?:\s*([^.]*?)\.?\s*(?:Not for:|$)/i);
      if (tm) {
        for (const raw of tm[1].split(",")) {
          const phrase = raw.trim().toLowerCase();
          if (!phrase) continue;
          if (triggers.has(phrase)) {
            collisions.push(`trigger "${phrase}": ${triggers.get(phrase)} vs ${skill}`);
          } else {
            triggers.set(phrase, skill);
          }
        }
      }
      const sent = firstSentence(desc);
      if (sentences.has(sent)) {
        collisions.push(`first sentence "${sent.slice(0, 80)}": ${sentences.get(sent)} vs ${skill}`);
      } else {
        sentences.set(sent, skill);
      }
    }
  }
  if (collisions.length) {
    for (const c of collisions) console.error("TRIGGER COLLISION: " + c);
    process.exit(1);
  }
  console.log(`trigger-collision guard: clean (${sentences.size} descriptions checked)`);
}

main();

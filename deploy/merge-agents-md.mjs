#!/usr/bin/env node
// Merge helper for the user-level AGENTS.md (#794). setup.sh installs
// deploy/.AGENTS.md into ~/.config/opencode/AGENTS.md wrapped in
// <!-- civiltekk:begin/end --> markers; everything outside the markers
// belongs to the user and is never rewritten. Dependency-free: the deployed
// tree has no node_modules to rely on.
//
// Usage: node merge-agents-md.mjs --shipped <file> --installed <file> [--write]
//
// Without --write nothing is written. Stdout is always one JSON object:
//   { "state": "missing" | "current" | "stale" | "unmarked" | "invalid",
//     "kept": [headings], "replaced": [headings], "keptOther": bool }
// kept/replaced name section headings and are only filled for unmarked
// migrations; keptOther marks kept user text without a heading.
//
// Exit codes: 0 ok, 2 usage/IO/encoding error (nothing is written — an
// unreadable, non-UTF-8 or dangling-symlink installed file is never
// replaced), 3 invalid markers (lone, duplicate or reversed — refuses to
// write). Writes go through a temp file in the target directory followed by
// a rename, preserving the existing file mode and writing through symlinks.

import { lstatSync, mkdirSync, readFileSync, realpathSync, renameSync, statSync, unlinkSync, writeFileSync } from "node:fs";
import { basename, dirname, join } from "node:path";

const BEGIN = "<!-- civiltekk:begin -->";
const END = "<!-- civiltekk:end -->";

// Every `## ` heading git history shows for the shipped file
// (`git log -p -- deploy/.AGENTS.md | grep -E '^\+## '`), incl. all eras
// before #814 slimmed it. An unmarked installed file with one of these
// sections is treated as shipped; anything else is the user's and is kept.
const PREVIOUSLY_SHIPPED_HEADINGS = [
    "Branch Workflow Setup Signal",
    "Branch Workflow Signal",
    "Built-in Tool Preferences",
    "CodeGraph",
    "Commit Conventions",
    "Commits",
    "Delegation",
    "Human-Readable Replies",
    "MCP Routing",
    "MCP Tool Routing",
    "Memory",
    "Memory Hygiene",
    "Proactive LSP Recommendation (review agents)",
    "Project-Scoped Install (`opencode-init`)",
    "Question Tool Payloads",
    "Rationale",
    "Secret Hygiene (advisory layer over vibeguard)",
    "Secret Hygiene (vibeguard advisory layer)",
    "Skill & Agent Installation",
    "Skill Allowlist",
    "Skill Permission Allowlist",
    "Subagent Chaining",
    "Subagent Routing Preferences",
    "Subagents Ask, They Do Not Guess",
    "Task Delegation Order",
    "Verification & Quality Gates",
    "Verification Gates",
    "opencode-init (per-project subset)",
    "opencode-setup (full redeploy)",
];

// The only `# ` heading history shows besides the shipped `# Working Rules`
// (`git log -p -- deploy/.AGENTS.md | grep -E '^\+# '`). After the first
// `## ` boundary an H1 also starts a section, and this one is previously
// shipped; any other H1 belongs to the user.
const PREVIOUSLY_SHIPPED_H1S = ["OpenCode Configuration"];

// Hard IO/validation failure: nothing is written, exit 2.
function fail(message) {
    process.stderr.write(`merge-agents-md: ${message}\n`);
    process.exit(2);
}

// One entry per line, keeping the terminator: text excludes it, start is the
// line's byte offset in the source string, eol is "\n", "\r\n" or "" (EOF).
function scanLines(text) {
    const lines = [];
    let start = 0;
    while (start < text.length) {
        const nl = text.indexOf("\n", start);
        if (nl === -1) {
            lines.push({ text: text.slice(start), start, eol: "" });
            break;
        }
        let end = nl;
        let eol = "\n";
        if (end > start && text[end - 1] === "\r") {
            end -= 1;
            eol = "\r\n";
        }
        lines.push({ text: text.slice(start, end), start, eol });
        start = nl + 1;
    }
    return lines;
}

function findMarkers(text) {
    let beginAt = -1;
    let beginEol = "";
    let endAt = -1;
    let endAfter = -1;
    let begins = 0;
    let ends = 0;
    for (const line of scanLines(text)) {
        const t = line.text.trim();
        if (t === BEGIN) {
            begins += 1;
            if (beginAt === -1) {
                beginAt = line.start;
                beginEol = line.eol;
            }
        } else if (t === END) {
            ends += 1;
            if (endAt === -1) {
                endAt = line.start;
                endAfter = line.start + line.text.length + line.eol.length;
            }
        }
    }
    return { beginAt, beginEol, endAt, endAfter, begins, ends };
}

// A fence line: 3+ backticks or tildes, up to three spaces of indent
// (CommonMark). rest is what follows the marker — empty/whitespace-only on a
// closing fence, the info string on an opening one.
function matchFence(text) {
    const m = text.match(/^ {0,3}(`{3,}|~{3,})(.*)$/);
    if (!m) return null;
    return { char: m[1][0], length: m[1].length, rest: m[2] };
}

// Split at top-level section boundaries, ignoring everything inside ``` / ~~~
// code fences. A fence closes only on the same character, at least as long,
// with nothing but whitespace after it — so a ``` inside a ~~~ fence (or
// inside a longer ```` fence) is content, not a toggle. Boundaries are
// line-start `## ` headings, and — once the first `## ` boundary has been
// seen — `# ` headings too, so a user's H1 is never swallowed as part of a
// replaced shipped section. head is everything before the first boundary;
// each section spans its heading line up to (not including) the next
// boundary, so kept sections carry their bytes verbatim.
function splitSections(text) {
    const boundaries = [];
    let inFence = false;
    let fence = null;
    let seenH2 = false;
    for (const line of scanLines(text)) {
        const spec = matchFence(line.text);
        if (spec) {
            if (inFence) {
                if (spec.char === fence.char && spec.length >= fence.length && spec.rest.trim() === "") {
                    inFence = false;
                    fence = null;
                }
            } else {
                inFence = true;
                fence = { char: spec.char, length: spec.length };
            }
            continue;
        }
        if (inFence) continue;
        if (/^## /.test(line.text)) {
            seenH2 = true;
            boundaries.push({ start: line.start, level: 2 });
        } else if (seenH2 && /^# /.test(line.text)) {
            boundaries.push({ start: line.start, level: 1 });
        }
    }
    const head = boundaries.length ? text.slice(0, boundaries[0].start) : text;
    const sections = boundaries.map((b, i) => {
        const stop = i + 1 < boundaries.length ? boundaries[i + 1].start : text.length;
        return { level: b.level, body: text.slice(b.start, stop) };
    });
    return { head, sections };
}

// Returns the raw remainder of head after an EOL-insensitive shipped prefix
// (CRLF-installed copies), or null when head does not start with shipped.
function remainderAfterShippedPrefix(head, shipped) {
    let j = 0;
    for (let k = 0; k < shipped.length; k++) {
        const c = shipped[k];
        if (c === "\n") {
            if (head[j] === "\r" && head[j + 1] === "\n") j += 2;
            else if (head[j] === "\n") j += 1;
            else return null;
        } else if (head[j] !== c) {
            return null;
        } else {
            j += 1;
        }
    }
    return head.slice(j);
}

// Classify an unmarked file: shipped sections (and a head that is the
// shipped content) are replaced; unknown means the user's — when unsure,
// keep. tail is the verbatim user text that follows the end marker;
// keptOther marks kept text without a heading (head remainders).
function migrateUnmarked(text, shipped) {
    const kept = [];
    const replaced = [];
    let keptOther = false;
    let tail = "";
    if (text === shipped) return { kept, replaced, keptOther, tail };
    const { head, sections } = splitSections(text);
    if (head !== "") {
        let remainder = null;
        if (head === shipped) {
            remainder = "";
        } else {
            const headTrim = head.replace(/[\r\n]+$/, "");
            const shippedTrim = shipped.replace(/[\r\n]+$/, "");
            if (headTrim === shippedTrim) {
                // Shipped content plus the separator blank line(s).
                remainder = "";
            } else {
                remainder = remainderAfterShippedPrefix(head, shipped);
            }
        }
        if (remainder === null) {
            tail += head;
            keptOther = true;
        } else if (remainder.length > 0) {
            tail += remainder;
            keptOther = true;
        }
    }
    for (const section of sections) {
        const heading = section.body.split("\n", 1)[0].replace(/^#+ +/, "").trim();
        const shippedList = section.level === 1 ? PREVIOUSLY_SHIPPED_H1S : PREVIOUSLY_SHIPPED_HEADINGS;
        if (shippedList.includes(heading)) {
            replaced.push(heading);
        } else {
            kept.push(heading);
            tail += section.body;
        }
    }
    return { kept, replaced, keptOther, tail };
}

function usage() {
    process.stderr.write("usage: node merge-agents-md.mjs --shipped <file> --installed <file> [--write]\n");
    process.exit(2);
}

function parseArgs(argv) {
    const opts = { shipped: null, installed: null, write: false };
    for (let i = 0; i < argv.length; i++) {
        const arg = argv[i];
        if (arg === "--write") {
            opts.write = true;
        } else if (arg === "--shipped" || arg === "--installed") {
            const value = argv[++i];
            if (value === undefined) usage();
            opts[arg === "--shipped" ? "shipped" : "installed"] = value;
        } else {
            usage();
        }
    }
    if (!opts.shipped || !opts.installed) usage();
    return opts;
}

// Write through a temp file in the target directory + rename, preserving the
// existing file mode (0o644 for a fresh install, umask permitting). The
// target is resolved through symlinks first so a symlinked AGENTS.md
// (dotfiles users) survives and the file it points at is updated.
function writeInstalled(installedPath, content) {
    let target = installedPath;
    try {
        target = realpathSync(installedPath);
    } catch {
        // Absent target (missing state) — nothing to resolve.
    }
    const dir = dirname(target);
    let mode = 0o644;
    try {
        mode = statSync(target).mode & 0o777;
    } catch {
        // Absent target — keep the default mode.
    }
    mkdirSync(dir, { recursive: true });
    const tmp = join(dir, `.${basename(target)}.merge-tmp-${process.pid}-${Date.now()}`);
    writeFileSync(tmp, content, { mode });
    try {
        renameSync(tmp, target);
    } catch (err) {
        try {
            unlinkSync(tmp);
        } catch {
            // Original failure is the one to report.
        }
        throw err;
    }
}

const opts = parseArgs(process.argv.slice(2));

let shipped;
try {
    shipped = readFileSync(opts.shipped, "utf8");
} catch (err) {
    fail(`cannot read shipped file: ${err.message}`);
}

// Only a genuinely absent file means "missing". A dangling symlink or any
// other read error is an existing-but-unreadable file: refuse rather than
// replace something through the rename.
let installedStat = null;
try {
    installedStat = lstatSync(opts.installed);
} catch (err) {
    if (err.code !== "ENOENT") fail(`cannot inspect installed file: ${err.message}`);
}

let text = null;
if (installedStat !== null) {
    let buf;
    try {
        buf = readFileSync(opts.installed);
    } catch (err) {
        fail(`cannot read installed file: ${err.message}`);
    }
    if (!Buffer.from(buf.toString("utf8"), "utf8").equals(buf)) {
        // A decode/encode round-trip that does not reproduce the bytes would
        // silently alter the file — refuse instead.
        fail("installed file is not valid UTF-8 — refusing to rewrite it");
    }
    text = buf.toString("utf8");
}

let state;
let kept = [];
let replaced = [];
let keptOther = false;
let pending = null; // what --write would put on disk
if (text === null) {
    state = "missing";
    pending = `${BEGIN}\n${shipped}${END}\n`;
} else {
    const markers = findMarkers(text);
    if (markers.begins === 0 && markers.ends === 0) {
        state = "unmarked";
        const migration = migrateUnmarked(text, shipped);
        pending = `${BEGIN}\n${shipped}${END}\n${migration.tail}`;
        kept = migration.kept;
        replaced = migration.replaced;
        keptOther = migration.keptOther;
    } else if (markers.begins === 1 && markers.ends === 1 && markers.beginAt < markers.endAt) {
        const inner = text.slice(markers.beginAt + BEGIN.length + markers.beginEol.length, markers.endAt);
        if (inner === shipped) {
            state = "current";
        } else {
            state = "stale";
            // Replace the inner bytes only; everything outside stays.
            pending = text.slice(0, markers.beginAt) + `${BEGIN}\n${shipped}${END}\n` + text.slice(markers.endAfter);
        }
    } else {
        state = "invalid";
    }
}

process.stdout.write(`${JSON.stringify({ state, kept, replaced, keptOther })}\n`);

if (opts.write && pending !== null) {
    writeInstalled(opts.installed, pending);
}
if (state === "invalid") {
    process.exit(3);
}

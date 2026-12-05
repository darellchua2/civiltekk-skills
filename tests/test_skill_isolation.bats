#!/usr/bin/env bats

# Skill isolation guard (#437, PLANS/PLAN-437.md).
# Enforces the AGENTS.md §Skill Isolation Contract:
#   1. no reference to the deleted shared skills/_common package remains
#   2. no skill computes a filesystem path escaping its own directory
#      (parent-chain _common resolution, ../_common hops)
#   3. cross-skill path references are banned except the declared handoffs
#      (uniform owner->targets shape; source of truth for the
#      dependency-map.json requiresSkills entries)
#   4. (retired #680 — the pptx vendored trees merged into one
#      office-document-router-skill/scripts/_common; nothing left to compare)

# Declared cross-skill dependencies (uniform owner->targets guard pairs).
# #597: the inline plan executor routes its delegate matrix to the four
# inline worker skills (HANDOFF1). #635: the inline code-review wrapper
# loads the reviewer baseline + language checklists at runtime (HANDOFF2).
# #650: the architecture-review-skill decision-tree reviewer loads the
# reviewer baseline (HANDOFF3). #641: the inline requirements wrapper loads
# grilling + the specs skill (HANDOFF4). #752: the worktree pipeline aborts
# without its plan executor, inline code review and PR workflow skills
# (HANDOFF5 — its architecture review is a soft route, not an edge). (The #437
# pptx and #602 autoresearch pairs retired by consolidation — #680 and #688.)
# Every HANDOFF<n>_OWNER/HANDOFF<n>_TARGETS pair below is consumed by
# derivation: the sibling-paths test reads this var block, and so does the
# map==guard pin in tests/test_requires_skills.bats (#752). A pair declared
# here is wired into both guards with no positional argument to renumber.
# Any other edge must be declared the same way or duplicated.
HANDOFF1_OWNER="plan-execution-skill"
HANDOFF1_TARGETS="testing-inline-skill linting-inline-skill civiltekk-documentation-inline-skill responsive-audit-inline-skill"
HANDOFF2_OWNER="code-review-inline-skill"
HANDOFF2_TARGETS="reviewer-baseline-skill language-review-checklists-skill"
HANDOFF3_OWNER="architecture-review-skill"
HANDOFF3_TARGETS="reviewer-baseline-skill"
HANDOFF4_OWNER="requirements-inline-skill"
HANDOFF4_TARGETS="grilling-skill solution-docs-skill"
HANDOFF5_OWNER="worktree-pipeline-skill"
HANDOFF5_TARGETS="plan-execution-skill code-review-inline-skill civiltekk-pr-workflow-skill"

@test "skill_isolation_no_shared_common_references" {
  # Catches both repo paths (skills/_common/...) and deploy strings
  # (.opencode/skills/_common/...). Runtime carriers: skills + agent docs +
  # top-level docs. tests/ is excluded (this file's own comments name the
  # banned string). -eq 1: grep exit 2 (error) must fail, not false-green.
  run grep -rn "skills/_common" skills/ agents/ README.md MIGRATION.md \
    --exclude-dir=__pycache__ --exclude-dir=.pytest_cache
  [ "$status" -eq 1 ]
}

@test "skill_isolation_no_parent_chain_common_escapes" {
  # Own-dir resolution is `parent / "_common"` (or parents[1]). Anything
  # reaching parents[2]+, a parent.parent.parent chain, a ../_common hop, or a
  # segmented "_"/"common" join escapes the skill dir. parents[N>=2] is banned
  # outright regardless of what follows (census: zero legit uses in skills/).
  # Known residual: variable indirection (_SKILLS / "_common" / "scripts") is
  # invisible to pattern matching — test 3 catches its cross-skill consequence.
  run python3 - <<'PYEOF'
import re, sys
from pathlib import Path

fence_re = re.compile(r"```.*?```", re.S)
tick_re = re.compile(r"```")

def carrier_spans(p, text):
    "Runtime-carrier char spans: whole .py files; fenced blocks in SKILL.md."
    if p.suffix == ".py":
        return [(0, len(text))]
    if p.name == "SKILL.md":
        spans = [f.span() for f in fence_re.finditer(text)]
        last = spans[-1][1] if spans else 0
        # GitHub renders an unclosed trailing fence to EOF — that tail is a
        # runtime carrier too, not a silent skip.
        trailing = [m.start() for m in tick_re.finditer(text, last)]
        if trailing:
            spans.append((trailing[0], len(text)))
        return spans
    return []

pat = re.compile(
    r"parents\[([2-9]|[1-9][0-9]+)\]"
    r"|parent\.parent\.parent"
    r"|\.\./_common"
    r"|['\"]_['\"]\s*/\s*['\"]common"
)
offenders = []
for p in sorted(Path("skills").rglob("*")):
    if not p.is_file():
        continue
    parts = p.parts
    if parts[1].startswith("_"):
        continue
    if any(x in ("__pycache__", ".pytest_cache") for x in parts):
        continue
    try:
        text = p.read_text(encoding="utf-8")
    except (UnicodeDecodeError, ValueError):
        continue
    spans = carrier_spans(p, text)
    for m in pat.finditer(text):
        if not any(s <= m.start() < e for s, e in spans):
            continue
        line = text.count("\n", 0, m.start()) + 1
        offenders.append(f"{p}:{line}: {m.group(0)!r}")
if offenders:
    print("Parent-chain _common escapes:")
    print("\n".join(offenders))
    sys.exit(1)
print("ok")
PYEOF
  [ "$status" -eq 0 ]
}

@test "skill_isolation_no_sibling_skill_paths_outside_declared_handoff" {
  run python3 - "$BATS_TEST_FILENAME" <<'PYEOF'
import re, sys
from pathlib import Path

# Derive every declared handoff pair from this file's own var block
# (HANDOFF<n>_OWNER / HANDOFF<n>_TARGETS) — the same derivation the map==guard
# pin in tests/test_requires_skills.bats runs (#752), so a new pair is
# allowed here the moment it is declared.
owner_re = re.compile(r'^HANDOFF([0-9]+)_OWNER="([^"]*)"$')
targets_re = re.compile(r'^HANDOFF([0-9]+)_TARGETS="([^"]*)"$')
owners, targets = {}, {}
for line in Path(sys.argv[1]).read_text(encoding="utf-8").splitlines():
    m = owner_re.match(line)
    if m:
        owners[m.group(1)] = m.group(2).split()
        continue
    m = targets_re.match(line)
    if m:
        targets[m.group(1)] = m.group(2).split()
allowed = {}
for num in owners.keys() & targets.keys():
    for owner in owners[num]:
        allowed[owner] = set(targets[num])
root = Path("skills")
catalog = {d.name for d in root.iterdir()
           if d.is_dir() and not d.name.startswith("_")}

def sibling(name):
    "Resolve a referred name to a catalog dir (exact or Claude-layout +/- -skill)."
    for cand in (name, name + "-skill"):
        if cand in catalog:
            return cand
    return None

def names(own):
    out = {own}
    if own.endswith("-skill"):
        out.add(own[: -len("-skill")])
    return out

ref_re = re.compile(
    r"opencode/skills/([a-z0-9_-]+)/|(?<!\w)skills/([a-z0-9_-]+)/"
    r'|"([a-z0-9_-]+)"\s*\)?\s*/\s*"scripts"'
)
fence_re = re.compile(r"```.*?```", re.S)
tick_re = re.compile(r"```")

def carrier_spans(p, text):
    "Runtime-carrier char spans: whole .py files; fenced blocks in SKILL.md."
    if p.suffix == ".py":
        return [(0, len(text))]
    if p.name == "SKILL.md":
        # Only fenced code blocks are runtime instructions; prose/links
        # (attribution URLs, credits tables — keep those in prose above the
        # fence, never inside fence comments) are documentation.
        spans = [f.span() for f in fence_re.finditer(text)]
        last = spans[-1][1] if spans else 0
        # GitHub renders an unclosed trailing fence to EOF — carrier too.
        trailing = [m.start() for m in tick_re.finditer(text, last)]
        if trailing:
            spans.append((trailing[0], len(text)))
        return spans
    return []

violations = []
for p in sorted(root.rglob("*")):
    if not p.is_file():
        continue
    parts = p.parts
    if any(part in ("__pycache__", ".pytest_cache") for part in parts):
        continue
    try:
        text = p.read_text(encoding="utf-8")
    except (UnicodeDecodeError, ValueError):
        continue  # binary payload — not a path reference carrier
    own = parts[1]
    spans = carrier_spans(p, text)
    for m in ref_re.finditer(text):
        if not any(s <= m.start() < e for s, e in spans):
            continue
        referred = m.group(1) or m.group(2) or m.group(3)
        sib = sibling(referred)
        if sib is None:
            continue  # not a catalog sibling (e.g. target-project paths)
        if sib in names(own):
            continue  # self-reference (either layout naming)
        if sib in allowed.get(own, set()):
            continue  # a declared handoff
        line = text.count("\n", 0, m.start()) + 1
        violations.append(f"{p}:{line}: {m.group(0)!r} ({own} -> {sib})")
if violations:
    print("Sibling skill path refs outside the declared handoffs:")
    print("\n".join(violations))
    sys.exit(1)
print("ok")
PYEOF
  [ "$status" -eq 0 ]
}

@test "skill_isolation_no_new_underscore_prefixed_shared_dirs" {
  # AGENTS.md §Skill Isolation Contract bans shared `_`-prefixed dirs outright
  # (the _archived legacy exception was retired with its deletion, #563).
  # Pre-assert: a missing skills/ dir would make the pipeline exit 1 on empty
  # input and false-green the test (pipes swallow the ls failure).
  [ -d skills ] || fail "skills/ directory missing"
  run bash -c "ls skills/ | grep '^_'"
  [ "$status" -ne 0 ]
}

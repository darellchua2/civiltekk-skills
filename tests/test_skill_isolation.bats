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
# Both parse it with the SAME strict rules (the parser block inside the scan,
# pinned byte-identical in both files): one owner per pair, one pair per
# owner, nothing half-defined or duplicated, no other HANDOFF line. A
# malformed var block fails both guards instead of being skipped.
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

setup() {
  FIXTURE_DIR="$(mktemp -d)"
  # A catalog with no sibling-skill path reference at all: whatever the scan
  # reports against it can only come from the var block it was handed.
  REF_FREE_ROOT="${FIXTURE_DIR}/ref-free/skills"
  mkdir -p "${REF_FREE_ROOT}/lone-skill"
  printf '%s\n' '---' 'name: lone-skill' \
    'description: synthetic skill that references no sibling' '---' '' \
    'Stays inside its own directory:' '' '```bash' 'node scripts/local.py' '```' \
    > "${REF_FREE_ROOT}/lone-skill/SKILL.md"
}

teardown() {
  rm -rf "$FIXTURE_DIR"
}

# Sibling-skill path scan (rule 3). $1 = file whose var block declares the
# handoff pairs (default: this file); $2 = skills root to scan (default:
# skills). Exits 1 with a message on every reference outside the declared
# handoffs, and — fail-closed — on a malformed var block.
scan_sibling_skill_paths() {
  python3 - "${1:-$BATS_TEST_FILENAME}" "${2:-skills}" <<'PYEOF'
import re, sys
from pathlib import Path

guard_path, root_arg = sys.argv[1], sys.argv[2]

# HANDOFF-PAIRS-BEGIN
# Strict parser for the guard's var block. The SAME block lives verbatim in
# both guards (tests/test_skill_isolation.bats and
# tests/test_requires_skills.bats); test_requires_skills.bats pins it
# byte-identical. Every breach is a problem, nothing is skipped: a pair number
# defined twice, a half-defined pair, an OWNER not naming exactly one skill,
# an OWNER declared by two pairs, a HANDOFF line that is not a strict
# OWNER/TARGETS definition. Pairs are returned sorted by number, numerically.
def parse_pairs(guard_path):
    owner_re = re.compile(r'^HANDOFF([0-9]+)_OWNER="([^"]*)"$')
    targets_re = re.compile(r'^HANDOFF([0-9]+)_TARGETS="([^"]*)"$')
    owners, targets, problems = {}, {}, []
    with open(guard_path, encoding="utf-8") as fh:
        lines = fh.read().splitlines()
    for lineno, line in enumerate(lines, 1):
        m = owner_re.match(line)
        if m:
            if m.group(1) in owners:
                problems.append("HANDOFF%s_OWNER is defined twice" % m.group(1))
            owners[m.group(1)] = m.group(2).split()
            continue
        m = targets_re.match(line)
        if m:
            if m.group(1) in targets:
                problems.append("HANDOFF%s_TARGETS is defined twice" % m.group(1))
            targets[m.group(1)] = m.group(2).split()
            continue
        if re.match(r"(export\s+)?HANDOFF", line.strip()):
            problems.append(
                "guard line %d is not a strict HANDOFF<n>_OWNER or "
                "HANDOFF<n>_TARGETS definition: %s" % (lineno, line)
            )
    pairs, number_of = [], {}
    for num in sorted(set(owners) | set(targets), key=int):
        if num not in owners or num not in targets:
            problems.append(
                "guard pair HANDOFF%s is half-defined (needs both OWNER and TARGETS)" % num
            )
            continue
        if len(owners[num]) != 1:
            problems.append(
                "guard pair HANDOFF%s OWNER must name exactly one skill (got: %s)"
                % (num, " ".join(owners[num]) or "(empty)")
            )
            continue
        owner = owners[num][0]
        if owner in number_of:
            problems.append(
                "guard pair HANDOFF%s reuses OWNER %s, already declared by "
                "HANDOFF%s (one pair per owner)" % (num, owner, number_of[owner])
            )
            continue
        number_of[owner] = num
        pairs.append((num, owner, targets[num]))
    return pairs, problems


def load_pairs(guard_path):
    "The pairs of a well-formed var block; any problem fails closed (exit 1)."
    pairs, problems = parse_pairs(guard_path)
    if problems:
        print("Malformed handoff var block in %s:" % guard_path)
        print("\n".join(problems))
        sys.exit(1)
    return pairs
# HANDOFF-PAIRS-END

# Every declared pair comes from the var block by derivation — the same
# derivation the map==guard pin runs (#752), so a new pair is allowed here the
# moment it is declared.
pairs = load_pairs(guard_path)
allowed = {owner: set(targets) for _, owner, targets in pairs}
root = Path(root_arg)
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
    own = p.relative_to(root).parts[0]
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
}

@test "skill_isolation_no_sibling_skill_paths_outside_declared_handoff" {
  # The real catalog against this file's own var block (both defaults). A
  # malformed var block fails here too, with its reason printed.
  run scan_sibling_skill_paths
  [ "$status" -eq 0 ] || { echo "$output"; return 1; }
}

# Strictness of the var-block parse, fail-closed: each malformed shape must
# fail the scan although the catalog holds no sibling reference at all. The
# same shapes, with the same expected messages, are pinned against the
# map==guard derivation in tests/test_requires_skills.bats.
assert_var_block_rejected() { # $1 = shape; $2 = expected message; $3... = var block lines
  local shape="$1" want="$2"
  shift 2
  local block="${FIXTURE_DIR}/var-block.bats"
  printf '%s\n' "$@" > "$block"
  run scan_sibling_skill_paths "$block" "$REF_FREE_ROOT"
  [ "$status" -ne 0 ] || { echo "shape '${shape}': malformed var block was accepted"; return 1; }
  echo "shape '${shape}': ${output}"
  echo "$output" | grep -q "^Malformed handoff var block in " || { echo "shape '${shape}': no fail-closed banner"; return 1; }
  echo "$output" | grep -qF -- "$want" || { echo "shape '${shape}': expected '${want}'"; return 1; }
}

@test "skill_isolation_var_block_number_defined_twice_fails_closed" {
  assert_var_block_rejected "number defined twice" "HANDOFF8_OWNER is defined twice" \
    'HANDOFF8_OWNER="first-skill"' 'HANDOFF8_OWNER="second-skill"' 'HANDOFF8_TARGETS="target-skill"'
}

@test "skill_isolation_var_block_half_defined_pair_fails_closed" {
  assert_var_block_rejected "half-defined pair" "guard pair HANDOFF8 is half-defined (needs both OWNER and TARGETS)" \
    'HANDOFF8_OWNER="owner-skill"'
}

@test "skill_isolation_var_block_owner_not_exactly_one_skill_fails_closed" {
  assert_var_block_rejected "OWNER naming two skills" "guard pair HANDOFF8 OWNER must name exactly one skill (got: first-skill second-skill)" \
    'HANDOFF8_OWNER="first-skill second-skill"' 'HANDOFF8_TARGETS="target-skill"'
}

@test "skill_isolation_var_block_shared_owner_fails_closed" {
  # Pair numbers iterate sorted numerically (2 before 10), so 10 is the pair
  # that reuses the owner whatever order the lines are written in.
  assert_var_block_rejected "two pairs share an OWNER" "guard pair HANDOFF10 reuses OWNER shared-skill, already declared by HANDOFF2 (one pair per owner)" \
    'HANDOFF10_OWNER="shared-skill"' 'HANDOFF10_TARGETS="t10-skill"' 'HANDOFF2_OWNER="shared-skill"' 'HANDOFF2_TARGETS="t2-skill"'
}

@test "skill_isolation_var_block_non_strict_handoff_line_fails_closed" {
  assert_var_block_rejected "non-strict HANDOFF line" 'guard line 1 is not a strict HANDOFF<n>_OWNER or HANDOFF<n>_TARGETS definition: HANDOFF8_OWNERS="first-skill second-skill"' \
    'HANDOFF8_OWNERS="first-skill second-skill"'
}

@test "skill_isolation_var_block_well_formed_scratch_pairs_are_accepted" {
  # Control for the five shapes above: the same reference-free catalog and a
  # well-formed two-pair var block must pass.
  block="${FIXTURE_DIR}/var-block.bats"
  printf '%s\n' 'HANDOFF2_OWNER="first-skill"' 'HANDOFF2_TARGETS="t2-skill"' \
    'HANDOFF10_OWNER="second-skill"' 'HANDOFF10_TARGETS="t10-skill"' > "$block"
  run scan_sibling_skill_paths "$block" "$REF_FREE_ROOT"
  [ "$status" -eq 0 ] || { echo "$output"; return 1; }
}

@test "skill_isolation_declared_pair_permits_a_sibling_ref_negative_fixture" {
  # The permit path of the scan. No skill in the real catalog makes a
  # sibling-skill path reference inside a runtime carrier, so the real-catalog
  # test can never show that a declared pair is what allows one. Synthetic
  # catalog: skill A carries `skills/B/...` in a fenced block.
  #   no pair for it (this file's var block)            -> FAILS, names the ref
  #   scratch pair A->B appended to a copy of the block  -> PASSES
  local A="scratch-owner-skill" B="scratch-target-skill" root="${FIXTURE_DIR}/permit/skills"
  mkdir -p "${root}/${A}" "${root}/${B}"
  printf '%s\n' '---' "name: ${A}" \
    'description: synthetic skill that references a sibling by path' '---' '' \
    'Runs the sibling helper:' '' '```bash' "node skills/${B}/scripts/x.py" '```' \
    > "${root}/${A}/SKILL.md"
  printf '%s\n' '---' "name: ${B}" 'description: synthetic sibling' '---' > "${root}/${B}/SKILL.md"

  run scan_sibling_skill_paths "$BATS_TEST_FILENAME" "$root"
  [ "$status" -ne 0 ] || { echo "a sibling ref no pair declares was permitted"; return 1; }
  echo "$output" | grep -qF "(${A} -> ${B})" || { echo "the failure does not name the reference: ${output}"; return 1; }
  echo "pair removed (this file's var block): ${output}"

  doctored="${FIXTURE_DIR}/guard-with-scratch-pair.bats"
  cp "$BATS_TEST_FILENAME" "$doctored"
  printf '%s\n' "HANDOFF9_OWNER=\"${A}\"" "HANDOFF9_TARGETS=\"${B}\"" >> "$doctored"
  run scan_sibling_skill_paths "$doctored" "$root"
  [ "$status" -eq 0 ] || { echo "a declared pair did not permit the reference: ${output}"; return 1; }
  echo "scratch pair ${A} -> ${B} declared: ${output}"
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

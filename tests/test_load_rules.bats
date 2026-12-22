#!/usr/bin/env bats

# Load-rule guard (#808) — mechanically enforces the hub-and-spoke router
# contract: every reference side file is named by a router load-table row
# (no orphan modules), each row carries WHEN + WHAT clauses (a bare path
# row hides its load condition), a skill with a references/phases/ dir
# must have a load table in its router (no preload monolith), and side
# files carry their own `Load when:` + WHAT headers. The #809 sweep
# routerizations copy this guard per routerized skill.

ROOT="."
WP_SKILL="skills/worktree-pipeline-skill"
WP_ROUTER="$WP_SKILL/SKILL.md"

# load_rules_violations ROOT SKILL_DIR ROUTER — print one violation line
# per problem, empty output (and exit 0) when clean. A table row "names"
# a file when the row text contains its skill-relative path; a row
# carries the when/what clauses when its text contains WHEN: and WHAT:.
# A side file carries the same contract in its header via `Load when:`
# and WHAT: (checked within the first 12 lines).
load_rules_violations() {
  local root="$1" skill="$2" router="$3" f rel row
  local refdir="$root/$skill/references"
  [ -d "$refdir" ] || return 0
  while IFS= read -r f; do
    rel="${f#"$root/$skill/"}"
    row="$(grep -F "$rel" "$root/$router" 2>/dev/null | grep -E '^[[:space:]]*\|' | head -1)"
    if [ -z "$row" ]; then
      echo "orphan side file (no load-table row): $rel"
      continue
    fi
    case "$row" in
      *WHAT:*) : ;;
      *) echo "row missing WHAT clause: $rel" ;;
    esac
    case "$row" in
      *WHEN:*) : ;;
      *) echo "row missing WHEN clause: $rel" ;;
    esac
    if ! head -12 "$f" | grep -qF 'Load when:'; then
      echo "side file missing 'Load when:' header: $rel"
    fi
    if ! head -12 "$f" | grep -qF 'WHAT:'; then
      echo "side file missing WHAT header: $rel"
    fi
  done < <(find "$refdir" -type f | sort)
  return 0
}

@test "load_rules: every reference side file is rowed with WHEN+WHAT (router + headers)" {
  # Pre-3.1 tree: side files exist but the monolith has no load table —
  # this fails with one orphan line per side file (the can-fail state the
  # PLAN's 3.5 Done-when names). Post-3.1: clean.
  local out
  out="$(load_rules_violations "$ROOT" "$WP_SKILL" "$WP_ROUTER")"
  if [ -n "$out" ]; then
    echo "$out" >&2
    return 1
  fi
}

@test "load_rules: a skill carrying references/phases/ has a load table in its router" {
  # Repo-wide: any skill whose references/ carries a phases/ dir must name
  # at least one of those files from a SKILL.md table row (a load table).
  # ticketing-skill's own side-file table satisfies this; a monolith with
  # a phases dir and no rows fails. Fails on the pre-3.1 pilot tree.
  local d missing=""
  while IFS= read -r d; do
    local skill_dir="${d%/references/phases}"
    if ! grep -qE '^[[:space:]]*\|.*references/phases/' "$skill_dir/SKILL.md" 2>/dev/null; then
      missing="$missing ${skill_dir#skills/}"
    fi
  done < <(find skills -type d -path '*references/phases*' | sort)
  if [ -n "$missing" ]; then
    echo "skills with references/phases/ but no load table:$missing" >&2
    return 1
  fi
}

@test "load_rules: fixture - an unrowed side file and bare rows are reported" {
  # The committed can-fail proof (3.5c): a temp skill dir with an unrowed
  # side file reports the orphan; rowing it without WHEN/WHAT clauses or
  # without the file-header contract also reports; the fully-formed shape
  # is clean. Identical behavior pre- and post-edit (self-contained).
  local d out
  d="$(mktemp -d)" || return 1
  mkdir -p "$d/my-skill/references"
  printf -- '---\nname: my-skill\ndescription: fixture router\n---\n\n## Load rules\n\n| Step | Load | WHAT | WHEN |\n|------|------|------|------|\n' > "$d/my-skill/SKILL.md"
  printf '# Orphan phase\n\nBody with no header contract.\n' > "$d/my-skill/references/orphan.md"
  out="$(load_rules_violations "$d" my-skill my-skill/SKILL.md)"
  grep -q "orphan side file (no load-table row): references/orphan.md" <<< "$out" || {
    echo "expected orphan report, got: $out" >&2; rm -rf "$d"; return 1; }
  # Rowed but clause-less row + header-less file: both reported.
  printf '| 1 | `references/orphan.md` | mechanics only | skip |\n' >> "$d/my-skill/SKILL.md"
  out="$(load_rules_violations "$d" my-skill my-skill/SKILL.md)"
  grep -q "row missing WHAT clause" <<< "$out" || {
    echo "expected WHAT-clause report, got: $out" >&2; rm -rf "$d"; return 1; }
  grep -q "row missing WHEN clause" <<< "$out" || {
    echo "expected WHEN-clause report, got: $out" >&2; rm -rf "$d"; return 1; }
  grep -q "side file missing 'Load when:' header" <<< "$out" || {
    echo "expected header report, got: $out" >&2; rm -rf "$d"; return 1; }
  # Fully-formed shape: clean.
  printf '# Orphan phase\n\n**Load when:** the op is current. **WHAT:** mechanics.\n' > "$d/my-skill/references/orphan.md"
  printf -- '---\nname: my-skill\ndescription: fixture router\n---\n\n## Load rules\n\n| Step | Load | WHAT | WHEN |\n|------|------|------|------|\n| 1 | `references/orphan.md` | WHAT: mechanics | WHEN: op is current |\n' > "$d/my-skill/SKILL.md"
  out="$(load_rules_violations "$d" my-skill my-skill/SKILL.md)"
  [ -z "$out" ] || { echo "expected clean, got: $out" >&2; rm -rf "$d"; return 1; }
  rm -rf "$d"
}

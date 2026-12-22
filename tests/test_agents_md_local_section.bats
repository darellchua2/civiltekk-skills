#!/usr/bin/env bats

# User-owned local section of the installed AGENTS.md (#794). The shipped
# deploy/.AGENTS.md installs wrapped in <!-- civiltekk:begin/end --> markers;
# everything outside the markers belongs to the user. The merge helper
# rewrites a file users own, so its contract is byte preservation: every byte
# outside the markers survives every run, and an unmarked file keeps anything
# that is not a previously shipped section.

HELPER="deploy/merge-agents-md.mjs"
SHIPPED="deploy/.AGENTS.md"

setup() {
    WORK_DIR="$(mktemp -d)"
    INSTALLED="$WORK_DIR/AGENTS.md"
    # A stale inner body that differs from the real shipped content.
    INNER_OLD="$WORK_DIR/inner-old.md"
    printf '# Working Rules\n\n- stale shipped rule\n' > "$INNER_OLD"
    # The shipped content as it looked before #814 (five ## sections).
    OLD_SHIPPED="$WORK_DIR/pre-814.md"
    cat > "$OLD_SHIPPED" <<'OLD_EOF'
## Human-Readable Replies

Every substantive reply — primary or subagent, all sessions — carries a plain-language essence a non-engineer can act on: for each finding/decision, one line stating what it affects (users, data, revenue, compliance, delivery dates) and why it matters, before the technical detail. Keep evidence precise (`file:line`, commands, diffs); humanize the prose around it — write like a person briefing a stakeholder, not a checklist. Apply `unslop-skill` patterns by default: no "delve", "tapestry", "not X but X", em-dash abuse, or similar AI-tell phrasing.

## Commits

Conventional Commits `type(scope): description`; atomic (split migration/model/schema/logic/tests); body ≤72 chars (commitlint may override); never mix style-only with logic. Granularity: `civiltekk-git-commits-skill` (semantic route).

## Memory

Pointer only — capture mechanics live in `civiltekk-memory-skill` (a lesson goes to a gate skill, `docs/runbooks.md` or `docs/decisions.md`, dated and newest first, or nowhere; no new `LEARNINGS/` files). In a repo that has them, read the entries in `docs/runbooks.md` and `docs/decisions.md` that bear on the task before you start — before debugging an environment failure, before revisiting a decision. A repo that still has `LEARNINGS/` is retired with that skill's retire route.

## Skill & Agent Installation

User-scope installs and updates of civiltekk catalog entries (skills, subagents, their dep-shipped plugins) route through the `civiltekk-skills-assistant` skill when present — dry-run before every write, never hand-copy files from a skill repo, never hand-edit installed copies (fix at source, then the installer's `update`). Search the catalog before authoring anything new; a match may already ship.

## Subagents Ask, They Do Not Guess

A subagent that is unsure what to do stops and asks the orchestrating session. It returns `Status: needs-answer` with `Questions for the orchestrator` (each with 2-3 options, its recommended answer and the evidence), `Done so far` (branch, head, scratch paths) and `Next, once answered`. It never guesses on scope, conflicting instructions, authorisations or anything irreversible or outward-facing; for a minor reversible choice inside its scope it takes its recommended default and lists it under `Defaults taken`. The orchestrator answers from the plan, `docs/decisions.md`, the tickets and the owner's decisions, asks the owner only what it cannot answer, and resumes the same subagent session with the answers. Two question rounds per task at most.
OLD_EOF
    # A user's own section, placed before the shipped sections in the file.
    CUSTOM_MD="$WORK_DIR/custom.md"
    cat > "$CUSTOM_MD" <<'CUSTOM_EOF'
## Infrastructure Changes

All AWS configuration goes through infrastructure repos. Never change AWS by hand.

CUSTOM_EOF
}

teardown() {
    rm -rf "$WORK_DIR"
}

# Canonical marked layout: markers around the shipped bytes.
write_wrapped_shipped() {
    printf '<!-- civiltekk:begin -->\n' > "$1"
    cat "$SHIPPED" >> "$1"
    printf '<!-- civiltekk:end -->\n' >> "$1"
}

run_merge() {
    run node "$HELPER" --shipped "$SHIPPED" --installed "$INSTALLED" "$@"
}

assert_same_bytes() {
    run cmp -s "$1" "$2"
    [ "$status" -eq 0 ]
}

@test "helper_missing_writes_markers_and_shipped" {
    run_merge --write
    [ "$status" -eq 0 ]
    [[ "$output" == *'"state":"missing"'* ]]
    local expected="$WORK_DIR/expected.md"
    write_wrapped_shipped "$expected"
    assert_same_bytes "$INSTALLED" "$expected"
}

@test "helper_missing_without_write_touches_nothing" {
    run_merge
    [ "$status" -eq 0 ]
    [[ "$output" == *'"state":"missing"'* ]]
    run test -e "$INSTALLED"
    [ "$status" -eq 1 ]
}

@test "helper_current_reports_state_and_keeps_bytes" {
    local expected="$WORK_DIR/expected.md"
    write_wrapped_shipped "$expected"
    cat "$expected" > "$INSTALLED"
    printf '\n## Mine\nmy own rule\n' >> "$INSTALLED"
    cp "$INSTALLED" "$WORK_DIR/before.md"
    run_merge
    [ "$status" -eq 0 ]
    [[ "$output" == *'"state":"current"'* ]]
    assert_same_bytes "$INSTALLED" "$WORK_DIR/before.md"
}

@test "helper_second_write_run_is_a_noop" {
    { printf '<!-- civiltekk:begin -->\n'; cat "$INNER_OLD"; printf '<!-- civiltekk:end -->\n'; } > "$INSTALLED"
    run_merge --write
    [ "$status" -eq 0 ]
    cp "$INSTALLED" "$WORK_DIR/after-first.md"
    run_merge --write
    [ "$status" -eq 0 ]
    [[ "$output" == *'"state":"current"'* ]]
    assert_same_bytes "$INSTALLED" "$WORK_DIR/after-first.md"
}

@test "helper_stale_replaces_inner_and_keeps_bytes_outside" {
    local tail
    tail="$WORK_DIR/tail.md"
    printf '\n## My Local\n\nkeep me\n' > "$tail"
    { printf '<!-- civiltekk:begin -->\n'; cat "$INNER_OLD"; printf '<!-- civiltekk:end -->\n'; cat "$tail"; } > "$INSTALLED"
    run_merge --write
    [ "$status" -eq 0 ]
    [[ "$output" == *'"state":"stale"'* ]]
    local expected="$WORK_DIR/expected.md"
    write_wrapped_shipped "$expected"
    cat "$tail" >> "$expected"
    assert_same_bytes "$INSTALLED" "$expected"
}

@test "helper_stale_keeps_local_text_above_begin_marker" {
    local head tail
    head="$WORK_DIR/head.md"; tail="$WORK_DIR/tail.md"
    printf 'my own preamble\n\n' > "$head"
    printf '\nlocal notes\n' > "$tail"
    { cat "$head"; printf '<!-- civiltekk:begin -->\n'; cat "$INNER_OLD"; printf '<!-- civiltekk:end -->\n'; cat "$tail"; } > "$INSTALLED"
    run_merge --write
    [ "$status" -eq 0 ]
    [[ "$output" == *'"state":"stale"'* ]]
    local expected="$WORK_DIR/expected.md"
    { cat "$head"; printf '<!-- civiltekk:begin -->\n'; cat "$SHIPPED"; printf '<!-- civiltekk:end -->\n'; cat "$tail"; } > "$expected"
    assert_same_bytes "$INSTALLED" "$expected"
}

@test "helper_local_section_without_trailing_newline_preserved" {
    { printf '<!-- civiltekk:begin -->\n'; cat "$INNER_OLD"; printf '<!-- civiltekk:end -->\n'; printf '## Mine\nmine ends mid-sentence'; } > "$INSTALLED"
    run_merge --write
    [ "$status" -eq 0 ]
    local expected="$WORK_DIR/expected.md"
    { printf '<!-- civiltekk:begin -->\n'; cat "$SHIPPED"; printf '<!-- civiltekk:end -->\n'; printf '## Mine\nmine ends mid-sentence'; } > "$expected"
    assert_same_bytes "$INSTALLED" "$expected"
}

@test "helper_crlf_local_section_preserved" {
    { printf '<!-- civiltekk:begin -->\n'; cat "$INNER_OLD"; printf '<!-- civiltekk:end -->\n'; printf '## Mine\r\n\r\nkeep crlf\r\n'; } > "$INSTALLED"
    run_merge --write
    [ "$status" -eq 0 ]
    local expected="$WORK_DIR/expected.md"
    { printf '<!-- civiltekk:begin -->\n'; cat "$SHIPPED"; printf '<!-- civiltekk:end -->\n'; printf '## Mine\r\n\r\nkeep crlf\r\n'; } > "$expected"
    assert_same_bytes "$INSTALLED" "$expected"
}

@test "helper_code_fence_heading_is_not_a_section_boundary" {
    # A `## ` line inside a code fence must not split the section (and must
    # never be classified as shipped) — the fenced prose is the user's.
    cat > "$INSTALLED" <<'FENCE_EOF'
## My Notes

Example block:

```md
## Commits

Not really the shipped section.
```

More of my notes.
FENCE_EOF
    cp "$INSTALLED" "$WORK_DIR/before.md"
    run_merge --write
    [ "$status" -eq 0 ]
    [[ "$output" == *'"state":"unmarked"'* ]]
    [[ "$output" == *'"kept":["My Notes"]'* ]]
    [[ "$output" == *'"replaced":[]'* ]]
    local expected="$WORK_DIR/expected.md"
    write_wrapped_shipped "$expected"
    cat "$WORK_DIR/before.md" >> "$expected"
    assert_same_bytes "$INSTALLED" "$expected"
}

@test "helper_unmarked_shipped_content_wraps_verbatim" {
    cp "$SHIPPED" "$INSTALLED"
    run_merge --write
    [ "$status" -eq 0 ]
    [[ "$output" == *'"state":"unmarked"'* ]]
    [[ "$output" == *'"kept":[]'* ]]
    [[ "$output" == *'"replaced":[]'* ]]
    local expected="$WORK_DIR/expected.md"
    write_wrapped_shipped "$expected"
    assert_same_bytes "$INSTALLED" "$expected"
}

@test "helper_unmarked_pre_814_sections_plus_custom_first" {
    # The five pre-#814 shipped sections with one custom section placed
    # FIRST. After migration the custom section, byte-identical, is all that
    # follows the end marker.
    cat "$CUSTOM_MD" > "$INSTALLED"
    cat "$OLD_SHIPPED" >> "$INSTALLED"
    run_merge --write
    [ "$status" -eq 0 ]
    [[ "$output" == *'"state":"unmarked"'* ]]
    [[ "$output" == *'"kept":["Infrastructure Changes"]'* ]]
    [[ "$output" == *'"replaced":["Human-Readable Replies","Commits","Memory","Skill & Agent Installation","Subagents Ask, They Do Not Guess"]'* ]]
    local expected="$WORK_DIR/expected.md"
    write_wrapped_shipped "$expected"
    cat "$CUSTOM_MD" >> "$expected"
    assert_same_bytes "$INSTALLED" "$expected"
}

@test "helper_unmarked_shipped_plus_trailing_user_text_keeps_tail" {
    cp "$SHIPPED" "$INSTALLED"
    printf '\nplain user notes, keep me\n' >> "$INSTALLED"
    run_merge --write
    [ "$status" -eq 0 ]
    [[ "$output" == *'"state":"unmarked"'* ]]
    local expected="$WORK_DIR/expected.md"
    write_wrapped_shipped "$expected"
    printf '\nplain user notes, keep me\n' >> "$expected"
    assert_same_bytes "$INSTALLED" "$expected"
}

@test "helper_unmarked_text_before_first_heading_kept" {
    printf 'my own preamble\n\n' > "$INSTALLED"
    cat "$OLD_SHIPPED" >> "$INSTALLED"
    run_merge --write
    [ "$status" -eq 0 ]
    [[ "$output" == *'"state":"unmarked"'* ]]
    # kept/replaced list section headings; the head has no heading, so the
    # lists name only the replaced shipped sections. The head bytes survive.
    [[ "$output" == *'"kept":[]'* ]]
    [[ "$output" == *'"replaced":["Human-Readable Replies","Commits","Memory","Skill & Agent Installation","Subagents Ask, They Do Not Guess"]'* ]]
    local expected="$WORK_DIR/expected.md"
    write_wrapped_shipped "$expected"
    printf 'my own preamble\n\n' >> "$expected"
    assert_same_bytes "$INSTALLED" "$expected"
}

@test "helper_invalid_lone_marker_refuses" {
    { printf '<!-- civiltekk:begin -->\n'; cat "$INNER_OLD"; } > "$INSTALLED"
    cp "$INSTALLED" "$WORK_DIR/before.md"
    run_merge --write
    [ "$status" -eq 3 ]
    [[ "$output" == *'"state":"invalid"'* ]]
    assert_same_bytes "$INSTALLED" "$WORK_DIR/before.md"
}

@test "helper_invalid_duplicate_markers_refuse" {
    write_wrapped_shipped "$INSTALLED"
    write_wrapped_shipped "$WORK_DIR/dup.md"
    cat "$WORK_DIR/dup.md" >> "$INSTALLED"
    cp "$INSTALLED" "$WORK_DIR/before.md"
    run_merge --write
    [ "$status" -eq 3 ]
    [[ "$output" == *'"state":"invalid"'* ]]
    assert_same_bytes "$INSTALLED" "$WORK_DIR/before.md"
}

@test "helper_invalid_reversed_markers_refuse" {
    { printf '<!-- civiltekk:end -->\n'; printf 'body\n'; printf '<!-- civiltekk:begin -->\n'; } > "$INSTALLED"
    cp "$INSTALLED" "$WORK_DIR/before.md"
    run_merge --write
    [ "$status" -eq 3 ]
    [[ "$output" == *'"state":"invalid"'* ]]
    assert_same_bytes "$INSTALLED" "$WORK_DIR/before.md"
}

@test "helper_preserves_file_mode" {
    { printf '<!-- civiltekk:begin -->\n'; cat "$INNER_OLD"; printf '<!-- civiltekk:end -->\n'; printf '\n## Mine\nmine\n'; } > "$INSTALLED"
    chmod 600 "$INSTALLED"
    run_merge --write
    [ "$status" -eq 0 ]
    local mode
    mode="$(stat -c %a "$INSTALLED")"
    [ "$mode" = "600" ]
}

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
    SETUP_HOME="$WORK_DIR/home"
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

# =============================================================================
# Setup level (#794) — deploy_user_agents_md inside setup_config, run with a
# throwaway HOME (pattern from tests/test_plan_executor.bats: source, then
# set flags, then call the function with stdin closed).
# =============================================================================

SETUP_SH="deploy/setup.sh"

fresh_config_dir() {
    # Pre-create the live config so setup_config takes the keep-existing
    # path (prompt default n) and only the AGENTS.md block runs for real.
    mkdir -p "$SETUP_HOME/.config/opencode"
    printf '{"sandbox": true}\n' > "$SETUP_HOME/.config/opencode/opencode.json"
}

run_config_setup() {
    # run_config_setup <flags-after-source> — sandbox HOME, stdin closed.
    # Through bats' run so $status/$output are populated for the assertions.
    run bash -c "export HOME='$SETUP_HOME'; export LOG_FILE='$SETUP_HOME/setup.log'; source '$SETUP_SH' >/dev/null 2>&1
$*
setup_config" </dev/null
}

installed_path() {
    printf '%s\n' "$SETUP_HOME/.config/opencode/AGENTS.md"
}

@test "setup_updates_shipped_part_and_keeps_local_section" {
    fresh_config_dir
    local installed tail
    installed="$(installed_path)"
    tail="$WORK_DIR/tail.md"
    printf '\n## My Local\n\nkeep me byte-identical\n' > "$tail"
    { printf '<!-- civiltekk:begin -->\n'; printf '# Working Rules\n\n- stale shipped rule\n'; printf '<!-- civiltekk:end -->\n'; cat "$tail"; } > "$installed"
    run_config_setup "AUTO_ACCEPT=true; DRY_RUN=false"
    [ "$status" -eq 0 ]
    local expected="$WORK_DIR/expected.md"
    write_wrapped_shipped "$expected"
    cat "$tail" >> "$expected"
    assert_same_bytes "$installed" "$expected"
}

@test "setup_reports_up_to_date_with_local_section" {
    fresh_config_dir
    local installed
    installed="$(installed_path)"
    write_wrapped_shipped "$installed"
    printf '\n## Mine\nmine\n' >> "$installed"
    cp "$installed" "$WORK_DIR/before.md"
    run_config_setup "AUTO_ACCEPT=true; DRY_RUN=false"
    [ "$status" -eq 0 ]
    [[ "$output" == *"already up to date"* ]]
    assert_same_bytes "$installed" "$WORK_DIR/before.md"
}

@test "setup_fresh_install_writes_shipped_without_prompt" {
    fresh_config_dir
    local installed
    installed="$(installed_path)"
    run_config_setup "AUTO_ACCEPT=true; DRY_RUN=false"
    [ "$status" -eq 0 ]
    [[ "$output" == *"AGENTS.md copied successfully"* ]]
    local expected="$WORK_DIR/expected.md"
    write_wrapped_shipped "$expected"
    assert_same_bytes "$installed" "$expected"
}

@test "setup_unmarked_custom_section_kept_and_backed_up" {
    fresh_config_dir
    local installed
    installed="$(installed_path)"
    cat "$CUSTOM_MD" > "$installed"
    cat "$OLD_SHIPPED" >> "$installed"
    cp "$installed" "$WORK_DIR/before.md"
    run_config_setup "AUTO_ACCEPT=true; DRY_RUN=false"
    [ "$status" -eq 0 ]
    local expected="$WORK_DIR/expected.md"
    write_wrapped_shipped "$expected"
    cat "$CUSTOM_MD" >> "$expected"
    assert_same_bytes "$installed" "$expected"
    # The old file is backed up byte-identical before the overwrite.
    local backup
    backup="$(find "$SETUP_HOME" -maxdepth 1 -name '.opencode-backup-*' -type d | head -1)"
    [ -n "$backup" ]
    assert_same_bytes "$backup/AGENTS.md" "$WORK_DIR/before.md"
}

@test "setup_dry_run_changes_nothing" {
    fresh_config_dir
    local installed tail
    installed="$(installed_path)"
    tail="$WORK_DIR/tail.md"
    printf '\n## My Local\n\nkeep me\n' > "$tail"
    { printf '<!-- civiltekk:begin -->\n'; printf '# Working Rules\n\n- stale shipped rule\n'; printf '<!-- civiltekk:end -->\n'; cat "$tail"; } > "$installed"
    cp "$installed" "$WORK_DIR/before.md"
    run_config_setup "AUTO_ACCEPT=true; DRY_RUN=true"
    [ "$status" -eq 0 ]
    assert_same_bytes "$installed" "$WORK_DIR/before.md"
    local leaked
    leaked="$(find "$SETUP_HOME" -path '*/.opencode-backup-*/AGENTS.md' | head -1)"
    [ -z "$leaked" ]
}

@test "setup_invalid_file_left_alone_and_deploy_continues" {
    fresh_config_dir
    local installed
    installed="$(installed_path)"
    { printf '<!-- civiltekk:begin -->\n'; printf 'lone marker body\n'; } > "$installed"
    cp "$installed" "$WORK_DIR/before.md"
    run_config_setup "AUTO_ACCEPT=true; DRY_RUN=false"
    [ "$status" -eq 0 ]
    # Snapshot before assert_same_bytes: its run cmp clobbers $output.
    local setup_output="$output"
    assert_same_bytes "$installed" "$WORK_DIR/before.md"
    [[ "$setup_output" == *"civiltekk"* ]]
    [[ "$setup_output" == *"left untouched"* ]]
}

@test "setup_without_node_copies_when_missing" {
    fresh_config_dir
    local installed
    installed="$(installed_path)"
    run_config_setup "AUTO_ACCEPT=true; DRY_RUN=false; command_exists(){ if [ \"\$1\" = node ]; then return 1; fi; return 0; }"
    [ "$status" -eq 0 ]
    [[ "$output" == *"AGENTS.md copied successfully"* ]]
    # No-node fallback is a whole-file copy: bare shipped bytes, no markers.
    local expected="$WORK_DIR/expected.md"
    cp "$SHIPPED" "$expected"
    assert_same_bytes "$installed" "$expected"
}

@test "setup_without_node_leaves_existing_file_alone" {
    fresh_config_dir
    local installed tail
    installed="$(installed_path)"
    tail="$WORK_DIR/tail.md"
    printf '\n## My Local\n\nkeep me\n' > "$tail"
    { printf '<!-- civiltekk:begin -->\n'; printf '# Working Rules\n\n- stale shipped rule\n'; printf '<!-- civiltekk:end -->\n'; cat "$tail"; } > "$installed"
    cp "$installed" "$WORK_DIR/before.md"
    run_config_setup "AUTO_ACCEPT=true; DRY_RUN=false; command_exists(){ if [ \"\$1\" = node ]; then return 1; fi; return 0; }"
    [ "$status" -eq 0 ]
    # Snapshot before assert_same_bytes: its run cmp clobbers $output.
    local setup_output="$output"
    assert_same_bytes "$installed" "$WORK_DIR/before.md"
    [[ "$setup_output" == *"left untouched"* ]]
}

# =============================================================================
# Review #794 round 1 — hardening against data loss.
# =============================================================================

@test "helper_h1_after_h2_boundary_kept" {
    # Item 1: an H1 after the first `## ` boundary starts a section of the
    # user's own; before the fix it was swallowed with the shipped section.
    cat > "$INSTALLED" <<'H1_EOF'
## Memory

old shipped content.

# My rules

keep me
H1_EOF
    run_merge --write
    [ "$status" -eq 0 ]
    [[ "$output" == *'"kept":["My rules"]'* ]]
    [[ "$output" == *'"replaced":["Memory"]'* ]]
    local expected="$WORK_DIR/expected.md"
    write_wrapped_shipped "$expected"
    printf '# My rules\n\nkeep me\n' >> "$expected"
    assert_same_bytes "$INSTALLED" "$expected"
}

@test "helper_h1_opencode_configuration_replaced" {
    # Item 1: the one historical H1 besides the shipped head is still
    # recognised as previously shipped and replaced.
    cat > "$INSTALLED" <<'OC_EOF'
## Mine only

my very own section.

# OpenCode Configuration

previously shipped config block.
OC_EOF
    run_merge --write
    [ "$status" -eq 0 ]
    [[ "$output" == *'"kept":["Mine only"]'* ]]
    [[ "$output" == *'"replaced":["OpenCode Configuration"]'* ]]
    local expected="$WORK_DIR/expected.md"
    write_wrapped_shipped "$expected"
    printf '## Mine only\n\nmy very own section.\n\n' >> "$expected"
    assert_same_bytes "$INSTALLED" "$expected"
}

@test "helper_dangling_symlink_is_not_missing" {
    # Item 2: a dangling symlink is an existing (broken) file, not a fresh
    # install — refuse instead of replacing the link.
    ln -s "$WORK_DIR/nowhere.md" "$INSTALLED"
    run_merge --write
    [ "$status" -eq 2 ]
    run test -L "$INSTALLED"
    [ "$status" -eq 0 ]
    run test -e "$WORK_DIR/nowhere.md"
    [ "$status" -eq 1 ]
}

@test "helper_unreadable_installed_refused" {
    # Item 2: a read error (EISDIR here) must not be treated as missing.
    mkdir "$INSTALLED"
    run_merge --write
    [ "$status" -eq 2 ]
    run test -d "$INSTALLED"
    [ "$status" -eq 0 ]
}

@test "helper_writes_through_symlink" {
    # Item 3: dotfiles users symlink AGENTS.md; the old cp wrote through the
    # link and the helper must too (link survives, target is updated).
    local real="$WORK_DIR/real-agents.md"
    { printf '<!-- civiltekk:begin -->\n'; cat "$INNER_OLD"; printf '<!-- civiltekk:end -->\n'; printf '\n## Mine\nmine\n'; } > "$real"
    ln -s "$real" "$INSTALLED"
    run_merge --write
    [ "$status" -eq 0 ]
    [[ "$output" == *'"state":"stale"'* ]]
    run test -L "$INSTALLED"
    [ "$status" -eq 0 ]
    local expected="$WORK_DIR/expected.md"
    write_wrapped_shipped "$expected"
    printf '\n## Mine\nmine\n' >> "$expected"
    assert_same_bytes "$real" "$expected"
}

@test "helper_tilde_fence_swallows_backtick_fence" {
    # Item 4: a ``` line inside a ~~~ fence is fence CONTENT, not a toggle —
    # otherwise the `## Memory` prose inside it counts as a real heading.
    cat > "$INSTALLED" <<'FENCE_EOF'
## My Notes

~~~md
```
## Memory

Not a heading — inside the tilde fence.
```
~~~

Still mine.
FENCE_EOF
    cp "$INSTALLED" "$WORK_DIR/before.md"
    run_merge --write
    [ "$status" -eq 0 ]
    [[ "$output" == *'"kept":["My Notes"]'* ]]
    [[ "$output" == *'"replaced":[]'* ]]
    local expected="$WORK_DIR/expected.md"
    write_wrapped_shipped "$expected"
    cat "$WORK_DIR/before.md" >> "$expected"
    assert_same_bytes "$INSTALLED" "$expected"
}

@test "helper_longer_backtick_fence_swallows_shorter" {
    # Item 4: a short ``` cannot close a ```` fence (same char, at least as
    # long, nothing but whitespace after it).
    cat > "$INSTALLED" <<'FENCE_EOF'
## My Notes

````md
```
## Memory

Not a heading — the short fence cannot close a four-backtick fence.
```
````

Still mine.
FENCE_EOF
    cp "$INSTALLED" "$WORK_DIR/before.md"
    run_merge --write
    [ "$status" -eq 0 ]
    [[ "$output" == *'"kept":["My Notes"]'* ]]
    [[ "$output" == *'"replaced":[]'* ]]
    local expected="$WORK_DIR/expected.md"
    write_wrapped_shipped "$expected"
    cat "$WORK_DIR/before.md" >> "$expected"
    assert_same_bytes "$INSTALLED" "$expected"
}

@test "helper_invalid_utf8_refused" {
    # Item 5: a file that is not valid UTF-8 must not be silently altered by
    # decode/encode — refuse with exit 2 and write nothing.
    { printf '<!-- civiltekk:begin -->\n'; printf '# Working Rules\n\n- stale \xff rule\n'; printf '<!-- civiltekk:end -->\n'; } > "$INSTALLED"
    cp "$INSTALLED" "$WORK_DIR/before.md"
    run_merge --write
    [ "$status" -eq 2 ]
    assert_same_bytes "$INSTALLED" "$WORK_DIR/before.md"
}

@test "helper_kept_other_text_flagged" {
    # Item 7: kept user text without a heading is reported so setup can
    # mention it in the migration prompt.
    cp "$SHIPPED" "$INSTALLED"
    printf '\nplain user notes, keep me\n' >> "$INSTALLED"
    run_merge --write
    [ "$status" -eq 0 ]
    [[ "$output" == *'"keptOther":true'* ]]
    cp "$SHIPPED" "$INSTALLED"
    run_merge
    [ "$status" -eq 0 ]
    [[ "$output" == *'"keptOther":false'* ]]
}

@test "setup_dangling_symlink_warns_and_leaves_alone" {
    # Item 2 at setup level: the broken link is not a fresh install; the
    # deploy warns and moves on.
    fresh_config_dir
    local installed
    installed="$(installed_path)"
    ln -s "$WORK_DIR/nowhere.md" "$installed"
    run_config_setup "AUTO_ACCEPT=true; DRY_RUN=false"
    [ "$status" -eq 0 ]
    # Snapshot before the run-based checks: they clobber $output.
    local setup_output="$output"
    run test -L "$installed"
    [ "$status" -eq 0 ]
    run test -e "$WORK_DIR/nowhere.md"
    [ "$status" -eq 1 ]
    [[ "$setup_output" == *"left untouched"* ]]
}

@test "setup_backup_failure_leaves_file_alone" {
    # Item 6: without a real backup (outside dry run) nothing is written.
    fresh_config_dir
    local installed tail
    installed="$(installed_path)"
    tail="$WORK_DIR/tail.md"
    printf '\n## My Local\n\nkeep me\n' > "$tail"
    { printf '<!-- civiltekk:begin -->\n'; printf '# Working Rules\n\n- stale shipped rule\n'; printf '<!-- civiltekk:end -->\n'; cat "$tail"; } > "$installed"
    cp "$installed" "$WORK_DIR/before.md"
    run_config_setup "AUTO_ACCEPT=true; DRY_RUN=false; create_backup(){ :; }"
    [ "$status" -eq 0 ]
    local setup_output="$output"
    assert_same_bytes "$installed" "$WORK_DIR/before.md"
    [[ "$setup_output" == *"Backup of AGENTS.md failed"* ]]
}

@test "setup_write_failure_warns_and_continues_stale" {
    # Item 6: a failing helper --write warns instead of logging success, and
    # the deploy continues (no ERR-trap death).
    fresh_config_dir
    local installed tail
    installed="$(installed_path)"
    tail="$WORK_DIR/tail.md"
    printf '\n## My Local\n\nkeep me\n' > "$tail"
    { printf '<!-- civiltekk:begin -->\n'; printf '# Working Rules\n\n- stale shipped rule\n'; printf '<!-- civiltekk:end -->\n'; cat "$tail"; } > "$installed"
    cp "$installed" "$WORK_DIR/before.md"
    run_config_setup "AUTO_ACCEPT=true; DRY_RUN=false; node(){ local a; for a in \"\$@\"; do if [ \"\$a\" = --write ]; then return 1; fi; done; command node \"\$@\"; }"
    [ "$status" -eq 0 ]
    local setup_output="$output"
    assert_same_bytes "$installed" "$WORK_DIR/before.md"
    [[ "$setup_output" == *"left in its previous state"* ]]
}

@test "setup_write_failure_warns_and_continues_missing" {
    # Item 6: same for the fresh-install branch.
    fresh_config_dir
    local installed
    installed="$(installed_path)"
    run_config_setup "AUTO_ACCEPT=true; DRY_RUN=false; node(){ local a; for a in \"\$@\"; do if [ \"\$a\" = --write ]; then return 1; fi; done; command node \"\$@\"; }"
    [ "$status" -eq 0 ]
    local setup_output="$output"
    run test -e "$installed"
    [ "$status" -eq 1 ]
    [[ "$setup_output" == *"left untouched"* ]]
}

@test "setup_unmarked_keeps_other_text_message" {
    # Item 7: the migration prompt mentions kept text without a heading.
    fresh_config_dir
    local installed
    installed="$(installed_path)"
    printf 'my plain preamble, no heading\n\n' > "$installed"
    cat "$OLD_SHIPPED" >> "$installed"
    run_config_setup "AUTO_ACCEPT=true; DRY_RUN=false"
    [ "$status" -eq 0 ]
    [[ "$output" == *"Keeps your other text"* ]]
}

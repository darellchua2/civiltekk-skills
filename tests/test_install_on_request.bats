#!/usr/bin/env bats

# Install-on-request default (#815): a default, --quick or --skills-only run
# installs NO skills or subagents — it refreshes what a previous run installed
# (`init.mjs update --prune`) and nothing more. `--all` installs the full
# catalog; `--select` replaces the blanket deploy with the picker steps
# (pinned in test_select_items.bats). Plugins and config still deploy by
# default. Real entry-point runs (main) with a throwaway HOME, stubbed the
# way test_skills_only_parity.bats / test_headless_default.bats stub them
# (dependency + opencode + network probes only).

REPO="$(cd "$(dirname "$BATS_TEST_FILENAME")/.." && pwd)"
SETUP_SH="${REPO}/deploy/setup.sh"
INIT="node ${REPO}/installer/init.mjs"
OC_REL=".config/opencode"

setup() {
    TEST_HOME="$(mktemp -d)"
    export HOME="$TEST_HOME"
}

teardown() {
    rm -rf "$TEST_HOME"
}

# Real run of setup.sh's main with the CI-sandbox stubs. Args pass through.
run_setup() {
    local home="$1"; shift
    HOME="$home" bash -c "
        source '${SETUP_SH}' >/dev/null 2>&1
        trap - ERR
        check_dependencies(){ return 0; }; command_exists(){ return 0; }
        validate_opencode_install(){ return 0; }; check_network(){ return 0; }
        main $*
    " </dev/null
}

no_content_on_disk() {
    local oc="$1/${OC_REL}"
    [ -z "$(find "${oc}/skills" -name 'SKILL.md' 2>/dev/null)" ] \
        && [ -z "$(find "${oc}/agents" -maxdepth 1 -name '*.md' 2>/dev/null)" ]
}

# ── fresh runs: none of the three config-deploy modes installs content ──────

@test "fresh_default_headless_run_installs_no_content_but_deploys_config_agents_md_plugins" {
    run run_setup "$TEST_HOME"
    [ "$status" -eq 0 ]
    [[ "$output" == *"No TTY detected"* ]]
    no_content_on_disk "$TEST_HOME"
    [ -f "$TEST_HOME/${OC_REL}/opencode.json" ]
    [ -f "$TEST_HOME/${OC_REL}/AGENTS.md" ]
    [ -n "$(ls "$TEST_HOME/${OC_REL}/plugins" 2>/dev/null)" ]
}

@test "fresh_quick_run_installs_no_content" {
    run run_setup "$TEST_HOME" --quick --yes
    [ "$status" -eq 0 ]
    no_content_on_disk "$TEST_HOME"
    [ -f "$TEST_HOME/${OC_REL}/opencode.json" ]
    [ -f "$TEST_HOME/${OC_REL}/AGENTS.md" ]
    [ -n "$(ls "$TEST_HOME/${OC_REL}/plugins" 2>/dev/null)" ]
    # Output truth (#815 1.3): when nothing is installed the run says so and
    # names the three ways to add items — it must not claim catalog agents.
    [[ "$output" == *"--select"* ]]
    [[ "$output" == *"--all"* ]]
    [[ "$output" == *"npx github:darellchua2/civiltekk-opencode-claude-skills add <name>"* ]]
    ! echo "$output" | grep -qE 'Configured [0-9]+ agents:'
    ! echo "$output" | grep -q 'build (default)'
}

@test "fresh_skills_only_run_installs_no_content" {
    run run_setup "$TEST_HOME" --skills-only --yes
    [ "$status" -eq 0 ]
    no_content_on_disk "$TEST_HOME"
    [ -f "$TEST_HOME/${OC_REL}/opencode.json" ]
    [ -n "$(ls "$TEST_HOME/${OC_REL}/plugins" 2>/dev/null)" ]
}

# ── --all: the full catalog ─────────────────────────────────────────────────

@test "all_flag_installs_every_registry_entry" {
    run run_setup "$TEST_HOME" --skills-only --yes --all
    [ "$status" -eq 0 ]
    python3 - "$TEST_HOME/${OC_REL}/.skill-manifest.json" "${REPO}/installer/registry.json" <<'EOF'
import json, sys
m = json.load(open(sys.argv[1]))
reg = json.load(open(sys.argv[2]))
entries = m.get("entries", {})
agents = [n for n, e in entries.items() if e["type"] == "agent"]
skills = [n for n, e in entries.items() if e["type"] == "skill"]
assert len(agents) == len(reg["agents"]), f"agents {len(agents)} != registry {len(reg['agents'])}"
assert len(skills) == len(reg["skills"]), f"skills {len(skills)} != registry {len(reg['skills'])}"
EOF
    [ -f "$TEST_HOME/${OC_REL}/agents/code-review-subagent.md" ]
    [ -f "$TEST_HOME/${OC_REL}/skills/tdd-workflow-skill/SKILL.md" ]
}

# ── re-runs: update installed items, never restore deleted ones ────────────

@test "rerun_refreshes_source_changed_item_and_never_restores_deleted_one" {
    # Two items installed by a prior run; one's stored hash is stale (a source
    # change between deploys) and one was deleted from disk outside the
    # installer. A normal re-run refreshes the first, does NOT restore the
    # second, and adds nothing else.
    $INIT add code-principles-skill --no-deps --yes >/dev/null 2>&1
    $INIT add unslop-skill --no-deps --yes >/dev/null 2>&1
    local oc="$TEST_HOME/${OC_REL}"
    printf '\nhand-added junk line\n' >> "${oc}/skills/code-principles-skill/SKILL.md"
    python3 - "${oc}/.skill-manifest.json" <<'EOF'
import json, sys
p = sys.argv[1]
m = json.load(open(p))
# stale stored hash -> update must re-copy from source (refresh the item)
m["entries"]["code-principles-skill"]["targets"]["opencode"] = "sha256:" + "0" * 64
json.dump(m, open(p, "w"))
EOF
    rm -rf "${oc}/skills/unslop-skill"

    run run_setup "$TEST_HOME" --skills-only --yes
    [ "$status" -eq 0 ]
    # refreshed: the hand-edit is gone (bytes match the repo source again)
    cmp -s "${oc}/skills/code-principles-skill/SKILL.md" "${REPO}/skills/code-principles-skill/SKILL.md"
    # deleted item: not restored, record kept (update reports it as missing)
    [ ! -d "${oc}/skills/unslop-skill" ]
    grep -q '"unslop-skill"' "${oc}/.skill-manifest.json"
    # nothing else added
    python3 - "${oc}/.skill-manifest.json" <<'EOF'
import json, sys
m = json.load(open(sys.argv[1]))
assert len(m["entries"]) == 2, f"unexpected entry growth: {sorted(m['entries'])}"
EOF
    [[ "$output" == *"--uninstall missing"* ]]
}

@test "rerun_prunes_registry_removed_entries" {
    $INIT add unslop-skill --no-deps --yes >/dev/null 2>&1
    local oc="$TEST_HOME/${OC_REL}"
    planted="${oc}/agents/office-document-primary-agent.md"
    mkdir -p "$(dirname "$planted")"
    printf -- '---\ndescription: planted stale agent\n---\nstale\n' > "$planted"
    python3 - "${oc}/.skill-manifest.json" <<'EOF'
import json, sys, hashlib
p = sys.argv[1]
m = json.load(open(p))
h = "sha256:" + hashlib.sha256(b"stale").hexdigest()
m["entries"]["office-document-primary-agent"] = {"type": "agent", "targets": {"opencode": h}}
json.dump(m, open(p, "w"))
EOF
    run run_setup "$TEST_HOME" --skills-only --yes
    [ "$status" -eq 0 ]
    [ ! -f "$planted" ]
    run grep -q 'office-document-primary-agent' "${oc}/.skill-manifest.json"
    [ "$status" -eq 1 ]
    # live item survives
    [ -d "${oc}/skills/unslop-skill" ]
}

# ── retired catalog entries (#822): a pre-retirement install converges ─────

@test "rerun_prunes_retired_names_reports_them_and_keeps_a_snapshot" {
    # Install state left by a pre-#822 version: the manifest still lists the
    # two retired skills and the retired subagent, with their files on disk.
    # A re-run must converge without error, NAME what it removed (never a
    # silent delete), and keep the pre-prune snapshot deploy_content makes.
    $INIT add unslop-skill --no-deps --yes >/dev/null 2>&1
    local oc="$TEST_HOME/${OC_REL}"
    mkdir -p "${oc}/skills/opencode-repo-setup-skill"
    printf -- '---\nname: opencode-repo-setup-skill\n---\nold copy\n' > "${oc}/skills/opencode-repo-setup-skill/SKILL.md"
    printf -- '---\ndescription: old copy\n---\n' > "${oc}/agents/opencode-v2-migration-subagent.md"
    python3 - "${oc}/.skill-manifest.json" <<'EOF'
import json, sys, hashlib
p = sys.argv[1]
m = json.load(open(p))
h = "sha256:" + hashlib.sha256(b"old copy").hexdigest()
for name, t in [("opencode-repo-setup-skill", "skill"), ("opencode-v2-migration-subagent", "agent")]:
    m["entries"][name] = {"type": t, "targets": {"opencode": h}}
    m.setdefault("skills" if t == "skill" else "agents", []).append(name)
json.dump(m, open(p, "w"))
EOF
    run run_setup "$TEST_HOME" --skills-only --yes
    [ "$status" -eq 0 ]
    # reported, not silent: the update pass names the registry-removed entries
    [[ "$output" == *'registry-removed (present locally): opencode-repo-setup-skill, opencode-v2-migration-subagent'* ]]
    [[ "$output" == *'pruned: opencode-repo-setup-skill, opencode-v2-migration-subagent'* ]]
    # converged: installed files and manifest rows are gone
    [ ! -e "${oc}/skills/opencode-repo-setup-skill" ]
    [ ! -e "${oc}/agents/opencode-v2-migration-subagent.md" ]
    run grep -q 'opencode-repo-setup-skill\|opencode-v2-migration-subagent' "${oc}/.skill-manifest.json"
    [ "$status" -eq 1 ]
    # the live entry added above survives untouched
    [ -d "${oc}/skills/unslop-skill" ]
    # recoverable: deploy_content snapshotted the copies before pruning
    local snap
    snap="$(find "$TEST_HOME" -maxdepth 3 -type d -name content-backup | head -1)"
    [ -n "$snap" ]
    [ -f "${snap}/skills/opencode-repo-setup-skill/SKILL.md" ]
    [ -f "${snap}/agents/opencode-v2-migration-subagent.md" ]
}

@test "rerun_prunes_retired_linting_subagent_reports_and_snapshots" {
    # Install state left by a pre-#832 version: the manifest still lists the
    # retired linting subagent, with its file on disk. A re-run must converge
    # without error, NAME what it removed, and keep the pre-prune snapshot
    # deploy_content makes.
    $INIT add unslop-skill --no-deps --yes >/dev/null 2>&1
    local oc="$TEST_HOME/${OC_REL}"
    printf -- '---\ndescription: old copy\n---\nold copy\n' > "${oc}/agents/linting-subagent.md"
    python3 - "${oc}/.skill-manifest.json" <<'EOF'
import json, sys, hashlib
p = sys.argv[1]
m = json.load(open(p))
h = "sha256:" + hashlib.sha256(b"old copy").hexdigest()
m["entries"]["linting-subagent"] = {"type": "agent", "targets": {"opencode": h}}
m.setdefault("agents", []).append("linting-subagent")
json.dump(m, open(p, "w"))
EOF
    run run_setup "$TEST_HOME" --skills-only --yes
    [ "$status" -eq 0 ]
    # reported, not silent: the update pass names the registry-removed entry
    [[ "$output" == *'registry-removed (present locally): linting-subagent'* ]]
    [[ "$output" == *'pruned: linting-subagent'* ]]
    # converged: installed file and manifest row are gone
    [ ! -e "${oc}/agents/linting-subagent.md" ]
    run grep -q 'linting-subagent' "${oc}/.skill-manifest.json"
    [ "$status" -eq 1 ]
    # the live entry added above survives untouched
    [ -d "${oc}/skills/unslop-skill" ]
    # recoverable: deploy_content snapshotted the copy before pruning
    local snap
    snap="$(find "$TEST_HOME" -maxdepth 3 -type d -name content-backup | head -1)"
    [ -n "$snap" ]
    [ -f "${snap}/agents/linting-subagent.md" ]
}

@test "freshly_deployed_config_carries_no_retired_allow_rules" {
    # The config (re)write is where a stale skill allow rule is dropped: the
    # shipped source must not name the retired skills, so every fresh copy
    # and accepted overwrite deploys without them.
    run run_setup "$TEST_HOME" --skills-only --yes
    [ "$status" -eq 0 ]
    [ -f "$TEST_HOME/${OC_REL}/opencode.json" ]
    run grep -qE 'opencode-repo-setup-skill|opencode-v2-migration-skill' "$TEST_HOME/${OC_REL}/opencode.json"
    [ "$status" -eq 1 ]
}

# ── dry-run writes nothing ──────────────────────────────────────────────────

@test "dry_run_on_fresh_home_writes_nothing" {
    run run_setup "$TEST_HOME" --skills-only --yes --dry-run
    [ "$status" -eq 0 ]
    no_content_on_disk "$TEST_HOME"
    [ ! -f "$TEST_HOME/${OC_REL}/.skill-manifest.json" ]
    [ ! -d "$TEST_HOME/${OC_REL}/plugins" ]
}

@test "dry_run_neither_refreshes_nor_restores" {
    $INIT add code-principles-skill --no-deps --yes >/dev/null 2>&1
    local oc="$TEST_HOME/${OC_REL}"
    printf '\nhand-added junk line\n' >> "${oc}/skills/code-principles-skill/SKILL.md"
    python3 - "${oc}/.skill-manifest.json" <<'EOF'
import json, sys
p = sys.argv[1]
m = json.load(open(p))
m["entries"]["code-principles-skill"]["targets"]["opencode"] = "sha256:" + "0" * 64
json.dump(m, open(p, "w"))
EOF
    rm -rf "${oc}/skills/unslop-skill-x" 2>/dev/null || true
    mv "${oc}/skills/code-principles-skill" "${oc}/skills/.kept"

    run run_setup "$TEST_HOME" --skills-only --yes --dry-run
    [ "$status" -eq 0 ]
    # junk untouched (no refresh), nothing re-created on disk
    grep -q 'hand-added junk line' "${oc}/skills/.kept/SKILL.md"
    [ -z "$(find "${oc}/skills" -mindepth 1 -maxdepth 1 ! -name '.kept' 2>/dev/null)" ]
    [ -z "$(find "${oc}/agents" -maxdepth 1 -name '*.md' 2>/dev/null)" ]
}

# ── degenerate manifests: no error, nothing restored, truthful output ──────

@test "manifest_listing_nothing_is_a_clean_noop" {
    local oc="$TEST_HOME/${OC_REL}"
    mkdir -p "$oc"
    printf '{"generatedAt":"2026-01-01T00:00:00.000Z","tool":"opencode-skill","agents":[],"skills":[],"entries":{}}\n' > "${oc}/.skill-manifest.json"
    run run_setup "$TEST_HOME" --skills-only --yes
    [ "$status" -eq 0 ]
    no_content_on_disk "$TEST_HOME"
    [[ "$output" == *"update complete: updated 0"* ]]
}

@test "manifest_whose_files_are_all_gone_reports_missing_and_restores_nothing" {
    $INIT add unslop-skill --no-deps --yes >/dev/null 2>&1
    $INIT add code-review-subagent --no-deps --yes >/dev/null 2>&1
    local oc="$TEST_HOME/${OC_REL}"
    rm -rf "${oc}/skills" "${oc}/agents"

    run run_setup "$TEST_HOME" --skills-only --yes
    [ "$status" -eq 0 ]
    no_content_on_disk "$TEST_HOME"
    # nothing restored; records kept; the run says how to clear stale records
    grep -q '"unslop-skill"' "${oc}/.skill-manifest.json"
    grep -q '"code-review-subagent"' "${oc}/.skill-manifest.json"
    [[ "$output" == *"missing"* ]]
    [[ "$output" == *"--uninstall missing"* ]]
}

# ── --all conflicts (same style as --enable-pack) ───────────────────────────

assert_conflict() {
    run bash -c "cd '${REPO}' && source deploy/setup.sh >/dev/null 2>&1; trap - ERR; INSTALL_ALL=true; $1; validate_mode_conflicts"
    [ "$status" -eq 1 ]
}

@test "all_conflicts_with_select" {
    assert_conflict 'SELECT_ITEMS=true'
}

@test "all_conflicts_with_every_no_content_mode" {
    assert_conflict 'UPDATE_ONLY=true'
    assert_conflict 'MODELS_ONLY=true'
    assert_conflict 'MIGRATE_ONLY=true'
    assert_conflict 'ROLLBACK_MODE=true'
    assert_conflict 'UNINSTALL_MODE=true'
    assert_conflict 'CHECK_UPDATE_ONLY=true'
    assert_conflict 'PEONPING_ONLY=true'
    assert_conflict 'INSTALL_DESKTOP=true'
    assert_conflict 'DOCTOR_ONLY=true'
    assert_conflict 'LIST_ITEMS=true'
}

@test "all_is_allowed_on_config_deploy_bases" {
    run bash -c "cd '${REPO}' && source deploy/setup.sh >/dev/null 2>&1; trap - ERR; INSTALL_ALL=true; validate_mode_conflicts"
    [ "$status" -eq 0 ]
    run bash -c "cd '${REPO}' && source deploy/setup.sh >/dev/null 2>&1; trap - ERR; INSTALL_ALL=true; SKILLS_ONLY=true; validate_mode_conflicts"
    [ "$status" -eq 0 ]
    run bash -c "cd '${REPO}' && source deploy/setup.sh >/dev/null 2>&1; trap - ERR; INSTALL_ALL=true; QUICK_SETUP=true; validate_mode_conflicts"
    [ "$status" -eq 0 ]
    # the flag parses
    run bash -c "cd '${REPO}' && source deploy/setup.sh >/dev/null 2>&1; trap - ERR; parse_arguments --all; echo \"\${INSTALL_ALL}\""
    [ "$status" -eq 0 ]
    [ "$output" = "true" ]
}

#!/usr/bin/env bats

# User model preservation (#823). Setup must not overwrite the models a user
# chose: the resolver's config patch keeps the pre-run value of every model
# slot (top-level `model`, `agents.explore.model`, `agents.general.model`)
# unless an explicit choice (project map, --provider preset, models.json)
# overrides it, and falls back to the repo default only when nothing is set.
# A config setup.sh replaces (accepted overwrite) is captured by setup_config
# before the stock copy and handed to the resolver via --keep-models-from.
# Real entry-point runs with a throwaway HOME, stubbed the way
# test_install_on_request.bats stubs them (dependency + opencode + network
# probes only); resolver-level cases call resolve-models.mjs directly, which
# is also where the kept path is exercised without setup.sh in the middle.

REPO="$(cd "$(dirname "$BATS_TEST_FILENAME")/.." && pwd)"
SETUP_SH="${REPO}/deploy/setup.sh"
RESOLVER="${REPO}/installer/resolve-models.mjs"
TIERS="${REPO}/installer/agent-tiers.json"
DEFAULT_MAP="${REPO}/installer/models.default.json"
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

# Real run that answers the config-overwrite prompt with "y" (default is "n",
# so --yes alone never exercises the accepted-overwrite path). Later prompts,
# if any, also get "y" — the only default-no prompt is the overwrite one.
run_setup_accepting_overwrite() {
    local home="$1"; shift
    HOME="$home" bash -c "
        source '${SETUP_SH}' >/dev/null 2>&1
        trap - ERR
        check_dependencies(){ return 0; }; command_exists(){ return 0; }
        validate_opencode_install(){ return 0; }; check_network(){ return 0; }
        main $*
    " <<< "$(printf 'y\ny\ny\n')"
}

# Seed a live config on stdin (heredoc).
seed_config() {
    mkdir -p "$TEST_HOME/${OC_REL}"
    cat > "$TEST_HOME/${OC_REL}/opencode.json"
}

# Read a slot out of a JSON file. Prints <absent> for a missing slot so a
# deleted key can be told from an empty string.
json_get() {
    node -e '
      const fs = require("fs");
      const c = JSON.parse(fs.readFileSync(process.argv[1], "utf8"));
      const v = eval(process.argv[2]);
      process.stdout.write(v === undefined ? "<absent>" : (typeof v === "string" ? v : JSON.stringify(v)));
    ' "$1" "$2"
}

# The model resolver as setup runs it for the deployed config, with no agent
# files. First arg is the config-dest; the rest pass through.
resolve_onto() {
    node "$RESOLVER" \
        --tiers "$TIERS" \
        --default-map "$DEFAULT_MAP" \
        --config-dest "$1" \
        "${@:2}"
}

# ── resolver-level: the kept path (no --config-src; the live config wins) ───

@test "resolver_kept_config_keeps_unknown_models_in_all_three_slots" {
    local cfg="$TEST_HOME/${OC_REL}/opencode.json"
    seed_config <<'JSON'
{
  "model": "acme/rocket-1",
  "custom_user_key": "keep-me",
  "agents": {
    "explore": { "model": "acme/rocket-2", "permissions": [{ "action": "read", "resource": "*", "effect": "allow" }] },
    "general": { "model": "acme/rocket-3", "permissions": [{ "action": "read", "resource": "*", "effect": "allow" }] }
  }
}
JSON
    run resolve_onto "$cfg"
    [ "$status" -eq 0 ]
    [ "$(json_get "$cfg" 'c.model')" = "acme/rocket-1" ]
    [ "$(json_get "$cfg" 'c.agents.explore.model')" = "acme/rocket-2" ]
    [ "$(json_get "$cfg" 'c.agents.general.model')" = "acme/rocket-3" ]
    [ "$(json_get "$cfg" 'c.custom_user_key')" = "keep-me" ]
    [ "$(json_get "$cfg" 'c.agents.explore.permissions[0].effect')" = "allow" ]
}

@test "resolver_kept_config_object_form_model_survives_untouched" {
    local cfg="$TEST_HOME/${OC_REL}/opencode.json"
    seed_config <<'JSON'
{
  "agents": {
    "general": { "model": { "providerID": "acme", "model": "rocket-3", "variant": "max" } }
  }
}
JSON
    run resolve_onto "$cfg"
    [ "$status" -eq 0 ]
    [ "$(json_get "$cfg" 'c.agents.general.model')" = '{"providerID":"acme","model":"rocket-3","variant":"max"}' ]
}

@test "resolver_second_run_changes_nothing" {
    local cfg="$TEST_HOME/${OC_REL}/opencode.json"
    seed_config <<'JSON'
{
  "model": "acme/rocket-1",
  "agents": {
    "explore": { "model": "acme/rocket-2" },
    "general": { "model": "acme/rocket-3" }
  }
}
JSON
    run resolve_onto "$cfg"
    [ "$status" -eq 0 ]
    cp "$cfg" "$TEST_HOME/after-first.json"
    run resolve_onto "$cfg"
    [ "$status" -eq 0 ]
    cmp -s "$TEST_HOME/after-first.json" "$cfg"
}

@test "resolver_explicit_project_map_overrides_all_three_slots" {
    local cfg="$TEST_HOME/${OC_REL}/opencode.json"
    seed_config <<'JSON'
{
  "model": "acme/rocket-1",
  "agents": { "explore": { "model": "acme/rocket-2" }, "general": { "model": "acme/rocket-3" } }
}
JSON
    local map="$TEST_HOME/project-models.json"
    cat > "$map" <<'JSON'
{
  "primary": "zai-coding-plan/glm-5.4",
  "tiers": { "fast": "acme/fast-1", "reasoning": "acme/reasoning-1" }
}
JSON
    run resolve_onto "$cfg" --project-map "$map"
    [ "$status" -eq 0 ]
    [ "$(json_get "$cfg" 'c.model')" = "zai-coding-plan/glm-5.4" ]
    [ "$(json_get "$cfg" 'c.agents.explore.model')" = "acme/fast-1" ]
    [ "$(json_get "$cfg" 'c.agents.general.model')" = "acme/reasoning-1" ]
}

@test "resolver_user_models_json_with_invented_model_overrides" {
    local cfg="$TEST_HOME/${OC_REL}/opencode.json"
    seed_config <<'JSON'
{ "agents": { "general": { "model": "acme/rocket-3" } } }
JSON
    local map="$TEST_HOME/models.json"
    cat > "$map" <<'JSON'
{ "tiers": { "reasoning": "acme/invented-1" } }
JSON
    run resolve_onto "$cfg" --user-map "$map"
    [ "$status" -eq 0 ]
    [ "$(json_get "$cfg" 'c.agents.general.model')" = "acme/invented-1" ]
}

@test "resolver_provider_preset_overrides_kept_models" {
    local cfg="$TEST_HOME/${OC_REL}/opencode.json"
    seed_config <<'JSON'
{
  "model": "acme/rocket-1",
  "agents": { "explore": { "model": "acme/rocket-2" }, "general": { "model": "acme/rocket-3" } }
}
JSON
    run resolve_onto "$cfg" --provider anthropic --presets "$REPO/installer/provider-presets.json"
    [ "$status" -eq 0 ]
    [ "$(json_get "$cfg" 'c.agents.explore.model')" = "$(json_get "$REPO/installer/provider-presets.json" 'c.anthropic.tiers.fast')" ]
    [ "$(json_get "$cfg" 'c.agents.general.model')" = "$(json_get "$REPO/installer/provider-presets.json" 'c.anthropic.tiers.reasoning')" ]
    [ "$(json_get "$cfg" 'c.model')" = "$(json_get "$REPO/installer/provider-presets.json" 'c.anthropic.primary')" ]
}

@test "resolver_fresh_install_gets_defaults_and_no_top_level_model" {
    local cfg="$TEST_HOME/${OC_REL}/opencode.json"
    run resolve_onto "$cfg" --config-src "$REPO/deploy/opencode.json"
    [ "$status" -eq 0 ]
    [ -f "$cfg" ]
    [ "$(json_get "$cfg" 'c.agents.explore.model')" = "$(json_get "$DEFAULT_MAP" 'c.tiers.fast')" ]
    [ "$(json_get "$cfg" 'c.agents.general.model')" = "$(json_get "$DEFAULT_MAP" 'c.tiers.reasoning')" ]
    [ "$(json_get "$cfg" 'c.model')" = "<absent>" ]
}

# ── resolver-level: the accepted-overwrite path (--keep-models-from) ────────

@test "resolver_overwrite_path_keeps_the_captured_models" {
    # setup_config captures the outgoing config's slots before the stock copy;
    # the resolver applies them unless an explicit choice wins. The stock
    # source provides the base the way setup.sh's copy does.
    local cfg="$TEST_HOME/${OC_REL}/opencode.json"
    local capture="$TEST_HOME/keep-models.json"
    cat > "$capture" <<'JSON'
{
  "model": "acme/rocket-1",
  "explore": "acme/rocket-2",
  "general": "acme/rocket-3"
}
JSON
    run resolve_onto "$cfg" --config-src "$REPO/deploy/opencode.json" --keep-models-from "$capture"
    [ "$status" -eq 0 ]
    [ "$(json_get "$cfg" 'c.model')" = "acme/rocket-1" ]
    [ "$(json_get "$cfg" 'c.agents.explore.model')" = "acme/rocket-2" ]
    [ "$(json_get "$cfg" 'c.agents.general.model')" = "acme/rocket-3" ]
    # Non-model fields come from the stock source, not the capture.
    [ "$(json_get "$cfg" 'c.agents.explore.permissions[0].effect')" = "allow" ]
}

@test "resolver_overwrite_path_explicit_choice_still_wins_over_capture" {
    local cfg="$TEST_HOME/${OC_REL}/opencode.json"
    local capture="$TEST_HOME/keep-models.json"
    local map="$TEST_HOME/models.json"
    printf '{"model":"acme/rocket-1","explore":"acme/rocket-2","general":"acme/rocket-3"}' > "$capture"
    printf '{"tiers":{"reasoning":"acme/invented-1"}}' > "$map"
    run resolve_onto "$cfg" --config-src "$REPO/deploy/opencode.json" \
        --keep-models-from "$capture" --user-map "$map"
    [ "$status" -eq 0 ]
    [ "$(json_get "$cfg" 'c.agents.general.model')" = "acme/invented-1" ]
    # Slots the explicit choice does not cover stay kept.
    [ "$(json_get "$cfg" 'c.model')" = "acme/rocket-1" ]
    [ "$(json_get "$cfg" 'c.agents.explore.model')" = "acme/rocket-2" ]
}

# ── real setup.sh runs ───────────────────────────────────────────────────────

@test "setup_rerun_keeps_unknown_models_in_an_existing_config" {
    seed_config <<'JSON'
{
  "model": "acme/rocket-1",
  "agents": {
    "explore": { "model": "acme/rocket-2" },
    "general": { "model": "acme/rocket-3" }
  }
}
JSON
    run run_setup "$TEST_HOME" --skills-only --yes
    [ "$status" -eq 0 ]
    local cfg="$TEST_HOME/${OC_REL}/opencode.json"
    [ "$(json_get "$cfg" 'c.model')" = "acme/rocket-1" ]
    [ "$(json_get "$cfg" 'c.agents.explore.model')" = "acme/rocket-2" ]
    [ "$(json_get "$cfg" 'c.agents.general.model')" = "acme/rocket-3" ]
}

@test "setup_rerun_twice_changes_nothing" {
    seed_config <<'JSON'
{
  "model": "acme/rocket-1",
  "agents": { "explore": { "model": "acme/rocket-2" }, "general": { "model": "acme/rocket-3" } }
}
JSON
    run run_setup "$TEST_HOME" --skills-only --yes
    [ "$status" -eq 0 ]
    cp "$TEST_HOME/${OC_REL}/opencode.json" "$TEST_HOME/after-first.json"
    run run_setup "$TEST_HOME" --skills-only --yes
    [ "$status" -eq 0 ]
    cmp -s "$TEST_HOME/after-first.json" "$TEST_HOME/${OC_REL}/opencode.json"
}

@test "setup_models_only_keeps_user_models" {
    seed_config <<'JSON'
{
  "model": "acme/rocket-1",
  "agents": { "explore": { "model": "acme/rocket-2" }, "general": { "model": "acme/rocket-3" } }
}
JSON
    run run_setup "$TEST_HOME" --models-only --yes
    [ "$status" -eq 0 ]
    local cfg="$TEST_HOME/${OC_REL}/opencode.json"
    [ "$(json_get "$cfg" 'c.model')" = "acme/rocket-1" ]
    [ "$(json_get "$cfg" 'c.agents.explore.model')" = "acme/rocket-2" ]
    [ "$(json_get "$cfg" 'c.agents.general.model')" = "acme/rocket-3" ]
}

@test "setup_models_json_override_applies_over_a_kept_config" {
    seed_config <<'JSON'
{
  "model": "acme/rocket-1",
  "agents": { "explore": { "model": "acme/rocket-2" }, "general": { "model": "acme/rocket-3" } }
}
JSON
    cat > "$TEST_HOME/${OC_REL}/models.json" <<'JSON'
{ "tiers": { "reasoning": "acme/invented-1" } }
JSON
    run run_setup "$TEST_HOME" --skills-only --yes
    [ "$status" -eq 0 ]
    local cfg="$TEST_HOME/${OC_REL}/opencode.json"
    [ "$(json_get "$cfg" 'c.agents.general.model')" = "acme/invented-1" ]
    # Slots the override does not cover stay kept.
    [ "$(json_get "$cfg" 'c.model')" = "acme/rocket-1" ]
    [ "$(json_get "$cfg" 'c.agents.explore.model')" = "acme/rocket-2" ]
}

@test "setup_accepted_overwrite_keeps_the_previous_models" {
    seed_config <<'JSON'
{
  "model": "acme/rocket-1",
  "agents": { "explore": { "model": "acme/rocket-2" }, "general": { "model": "acme/rocket-3" } }
}
JSON
    run run_setup_accepting_overwrite "$TEST_HOME" --skills-only
    [ "$status" -eq 0 ]
    local cfg="$TEST_HOME/${OC_REL}/opencode.json"
    [ "$(json_get "$cfg" 'c.model')" = "acme/rocket-1" ]
    [ "$(json_get "$cfg" 'c.agents.explore.model')" = "acme/rocket-2" ]
    [ "$(json_get "$cfg" 'c.agents.general.model')" = "acme/rocket-3" ]
    # Non-model fields come back from the stock source (the copy happened).
    [ "$(json_get "$cfg" 'c.agents.explore.permissions[0].effect')" = "allow" ]
}

@test "setup_fresh_install_gets_default_models_and_no_top_level_model" {
    run run_setup "$TEST_HOME" --skills-only --yes
    [ "$status" -eq 0 ]
    local cfg="$TEST_HOME/${OC_REL}/opencode.json"
    [ "$(json_get "$cfg" 'c.agents.explore.model')" = "$(json_get "$DEFAULT_MAP" 'c.tiers.fast')" ]
    [ "$(json_get "$cfg" 'c.agents.general.model')" = "$(json_get "$DEFAULT_MAP" 'c.tiers.reasoning')" ]
    [ "$(json_get "$cfg" 'c.model')" = "<absent>" ]
}

@test "setup_declined_overwrite_leaves_an_unparsable_config_untouched" {
    mkdir -p "$TEST_HOME/${OC_REL}"
    printf '{ this is not json' > "$TEST_HOME/${OC_REL}/opencode.json"
    # --yes declines the overwrite (default n), so the file is never replaced.
    # The resolver cannot patch a config it cannot parse (pre-existing fatal),
    # but the safety property is that nothing replaced or rewrote the file.
    run run_setup "$TEST_HOME" --skills-only --yes
    grep -q '{ this is not json' "$TEST_HOME/${OC_REL}/opencode.json"
}

@test "setup_accepted_overwrite_of_unparsable_config_warns_and_does_not_guess" {
    mkdir -p "$TEST_HOME/${OC_REL}"
    printf '{ this is not json' > "$TEST_HOME/${OC_REL}/opencode.json"
    run run_setup_accepting_overwrite "$TEST_HOME" --skills-only
    [ "$status" -eq 0 ]
    # The junk config was replaced (accepted overwrite), the capture warned,
    # and the deployed file is the stock base with defaults — no invention.
    local cfg="$TEST_HOME/${OC_REL}/opencode.json"
    [ "$(json_get "$cfg" 'c.agents.general.model')" = "$(json_get "$DEFAULT_MAP" 'c.tiers.reasoning')" ]
    [ "$(json_get "$cfg" 'c.model')" = "<absent>" ]
}

# ── phase 2 (#823): the repo model list is gone — no model is rejected ──────

@test "setup_kept_config_with_an_unknown_zai_model_completes_unchanged" {
    # The literal ticket repro: `zai-coding-plan/glm-5.4` (a model this repo's
    # list never knew) in a kept config used to end the run with
    # '"glm-5.4" NOT exposed by provider "zai-coding-plan"' and
    # "Critical step failed: Deploy agents". OpenCode and the provider decide
    # what is valid now; the run completes and all three slots survive.
    # The seed mirrors a real user config — a shipped copy with only the
    # models changed — so the lean skill-profile typo guard (which needs the
    # shipped skill allows) does not fire for reasons unrelated to #823.
    node -e '
      const fs = require("fs");
      const strip = (t) => t.replace(/^[ \t]*"\$comment"[ \t]*:.*$(\r?\n)?/gm, "");
      const cfg = JSON.parse(strip(fs.readFileSync(process.argv[1], "utf8")));
      cfg.model = "zai-coding-plan/glm-5.4";
      cfg.agents.explore.model = "zai-coding-plan/glm-5.4";
      cfg.agents.general.model = "zai-coding-plan/glm-5.4";
      fs.mkdirSync(process.argv[2], { recursive: true });
      fs.writeFileSync(process.argv[2] + "/opencode.json", JSON.stringify(cfg, null, 2) + "\n");
    ' "$REPO/deploy/opencode.json" "$TEST_HOME/${OC_REL}"
    run run_setup "$TEST_HOME" --skills-only --yes --dry-run
    [ "$status" -eq 0 ]
    ! echo "$output" | grep -q "NOT exposed by provider"
    ! echo "$output" | grep -q "Critical step failed"
    run run_setup "$TEST_HOME" --skills-only --yes
    [ "$status" -eq 0 ]
    local cfg="$TEST_HOME/${OC_REL}/opencode.json"
    [ "$(json_get "$cfg" 'c.model')" = "zai-coding-plan/glm-5.4" ]
    [ "$(json_get "$cfg" 'c.agents.explore.model')" = "zai-coding-plan/glm-5.4" ]
    [ "$(json_get "$cfg" 'c.agents.general.model')" = "zai-coding-plan/glm-5.4" ]
}

@test "setup_provider_and_models_json_accept_models_the_repo_never_knew" {
    # Explicit choices must apply regardless of the model, including ones this
    # repo has never heard of.
    mkdir -p "$TEST_HOME/${OC_REL}"
    cat > "$TEST_HOME/${OC_REL}/models.json" <<'JSON'
{ "primary": "future-provider/future-model", "tiers": { "fast": "future-provider/future-fast" } }
JSON
    run run_setup "$TEST_HOME" --skills-only --yes
    [ "$status" -eq 0 ]
    local cfg="$TEST_HOME/${OC_REL}/opencode.json"
    [ "$(json_get "$cfg" 'c.model')" = "future-provider/future-model" ]
    [ "$(json_get "$cfg" 'c.agents.explore.model')" = "future-provider/future-fast" ]
}

@test "removed_provider_models_option_fails_as_unknown" {
    # The strings are split so this file itself stays free of the removed
    # option names (the removal gate greps the tree for them verbatim).
    local removed_flag="--provider-""models"
    run bash -c "export HOME='$TEST_HOME'; source '$SETUP_SH' >/dev/null 2>&1; parse_arguments ${removed_flag} x" </dev/null
    [ "$status" -ne 0 ]
    [[ "$output" == *"Unknown option"* ]]
}

@test "removed_check_catalog_option_fails_as_unknown" {
    local removed_flag="--check-""catalog"
    local removed_sub="check-""catalog"
    run bash -c "export HOME='$TEST_HOME'; source '$SETUP_SH' >/dev/null 2>&1; parse_arguments ${removed_flag}" </dev/null
    [ "$status" -ne 0 ]
    [[ "$output" == *"Unknown option"* ]]
    run bash -c "export HOME='$TEST_HOME'; source '$SETUP_SH' >/dev/null 2>&1; parse_arguments ${removed_sub}" </dev/null
    [ "$status" -ne 0 ]
    [[ "$output" == *"Unknown option"* ]]
}

# ── round 1 review (#823): the wizard default keeps models; JSONC configs ───

# PTY driver for the wizard: waits for prompt TEXT, sends keys, under a hard
# timeout (same pattern as test_install_on_request_pty.bats). PHASES lines are
# "marker\tkeys" with LITERAL escape text.
mk_wizard_driver() {
    cat > "${BATS_TEST_TMPDIR}/pty-drive-823.py" <<'PYEOF'
import pty, os, sys, time, select, struct, fcntl, termios

final = sys.argv[1]
cmd = sys.argv[2:]
phases = []
for line in os.environ.get("PHASES", "").split("\n"):
    if not line.strip():
        continue
    marker, _, keys = line.partition("\\t")
    phases.append((marker, keys.encode().decode("unicode_escape").encode("latin-1")))

pid, fd = pty.fork()
if pid == 0:
    os.environ["HOME"] = os.environ["TEST_HOME"]
    os.chdir(os.environ["TEST_HOME"])
    os.execvp(cmd[0], cmd)

fcntl.ioctl(fd, termios.TIOCSWINSZ, struct.pack("HHHH", 30, 200, 0, 0))
buf = b""
done_phases = set()
start = time.time()
HARD = 150
final_seen = False
while time.time() - start < HARD:
    r, _, _ = select.select([fd], [], [], 0.5)
    if r:
        try:
            d = os.read(fd, 65536)
        except OSError:
            break
        if not d:
            break
        buf += d
    for i, (marker, keys) in enumerate(phases):
        if i in done_phases:
            continue
        if marker.encode() in buf:
            if keys:
                os.write(fd, keys)
            done_phases.add(i)
            break
    if final.encode() in buf:
        final_seen = True
        break

deadline = time.time() + 10
nudged = 0
while time.time() < deadline:
    r, _, _ = select.select([fd], [], [], 0.5)
    if r:
        try:
            d = os.read(fd, 65536)
        except OSError:
            break
        if not d:
            break
    if nudged < 3:
        try:
            os.write(fd, b"\n")
            nudged += 1
        except OSError:
            break
    try:
        wpid, _ = os.waitpid(pid, os.WNOHANG)
        if wpid == pid:
            break
    except ChildProcessError:
        break

try:
    wpid, _ = os.waitpid(pid, os.WNOHANG)
    if wpid != pid:
        os.kill(pid, 9)
        os.waitpid(pid, 0)
except ChildProcessError:
    pass

if not final_seen:
    sys.stderr.write(buf.decode(errors="replace")[-4000:])
    sys.exit(2 if time.time() - start >= HARD else 1)
print(buf.decode(errors="replace"))
PYEOF
}

@test "wizard_defaults_accepted_leave_invented_models_untouched" {
    # The round-1 decision: accepting every wizard default must not change
    # models. The wizard runs in a real PTY (it needs a TTY), the plan is
    # consumed headless by --from-plan, and the kept config's three slots
    # must come out unchanged.
    mk_wizard_driver
    local plan="$TEST_HOME/plan.json"
    PHASES='deploy mode\t\r
Model provider\t\r
MCP provider packs\t\r
Skills and subagents\t\r
Skill profile\t\r
Install with this plan\t\n' \
    TEST_HOME="$TEST_HOME" \
    run python3 "$BATS_TEST_TMPDIR/pty-drive-823.py" "plan-written-823" bash -c "cd '${REPO}' && node '${REPO}/deploy/tui.mjs' install-wizard --out '${plan}' && echo plan-written-823"
    [ "$status" -eq 0 ]
    [ -f "$plan" ]
    grep -q '"provider": ""' "$plan"

    seed_config <<'JSON'
{
  "model": "acme/rocket-1",
  "agents": { "explore": { "model": "acme/rocket-2" }, "general": { "model": "acme/rocket-3" } }
}
JSON
    run run_setup "$TEST_HOME" --from-plan "$plan" --yes
    [ "$status" -eq 0 ]
    local cfg="$TEST_HOME/${OC_REL}/opencode.json"
    [ "$(json_get "$cfg" 'c.model')" = "acme/rocket-1" ]
    [ "$(json_get "$cfg" 'c.agents.explore.model')" = "acme/rocket-2" ]
    [ "$(json_get "$cfg" 'c.agents.general.model')" = "acme/rocket-3" ]
}

@test "setup_jsonc_only_home_with_comments_keeps_its_models" {
    # A .jsonc normally carries comments and trailing commas; a URL inside a
    # string must survive the reader. The capture must read it tolerantly —
    # a naive JSON.parse loses every model in the file.
    mkdir -p "$TEST_HOME/${OC_REL}"
    cat > "$TEST_HOME/${OC_REL}/opencode.jsonc" <<'JSONC'
{
  // the model I picked for everything
  "model": "acme/rocket-1",
  "docs": "https://example.com/setup#models",
  "agents": {
    /* explore runs cheap */
    "explore": { "model": "acme/rocket-2", },
    "general": { "model": "acme/rocket-3" },
  },
}
JSONC
    cp "$TEST_HOME/${OC_REL}/opencode.jsonc" "$TEST_HOME/jsonc-before"
    run run_setup "$TEST_HOME" --skills-only --yes
    [ "$status" -eq 0 ]
    local cfg="$TEST_HOME/${OC_REL}/opencode.json"
    [ "$(json_get "$cfg" 'c.model')" = "acme/rocket-1" ]
    [ "$(json_get "$cfg" 'c.agents.explore.model')" = "acme/rocket-2" ]
    [ "$(json_get "$cfg" 'c.agents.general.model')" = "acme/rocket-3" ]
    # The sibling is parked untouched (comments and URL intact).
    cmp -s "$TEST_HOME/jsonc-before" "$TEST_HOME/${OC_REL}/opencode.jsonc.legacy-ignored"
}

@test "resolver_leaves_a_commented_kept_config_byte_identical" {
    # The resolver must neither crash on nor rewrite (and so comment-strip) a
    # kept config that carries comments. Byte-identity pins both.
    mkdir -p "$TEST_HOME/${OC_REL}"
    cat > "$TEST_HOME/${OC_REL}/opencode.json" <<'JSON'
{
  // my pick
  "model": "acme/rocket-1",
  "agents": {
    "explore": { "model": "acme/rocket-2", },
    "general": { "model": "acme/rocket-3" },
  },
}
JSON
    cp "$TEST_HOME/${OC_REL}/opencode.json" "$TEST_HOME/before.json"
    run resolve_onto "$TEST_HOME/${OC_REL}/opencode.json"
    [ "$status" -eq 0 ]
    cmp -s "$TEST_HOME/before.json" "$TEST_HOME/${OC_REL}/opencode.json"
}

@test "setup_models_only_leaves_a_commented_kept_config_byte_identical" {
    # Real entry point, resolver-only mode (models-only runs no other config
    # writer): the commented kept config must survive untouched.
    mkdir -p "$TEST_HOME/${OC_REL}"
    cat > "$TEST_HOME/${OC_REL}/opencode.json" <<'JSON'
{
  // my pick
  "model": "acme/rocket-1",
  "agents": {
    "explore": { "model": "acme/rocket-2", },
    "general": { "model": "acme/rocket-3" },
  },
}
JSON
    cp "$TEST_HOME/${OC_REL}/opencode.json" "$TEST_HOME/before.json"
    run run_setup "$TEST_HOME" --models-only --yes
    [ "$status" -eq 0 ]
    cmp -s "$TEST_HOME/before.json" "$TEST_HOME/${OC_REL}/opencode.json"
}

@test "jsonc_reader_handles_commas_before_comments_and_leaves_strings_alone" {
    cat > "$BATS_TEST_TMPDIR/jc.mjs" <<'JS'
import assert from "node:assert/strict";
const { parseJsonc, stripJsonc } = await import(process.argv[2]);
const cases = [
  ['{"a":1, // note\n}', { a: 1 }],
  ['{"a":[1, /* x */ ],}', { a: [1] }],
  ['{"u":"https://x/,}", /*c*/ // d\n}', { u: "https://x/,}" }],
  ['{"q":"say \\"hi\\" // no", "b":"c:\\\\",}', { q: 'say "hi" // no', b: "c:\\" }],
  ['\uFEFF{"a":1}', { a: 1 }],
];
for (const [text, want] of cases) assert.deepEqual(parseJsonc(text), want, text);
const plain = '{"u":"https://x/*y*/,}","n":[1,2]}';
assert.equal(stripJsonc(plain), plain);
assert.throws(() => parseJsonc('{"a":'));
JS
    run node "$BATS_TEST_TMPDIR/jc.mjs" "$BATS_TEST_DIRNAME/../installer/jsonc.mjs"
    [ "$status" -eq 0 ] || { echo "$output"; false; }
}

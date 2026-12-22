#!/usr/bin/env bats

# Real-terminal tests for the #815 entry points: the wizard's new
# "Skills and subagents" step and the menu's add-on 8 (full catalog).
# python3's pty module drives the ACTUAL interactive surfaces inside a
# pseudo-terminal (a non-TTY run never reaches them). The driver waits for
# prompt TEXT (never fixed sleeps for state), under a hard timeout, because
# CI can be slow.

REPO="$(cd "$(dirname "$BATS_TEST_FILENAME")/.." && pwd)"
SETUP_SH="${REPO}/deploy/setup.sh"
TUI="node ${REPO}/deploy/tui.mjs"

setup() {
    TEST_HOME="$(mktemp -d)"
    export HOME="$TEST_HOME"
    OC="${TEST_HOME}/.config/opencode"
    DRIVER="${BATS_TEST_TMPDIR}/pty-drive-815.py"
    export DRIVER
}

teardown() {
    rm -rf "$TEST_HOME"
}

# Shared pty driver builder: writes the driver script (see mk_driver below).
mk_driver() {
    cat > "${BATS_TEST_TMPDIR}/pty-drive-815.py" <<'PYEOF'
import pty, os, sys, time, select, struct, fcntl, termios

# args: final-marker, then the command; phases via PHASES env: "marker\tkeys" lines
final = sys.argv[1]
cmd = sys.argv[2:]
phases = []
# PHASES lines are "marker\tkeys" where \t \r \n \x1b.. are LITERAL escape
# text (single-quoted in bats, never $'...'): real CR bytes would be eaten
# by line splitting and the phase would fire with empty keys (#815 debugging
# lesson). unicode_escape turns the escape text into real bytes here.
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

# drain the tail so the child's exit is reaped. The final marker can render
# before a trailing "press Enter" prompt, so nudge newlines and reap
# non-blockingly; SIGKILL as the last resort so the harness never hangs.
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

@test "wizard_content_step_defaults_to_none_on_plain_enters" {
    mk_driver
    local plan="${TEST_HOME}/plan.json"
    PHASES='deploy mode\t\r
Model provider\t\r
MCP provider packs\t\r
Skills and subagents\t\r
Skill profile\t\r
Install with this plan\t\n' \
    TEST_HOME="$TEST_HOME" \
    run python3 "$DRIVER" "plan-written-815" bash -c "cd '${REPO}' && ${TUI} install-wizard --out '${plan}' && echo plan-written-815"
    [ "$status" -eq 0 ]
    grep -q '"content": "none"' "$plan"
}

@test "wizard_content_step_can_pick_the_full_catalog" {
    mk_driver
    local plan="${TEST_HOME}/plan.json"
    PHASES='deploy mode\t\r
Model provider\t\r
MCP provider packs\t\r
Skills and subagents\t\x1b[B\x1b[B\r
Skill profile\t\r
Install with this plan\t\n' \
    TEST_HOME="$TEST_HOME" \
    run python3 "$DRIVER" "plan-written-815" bash -c "cd '${REPO}' && ${TUI} install-wizard --out '${plan}' && echo plan-written-815"
    [ "$status" -eq 0 ]
    grep -q '"content": "all"' "$plan"
}

@test "menu_addon_8_runs_the_full_catalog_deploy" {
    mk_driver
    PHASES='Setup Mode Selection\t2,8\n
Copy opencode.json\ty\n
Run migration now\ty\n
Install agy now\tn\n
Pre-pull the\t\n
Press Enter to exit\t\n' \
    TEST_HOME="$TEST_HOME" \
    run python3 "$DRIVER" "Press Enter to exit" bash -c "unset ZAI_API_KEY; source '${SETUP_SH}' >/dev/null 2>&1; trap - ERR
        check_dependencies(){ return 0; }; command_exists(){ [ \"\$1\" = node ]; }
        validate_opencode_install(){ return 0; }; check_network(){ return 0; }
        main"
    [ "$status" -eq 0 ]
    # the full catalog landed (spot-check one agent + one skill + manifest)
    [ -f "${OC}/agents/code-review-subagent.md" ]
    [ -f "${OC}/skills/tdd-workflow-skill/SKILL.md" ]
    grep -q '"code-review-subagent"' "${OC}/.skill-manifest.json"
}

#!/usr/bin/env bats

# Real-terminal tests for `setup.sh --uninstall` (#816 review round 2).
# python3's pty module drives the ACTUAL picker inside a pseudo-terminal:
# the shared parseArgs returns { opts, rest }, and only a real TTY exercises
# that path end to end. The driver waits for prompt TEXT (never fixed
# sleeps for state), under a hard timeout, because CI can be slow.

REPO="$(cd "$(dirname "$BATS_TEST_FILENAME")/.." && pwd)"
INIT="node ${REPO}/installer/init.mjs"

setup() {
  TEST_HOME="$(mktemp -d)"
  export HOME="$TEST_HOME"
  OC="${TEST_HOME}/.config/opencode"
  DRIVER="$(mktemp /tmp/opencode/pty-drive.XXXXXX.py)"
  cat > "$DRIVER" <<'PYEOF'
import pty, os, sys, time, select, struct, fcntl, termios

home, repo, mode = sys.argv[1], sys.argv[2], sys.argv[3]
# mode: yes | no | corrupt-manifest | stub-picker
cmd = ['bash', repo + '/deploy/setup.sh', '--uninstall']
if mode == 'corrupt-manifest':
    # bare --uninstall: no names, so the PICKER runs (its manifest load is
    # the thing under test); setup.sh runs under --yes-less pty interaction
    pass
if mode == 'stub-picker':
    cmd = ['bash', '-c',
           'source ' + repo + '/deploy/setup.sh >/dev/null 2>&1; trap - ERR; '
           'TUI_SCRIPT=' + os.environ['STUB'] + '; uninstall_items; echo "RC=$?"']

pid, fd = pty.fork()
if pid == 0:
    os.environ['HOME'] = home
    os.chdir(home)
    os.execvp(cmd[0], cmd)

fcntl.ioctl(fd, termios.TIOCSWINSZ, struct.pack('HHHH', 24, 200, 0, 0))
buf = b''
phase = 0
start = time.time()
HARD = 120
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
    if mode == 'stub-picker':
        if b'PICKER-OUTPUT' in buf or b'picker output unreadable' in buf or b'RC=' in buf:
            break
        continue
    if b'Setup finished' in buf or b'Uninstall cancelled' in buf or b'Setup Completed at' in buf:
        break
    if phase == 0 and b'Space toggle' in buf:
        # picker rendered: toggle the first row (sorted first skill), confirm
        os.write(fd, b' ')
        time.sleep(0.2)
        os.write(fd, b'\r')
        phase = 1
    elif phase == 1 and b'Proceed with uninstall' in buf:
        os.write(fd, b'y\n' if mode == 'yes' else b'\n')
        phase = 2
    elif phase == 2 and (b'Uninstall complete' in buf or b'nothing removed' in buf):
        try:
            os.write(fd, b'\n')  # main's final "Press Enter to exit"
        except OSError:
            pass
        break
# drain the tail so the child's exit is reaped
deadline = time.time() + 10
while time.time() < deadline:
    r, _, _ = select.select([fd], [], [], 0.5)
    if not r:
        continue
    try:
        d = os.read(fd, 65536)
    except OSError:
        break
    if not d:
        break
    buf += d
try:
    os.close(fd)
except OSError:
    pass
try:
    os.waitpid(pid, 0)
except ChildProcessError:
    pass
sys.stdout.write(buf.decode(errors='replace'))
PYEOF
}

teardown() {
  if [ -n "${TEST_HOME:-}" ] && [ -d "$TEST_HOME" ]; then
    chmod -R u+rwX "$TEST_HOME" 2>/dev/null || true
  fi
  rm -rf "$TEST_HOME" "${DRIVER:-}"
}

install_two() {
  run $INIT add tdd-workflow-skill --yes
  [ "$status" -eq 0 ]
  run $INIT add code-principles-skill --yes
  [ "$status" -eq 0 ]
}

@test "picker in a real terminal removes the toggled item and leaves a backup" {
  command -v python3 >/dev/null 2>&1 || skip "python3 not available"
  install_two
  run python3 "$DRIVER" "$TEST_HOME" "$REPO" yes
  echo "$output" >> /tmp/opencode/816-pty-yes.log
  [ "$status" -eq 0 ]
  [ ! -e "$OC/skills/code-principles-skill" ]
  [ -d "$OC/skills/tdd-workflow-skill" ]
  grep -q 'code-principles-skill' "$OC/.skill-manifest.json" && return 1
  grep -q 'tdd-workflow-skill' "$OC/.skill-manifest.json"
  [ -n "$(find "$TEST_HOME" -maxdepth 1 -type d -name '.opencode-backup-*' 2>/dev/null)" ]
}

@test "plain Enter at the confirm prompt removes nothing" {
  command -v python3 >/dev/null 2>&1 || skip "python3 not available"
  install_two
  run python3 "$DRIVER" "$TEST_HOME" "$REPO" no
  echo "$output" >> /tmp/opencode/816-pty-no.log
  [ "$status" -eq 0 ]
  # the confirm prompt itself must have been reached and answered — the
  # cancel wording proves the picker produced a selection
  [[ "$output" == *"Uninstall cancelled"* ]]
  [ -d "$OC/skills/code-principles-skill" ]
  [ -d "$OC/skills/tdd-workflow-skill" ]
  grep -q 'code-principles-skill' "$OC/.skill-manifest.json"
  grep -q 'tdd-workflow-skill' "$OC/.skill-manifest.json"
  [ -z "$(find "$TEST_HOME" -maxdepth 1 -type d -name '.opencode-backup-*' 2>/dev/null)" ]
}

@test "a corrupt manifest fails loudly instead of reading as cancelled" {
  command -v python3 >/dev/null 2>&1 || skip "python3 not available"
  install_two
  printf 'not json {{{' > "$OC/.skill-manifest.json"
  run python3 "$DRIVER" "$TEST_HOME" "$REPO" corrupt-manifest
  echo "$output" >> /tmp/opencode/816-pty-corrupt.log
  [[ "$output" == *"manifest"* ]]
  [[ "$output" != *"Uninstall cancelled"* ]]
  [[ "$output" != *"Uninstall complete"* ]]
  [ -d "$OC/skills/tdd-workflow-skill" ]
  [ -d "$OC/skills/code-principles-skill" ]
}

@test "an unparsable picker output stops with one clear line, no stack trace" {
  command -v python3 >/dev/null 2>&1 || skip "python3 not available"
  install_two
  # a stub picker that "succeeds" but writes garbage — drives the REAL
  # uninstall_items parse path inside a pty
  local stub
  stub="$(mktemp /tmp/opencode/stub-picker.XXXXXX.mjs)"
  cat > "$stub" <<'EOF'
import fs from "node:fs";
const i = process.argv.indexOf("--out");
fs.writeFileSync(process.argv[i + 1], "PICKER-OUTPUT not json {{{");
console.error("PICKER-OUTPUT");
EOF
  STUB="$stub" run python3 "$DRIVER" "$TEST_HOME" "$REPO" stub-picker
  rm -f "$stub"
  echo "$output" >> /tmp/opencode/816-pty-stub.log
  [[ "$output" == *"picker output unreadable"* ]]
  [[ "$output" != *"Unexpected end of JSON"* ]]
  [[ "$output" != *"    at "* ]]
  [ -d "$OC/skills/code-principles-skill" ]
  [ -d "$OC/skills/tdd-workflow-skill" ]
}

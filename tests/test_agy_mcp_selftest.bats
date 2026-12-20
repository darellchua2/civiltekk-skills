#!/usr/bin/env bats

# #792 pins: no-prompt agy ACP MCP self-test + conflicting plugin detection.
# Style follows test_agent_detection_seed.bats: temp HOME, PATH stubs, one
# assertion concern per @test, plain grep, never calls real agy or touches
# real $HOME.

SETUP_SH="deploy/setup.sh"
HELPER="deploy/agy-mcp-selftest.py"

setup() {
  SCRATCH="$(mktemp -d)"
  mkdir -p "$SCRATCH/bin" "$SCRATCH/.config/opencode"
}

teardown() {
  rm -rf "$SCRATCH"
}

make_agy_acp_stub() {
  local dest="$1" mode="$2"
  cat > "$dest" <<'PYEOF'
#!/usr/bin/env python3
import json
import os
import subprocess
import sys

MODE = os.environ.get("AGY_STUB_MODE", "launch")

if len(sys.argv) >= 2 and sys.argv[1] == "login":
    if "--status" in sys.argv:
        print("Signed in as stub@example.com")
        sys.exit(0)
    sys.exit(0)

if len(sys.argv) >= 2 and sys.argv[1] == "plugin":
    if MODE == "bridge":
        print("opencode-bridge (global)")
    sys.exit(0)

if len(sys.argv) >= 2 and sys.argv[1] == "acp":
    mcp_procs = []
    for raw in sys.stdin:
        raw = raw.strip()
        if not raw:
            continue
        msg = json.loads(raw)
        method = msg.get("method")
        mid = msg.get("id")
        if method == "initialize":
            if MODE == "reverse_req":
                sys.stdout.write(json.dumps({"jsonrpc": "2.0", "id": 99, "method": "fs/readTextFile", "params": {}}) + "\n")
                sys.stdout.flush()
                # Wait for client's -32601 reply before answering initialize.
                for reply_raw in sys.stdin:
                    reply = json.loads(reply_raw.strip())
                    if reply.get("id") == 99 and reply.get("error", {}).get("code") == -32601:
                        break
            sys.stdout.write(json.dumps({"jsonrpc": "2.0", "id": mid, "result": {"protocolVersion": 1}}) + "\n")
            sys.stdout.flush()
        elif method == "session/new":
            if MODE in ("launch", "reverse_req"):
                for srv in msg.get("params", {}).get("mcpServers", []):
                    p = subprocess.Popen(
                        [srv["command"], *srv.get("args", [])],
                        stdin=subprocess.PIPE,
                        stdout=subprocess.DEVNULL,
                        stderr=subprocess.DEVNULL,
                    )
                    mcp_procs.append(p)
            sys.stdout.write(json.dumps({"jsonrpc": "2.0", "id": mid, "result": {"sessionId": "stub-sess-1"}}) + "\n")
            sys.stdout.flush()
        elif method == "session/close":
            for p in mcp_procs:
                if p.stdin:
                    p.stdin.close()
                p.terminate()
                p.wait(timeout=2)
            sys.stdout.write(json.dumps({"jsonrpc": "2.0", "id": mid, "result": {}}) + "\n")
            sys.stdout.flush()
            break
    sys.exit(0)

sys.exit(0)
PYEOF
  chmod +x "$dest"
}

@test "selftest_reports_launched_when_stub_starts_mcp_server" {
  make_agy_acp_stub "$SCRATCH/bin/agy" "launch"
  run env HOME="$SCRATCH" PATH="$SCRATCH/bin:$PATH" AGY_STUB_MODE="launch" \
    python3 "$HELPER" --marker-timeout 2 --hard-timeout 10
  [ "$status" -eq 0 ]
  [[ "$output" == *"launched:"* ]]
}

@test "selftest_reports_not_launched_when_stub_ignores_mcp_server" {
  make_agy_acp_stub "$SCRATCH/bin/agy" "ignore"
  run env HOME="$SCRATCH" PATH="$SCRATCH/bin:$PATH" AGY_STUB_MODE="ignore" \
    python3 "$HELPER" --marker-timeout 0.4 --hard-timeout 10
  [ "$status" -eq 2 ]
  [[ "$output" == *"not_launched:"* ]]
}

@test "selftest_answers_incoming_agy_requests_with_method_not_found" {
  make_agy_acp_stub "$SCRATCH/bin/agy" "reverse_req"
  run env HOME="$SCRATCH" PATH="$SCRATCH/bin:$PATH" AGY_STUB_MODE="reverse_req" \
    python3 "$HELPER" --marker-timeout 2 --hard-timeout 10
  [ "$status" -eq 0 ]
  [[ "$output" == *"launched:"* ]]
}

@test "selftest_returns_unavailable_when_agy_missing" {
  run env HOME="$SCRATCH" PATH="$SCRATCH/emptybin:/usr/bin:/bin" \
    python3 "$HELPER" --marker-timeout 0.4 --hard-timeout 5
  [ "$status" -eq 3 ]
  [[ "$output" == *"unavailable:"* ]]
}

@test "provision_agy_skips_selftest_when_not_signed_in_and_returns_0" {
  cat > "$SCRATCH/bin/agy" <<'SH'
#!/bin/sh
if [ "$1" = "login" ] && [ "$2" = "--status" ]; then
  exit 1
fi
exit 0
SH
  chmod +x "$SCRATCH/bin/agy"
  run env HOME="$SCRATCH" PATH="$SCRATCH/bin:$PATH" \
    bash -c "source '$SETUP_SH' >/dev/null 2>&1; AUTO_ACCEPT=true; provision_agy"
  [ "$status" -eq 0 ]
  [[ "$output" == *"Skipping agy MCP self-test (agy is not signed in)"* ]]
}

@test "conflicting_plugin_check_warns_on_opencode_agy_auth_without_editing_config" {
  printf '{"plugins":["opencode.browser","@anthonyhaussman/opencode-agy-auth@1.2.3"]}\n' \
    > "$SCRATCH/.config/opencode/opencode.json"
  local before
  before="$(cat "$SCRATCH/.config/opencode/opencode.json")"

  run env HOME="$SCRATCH" PATH="$SCRATCH/emptybin:/usr/bin:/bin" \
    bash -c "source '$SETUP_SH' >/dev/null 2>&1; check_agy_conflicting_plugin"
  [ "$status" -eq 0 ]
  [[ "$output" == *"Conflicting Antigravity plugin detected"* ]]
  [[ "$output" == *"agy plugin uninstall opencode-bridge"* ]]
  [[ "$output" == *"opencode service restart"* ]]
  [ "$(cat "$SCRATCH/.config/opencode/opencode.json")" = "$before" ]
}

@test "conflicting_plugin_check_warns_on_agy_plugin_list_opencode_bridge" {
  make_agy_acp_stub "$SCRATCH/bin/agy" "bridge"
  run env HOME="$SCRATCH" PATH="$SCRATCH/bin:$PATH" AGY_STUB_MODE="bridge" \
    bash -c "source '$SETUP_SH' >/dev/null 2>&1; check_agy_conflicting_plugin"
  [ "$status" -eq 0 ]
  [[ "$output" == *"Conflicting Antigravity plugin detected"* ]]
  [[ "$output" == *"agy plugin uninstall opencode-bridge"* ]]
}

@test "provision_agy_dry_run_previews_selftest_and_conflict_check" {
  make_agy_acp_stub "$SCRATCH/bin/agy" "launch"
  run env HOME="$SCRATCH" PATH="$SCRATCH/bin:$PATH" \
    bash -c "source '$SETUP_SH' >/dev/null 2>&1; DRY_RUN=true; provision_agy"
  [ "$status" -eq 0 ]
  [[ "$output" == *"[DRY-RUN]"* ]]
  [[ "$output" == *"MCP self-test"* ]]
  [[ "$output" == *"conflicting plugins"* ]]
}

# =============================================================================
# Windows parity: setup.cmd -> setup.ps1 -> setup.sh under Git-Bash (#792).
# `uname` is stubbed to MINGW64 so these run on any host; nothing here calls
# a real agy, powershell.exe or cygpath.
# =============================================================================

GIT_BASH_UNAME='uname(){ echo MINGW64_NT-10.0-26100; }'

@test "selftest_helper_does_not_select_on_pipes" {
  # select() on pipes raises WinError 10038 on Windows; the helper drains
  # agy's stdout on a reader thread instead.
  run grep -nE '^import select|select\.select' "$HELPER"
  [ "$status" -ne 0 ]
  grep -q 'threading.Thread' "$HELPER"
}

@test "selftest_finds_agy_via_agy_path" {
  make_agy_acp_stub "$SCRATCH/custom-agy" "launch"
  run env HOME="$SCRATCH" PATH="/usr/bin:/bin" AGY_PATH="$SCRATCH/custom-agy" \
    AGY_STUB_MODE="launch" python3 "$HELPER" --marker-timeout 2 --hard-timeout 10
  [ "$status" -eq 0 ]
  [[ "$output" == *"launched:"* ]]
}

@test "selftest_finds_windows_localappdata_agy_exe" {
  mkdir -p "$SCRATCH/lad/agy/bin"
  make_agy_acp_stub "$SCRATCH/lad/agy/bin/agy.exe" "launch"
  run env HOME="$SCRATCH" PATH="/usr/bin:/bin" LOCALAPPDATA="$SCRATCH/lad" \
    AGY_STUB_MODE="launch" python3 "$HELPER" --marker-timeout 2 --hard-timeout 10
  [ "$status" -eq 0 ]
  [[ "$output" == *"launched:"* ]]
}

@test "resolve_agy_cmd_finds_localappdata_agy_exe_on_git_bash" {
  mkdir -p "$SCRATCH/lad/agy/bin"
  make_agy_acp_stub "$SCRATCH/lad/agy/bin/agy.exe" "launch"
  run env HOME="$SCRATCH" PATH="/usr/bin:/bin" LOCALAPPDATA="$SCRATCH/lad" \
    bash -c "source '$SETUP_SH' >/dev/null 2>&1; $GIT_BASH_UNAME; resolve_agy_cmd"
  [ "$status" -eq 0 ]
  [ "$output" = "$SCRATCH/lad/agy/bin/agy.exe" ]
}

@test "resolve_agy_cmd_ignores_windows_dir_under_wsl" {
  # WSL reports Windows-WSL to is_windows but runs the Linux agy: a Windows
  # agy.exe must not be picked up there.
  mkdir -p "$SCRATCH/lad/agy/bin"
  make_agy_acp_stub "$SCRATCH/lad/agy/bin/agy.exe" "launch"
  run env HOME="$SCRATCH" PATH="/usr/bin:/bin" LOCALAPPDATA="$SCRATCH/lad" \
    bash -c "source '$SETUP_SH' >/dev/null 2>&1; uname(){ echo Linux; }; DETECTED_OS=Windows-WSL; resolve_agy_cmd || echo NOT-FOUND"
  [ "$status" -eq 0 ]
  [ "$output" = "NOT-FOUND" ]
}

@test "provision_agy_dry_run_on_git_bash_names_the_powershell_installer" {
  run env HOME="$SCRATCH" PATH="/usr/bin:/bin" LOCALAPPDATA="$SCRATCH/lad" \
    bash -c "source '$SETUP_SH' >/dev/null 2>&1; $GIT_BASH_UNAME; DRY_RUN=true; provision_agy"
  [ "$status" -eq 0 ]
  [[ "$output" == *"https://antigravity.google/cli/install.ps1"* ]]
  [[ "$output" != *"install.sh"* ]]
}

@test "provision_agy_on_git_bash_installs_via_powershell_and_finds_agy_exe" {
  make_agy_acp_stub "$SCRATCH/agy-template" "launch"
  # Fake powershell.exe: records its argv, then "installs" agy.exe where
  # install.ps1 puts it.
  cat > "$SCRATCH/bin/powershell.exe" <<SH
#!/bin/sh
printf '%s\n' "\$*" > "$SCRATCH/powershell.args"
mkdir -p "$SCRATCH/lad/agy/bin"
cp "$SCRATCH/agy-template" "$SCRATCH/lad/agy/bin/agy.exe"
SH
  chmod +x "$SCRATCH/bin/powershell.exe"
  run env HOME="$SCRATCH" PATH="$SCRATCH/bin:/usr/bin:/bin" LOCALAPPDATA="$SCRATCH/lad" \
    bash -c "source '$SETUP_SH' >/dev/null 2>&1; $GIT_BASH_UNAME
      AUTO_ACCEPT=true
      prompt_yes_no(){ return 0; }
      download_file(){ echo \"DL: \$1\"; printf 'stub' > \"\$2\"; }
      run_agy_mcp_selftest(){ echo \"SELFTEST-BIN: \$1\"; }
      provision_agy"
  [ "$status" -eq 0 ]
  [[ "$output" == *"DL: https://antigravity.google/cli/install.ps1"* ]]
  [[ "$output" == *"agy installed"* ]]
  [[ "$output" == *"SELFTEST-BIN: $SCRATCH/lad/agy/bin/agy.exe"* ]]
  grep -q -- '-ExecutionPolicy Bypass -File .*install\.ps1$' "$SCRATCH/powershell.args"
}

@test "windows_launchers_delegate_agy_provisioning_to_setup_sh" {
  # setup.cmd -> setup.ps1 -> setup.sh: the launchers forward every arg and
  # hold no agy logic of their own, so provision_agy runs on Windows by
  # delegation (#474 thin-launcher contract).
  grep -qF 'setup.ps1' deploy/setup.cmd
  grep -qF '%*' deploy/setup.cmd
  grep -qF '& $bashExe $setupSh @forward' deploy/setup.ps1
  grep -qF 'agy' deploy/setup.ps1
  run grep -qF 'antigravity.google/cli' deploy/setup.ps1
  [ "$status" -ne 0 ]
  run grep -qF 'antigravity.google/cli' deploy/setup.cmd
  [ "$status" -ne 0 ]
}

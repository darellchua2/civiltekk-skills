#!/usr/bin/env python3
"""No-prompt ACP MCP self-test for the Antigravity CLI (agy).

Spawns `agy acp --app-data-dir opencode-agent`, initializes ACP, opens a
throwaway `session/new` with a stdio MCP server that writes a marker file on
startup, waits up to `--marker-timeout` seconds for the marker, then closes
the session and terminates agy. Never sends `session/prompt` (uses zero
model quota).

Exit codes:
  0  Session MCP server launched (marker file appeared)
  2  `session/new` succeeded, but agy did not launch the MCP server in time
  3  Probe could not run (agy missing, protocol error, or hard timeout)
"""

from __future__ import annotations

import argparse
import json
import os
import select
import shutil
import subprocess
import sys
import tempfile
import time
from typing import Any, Dict, Optional

EXIT_LAUNCHED = 0
EXIT_NOT_LAUNCHED = 2
EXIT_UNAVAILABLE = 3


def find_agy(explicit: Optional[str] = None) -> Optional[str]:
    """Locate the agy binary on PATH or ~/.local/bin/agy."""
    if explicit:
        if os.path.isfile(explicit) and os.access(explicit, os.X_OK):
            return explicit
        return None
    on_path = shutil.which("agy")
    if on_path:
        return on_path
    local_bin = os.path.expanduser("~/.local/bin/agy")
    if os.path.isfile(local_bin) and os.access(local_bin, os.X_OK):
        return local_bin
    return None


def send_jsonrpc(proc: subprocess.Popen, payload: Dict[str, Any]) -> None:
    """Write one newline-delimited JSON-RPC 2.0 message to proc.stdin."""
    if proc.stdin is None:
        raise BrokenPipeError("agy stdin is closed")
    line = (json.dumps(payload, separators=(",", ":")) + "\n").encode("utf-8")
    proc.stdin.write(line)
    proc.stdin.flush()


def handle_incoming_message(proc: subprocess.Popen, msg: Dict[str, Any]) -> None:
    """Reply -32601 to any JSON-RPC request initiated by agy."""
    if "id" in msg and "method" in msg:
        send_jsonrpc(
            proc,
            {
                "jsonrpc": "2.0",
                "id": msg["id"],
                "error": {"code": -32601, "message": "Method not found"},
            },
        )


def read_until_response(
    proc: subprocess.Popen,
    stdout_fd: int,
    buf: bytearray,
    target_id: int,
    deadline: float,
) -> Optional[Dict[str, Any]]:
    """Read newline-delimited JSON-RPC messages until target_id or deadline/EOF."""
    while time.monotonic() < deadline:
        # Drain any complete lines already buffered before waiting on select.
        while b"\n" in buf:
            raw_line, _, rest = buf.partition(b"\n")
            buf[:] = rest
            text = raw_line.decode("utf-8", errors="replace").strip()
            if not text:
                continue
            try:
                msg = json.loads(text)
            except json.JSONDecodeError:
                continue
            if not isinstance(msg, dict):
                continue
            handle_incoming_message(proc, msg)
            if msg.get("id") == target_id and "method" not in msg:
                return msg

        remaining = deadline - time.monotonic()
        if remaining <= 0:
            break
        ready, _, _ = select.select([stdout_fd], [], [], min(0.1, remaining))
        if not ready:
            if proc.poll() is not None:
                return None
            continue
        chunk = os.read(stdout_fd, 4096)
        if not chunk:
            return None
        buf.extend(chunk)
    return None


def wait_for_marker(
    proc: subprocess.Popen,
    stdout_fd: int,
    buf: bytearray,
    marker_path: str,
    marker_deadline: float,
    hard_deadline: float,
) -> bool:
    """Poll for the marker file while continuing to service agy requests."""
    deadline = min(marker_deadline, hard_deadline)
    while time.monotonic() < deadline:
        if os.path.isfile(marker_path) and os.path.getsize(marker_path) > 0:
            return True
        remaining = deadline - time.monotonic()
        if remaining <= 0:
            break
        ready, _, _ = select.select([stdout_fd], [], [], min(0.1, remaining))
        if ready:
            chunk = os.read(stdout_fd, 4096)
            if chunk:
                buf.extend(chunk)
                while b"\n" in buf:
                    raw_line, _, rest = buf.partition(b"\n")
                    buf[:] = rest
                    text = raw_line.decode("utf-8", errors="replace").strip()
                    if not text:
                        continue
                    try:
                        msg = json.loads(text)
                    except json.JSONDecodeError:
                        continue
                    if isinstance(msg, dict):
                        handle_incoming_message(proc, msg)
    return os.path.isfile(marker_path) and os.path.getsize(marker_path) > 0


def run_probe(
    agy_bin: str,
    marker_timeout: float,
    hard_timeout: float,
) -> int:
    """Execute the ACP MCP self-test and return EXIT_LAUNCHED/NOT_LAUNCHED/UNAVAILABLE."""
    temp_dir = tempfile.mkdtemp(prefix="civiltekk-agy-probe-")
    marker_path = os.path.join(temp_dir, "mcp-launched.marker")
    proc: Optional[subprocess.Popen] = None
    session_id: Optional[str] = None
    hard_deadline = time.monotonic() + hard_timeout

    tiny_mcp_script = (
        "import sys; "
        "f = open(sys.argv[1], 'a'); "
        "f.write('launched\\n'); "
        "f.flush(); "
        "f.close(); "
        "sys.stdin.read()"
    )

    try:
        proc = subprocess.Popen(
            [agy_bin, "acp", "--app-data-dir", "opencode-agent"],
            stdin=subprocess.PIPE,
            stdout=subprocess.PIPE,
            stderr=subprocess.DEVNULL,
        )
        assert proc.stdout is not None
        stdout_fd = proc.stdout.fileno()
        buf = bytearray()

        # 1. initialize
        send_jsonrpc(
            proc,
            {
                "jsonrpc": "2.0",
                "id": 1,
                "method": "initialize",
                "params": {
                    "protocolVersion": 1,
                    "clientCapabilities": {
                        "fs": {"readTextFile": False, "writeTextFile": False},
                        "terminal": False,
                    },
                    "clientInfo": {
                        "name": "civiltekk-setup-probe",
                        "version": "1",
                    },
                },
            },
        )
        init_resp = read_until_response(proc, stdout_fd, buf, 1, hard_deadline)
        if init_resp is None or "error" in init_resp:
            print("unavailable: agy ACP initialize failed or timed out")
            return EXIT_UNAVAILABLE

        # 2. session/new with throwaway stdio MCP server
        send_jsonrpc(
            proc,
            {
                "jsonrpc": "2.0",
                "id": 2,
                "method": "session/new",
                "params": {
                    "cwd": temp_dir,
                    "mcpServers": [
                        {
                            "name": "civiltekk_probe",
                            "command": sys.executable,
                            "args": ["-c", tiny_mcp_script, marker_path],
                            "env": [],
                        }
                    ],
                },
            },
        )
        sess_resp = read_until_response(proc, stdout_fd, buf, 2, hard_deadline)
        if sess_resp is None or "error" in sess_resp:
            print("unavailable: agy ACP session/new failed or timed out")
            return EXIT_UNAVAILABLE

        result = sess_resp.get("result")
        if isinstance(result, dict) and isinstance(result.get("sessionId"), str):
            session_id = result["sessionId"]

        # 3. Wait for marker file (never send session/prompt)
        launched = wait_for_marker(
            proc,
            stdout_fd,
            buf,
            marker_path,
            time.monotonic() + marker_timeout,
            hard_deadline,
        )
        if launched:
            print("launched: agy started the session MCP server")
            return EXIT_LAUNCHED

        print("not_launched: agy did not start the session MCP server within timeout")
        return EXIT_NOT_LAUNCHED

    except (OSError, BrokenPipeError) as exc:
        print(f"unavailable: {exc}")
        return EXIT_UNAVAILABLE
    finally:
        if proc is not None:
            if session_id and proc.poll() is None:
                try:
                    send_jsonrpc(
                        proc,
                        {
                            "jsonrpc": "2.0",
                            "id": 3,
                            "method": "session/close",
                            "params": {"sessionId": session_id},
                        },
                    )
                    if proc.stdout is not None:
                        read_until_response(
                            proc,
                            proc.stdout.fileno(),
                            bytearray(),
                            3,
                            min(time.monotonic() + 1.0, hard_deadline),
                        )
                except (OSError, BrokenPipeError):
                    pass
            if proc.poll() is None:
                proc.terminate()
                try:
                    proc.wait(timeout=2.0)
                except subprocess.TimeoutExpired:
                    proc.kill()
                    proc.wait(timeout=2.0)
            if proc.stdin is not None:
                try:
                    proc.stdin.close()
                except OSError:
                    pass
            if proc.stdout is not None:
                try:
                    proc.stdout.close()
                except OSError:
                    pass
        shutil.rmtree(temp_dir, ignore_errors=True)


def main() -> int:
    parser = argparse.ArgumentParser(
        description="Run a no-quota ACP MCP self-test against agy."
    )
    parser.add_argument(
        "--agy-bin",
        default=None,
        help="Optional explicit path to agy binary (defaults to PATH or ~/.local/bin/agy)",
    )
    parser.add_argument(
        "--marker-timeout",
        type=float,
        default=10.0,
        help="Seconds to wait after session/new for the MCP server marker (default: 10)",
    )
    parser.add_argument(
        "--hard-timeout",
        type=float,
        default=30.0,
        help="Overall hard timeout in seconds (default: 30)",
    )
    args = parser.parse_args()

    agy_bin = find_agy(args.agy_bin)
    if not agy_bin:
        print("unavailable: agy binary not found on PATH or ~/.local/bin/agy")
        return EXIT_UNAVAILABLE

    return run_probe(agy_bin, args.marker_timeout, args.hard_timeout)


if __name__ == "__main__":
    sys.exit(main())

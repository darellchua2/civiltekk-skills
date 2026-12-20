#!/usr/bin/env python3
"""No-prompt ACP MCP self-test for the Antigravity CLI (agy).

Spawns `agy acp --app-data-dir opencode-agent`, initializes ACP, opens a
throwaway `session/new` with a stdio MCP server that writes a marker file on
startup, waits up to `--marker-timeout` seconds for the marker, then closes
the session and terminates agy. Never sends `session/prompt` (uses zero
model quota).

Portable across Linux, macOS and Windows (Git-Bash/WSL launches from
deploy/setup.ps1): agy's stdout is drained by a reader thread into a queue,
because select() on pipes is unsupported on Windows.

Exit codes:
  0  Session MCP server launched (marker file appeared)
  2  `session/new` succeeded, but agy did not launch the MCP server in time
  3  Probe could not run (agy missing, protocol error, or hard timeout)
"""

from __future__ import annotations

import argparse
import json
import os
import queue
import shutil
import subprocess
import sys
import tempfile
import threading
import time
from typing import Any, Dict, List, Optional

EXIT_LAUNCHED = 0
EXIT_NOT_LAUNCHED = 2
EXIT_UNAVAILABLE = 3

_EOF = object()


def _is_runnable(path: str) -> bool:
    return os.path.isfile(path) and os.access(path, os.X_OK)


def agy_candidates() -> List[str]:
    """Install locations checked after PATH, in the plugin's order.

    Mirrors opencode-agy-agent's own lookup: AGY_PATH wins, then the
    platform default (%LOCALAPPDATA%\\agy\\bin\\agy.exe on Windows,
    ~/.local/bin/agy elsewhere).
    """
    home = os.path.expanduser("~")
    local_app = os.environ.get("LOCALAPPDATA") or os.path.join(
        home, "AppData", "Local"
    )
    return [
        os.path.join(home, ".local", "bin", "agy"),
        os.path.join(home, ".local", "bin", "agy.exe"),
        os.path.join(local_app, "agy", "bin", "agy.exe"),
    ]


def find_agy(explicit: Optional[str] = None) -> Optional[str]:
    """Locate agy: --agy-bin, then AGY_PATH, then PATH, then install dirs."""
    if explicit:
        return explicit if _is_runnable(explicit) else None
    env_path = os.environ.get("AGY_PATH")
    if env_path and _is_runnable(env_path):
        return env_path
    on_path = shutil.which("agy")
    if on_path:
        return on_path
    for candidate in agy_candidates():
        if _is_runnable(candidate):
            return candidate
    return None


def send_jsonrpc(proc: subprocess.Popen, payload: Dict[str, Any]) -> None:
    """Write one newline-delimited JSON-RPC 2.0 message to proc.stdin."""
    if proc.stdin is None:
        raise BrokenPipeError("agy stdin is closed")
    line = (json.dumps(payload, separators=(",", ":")) + "\n").encode("utf-8")
    proc.stdin.write(line)
    proc.stdin.flush()


def start_reader(proc: subprocess.Popen) -> "queue.Queue[Any]":
    """Drain agy stdout on a daemon thread; parsed dicts, then _EOF."""
    inbox: "queue.Queue[Any]" = queue.Queue()

    def pump() -> None:
        assert proc.stdout is not None
        try:
            for raw in iter(proc.stdout.readline, b""):
                text = raw.decode("utf-8", errors="replace").strip()
                if not text:
                    continue
                try:
                    msg = json.loads(text)
                except json.JSONDecodeError:
                    continue
                if isinstance(msg, dict):
                    inbox.put(msg)
        except (OSError, ValueError):
            pass
        inbox.put(_EOF)

    threading.Thread(target=pump, name="agy-stdout", daemon=True).start()
    return inbox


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


def next_message(inbox: "queue.Queue[Any]", deadline: float) -> Any:
    """Return the next message, _EOF, or None when the deadline passes."""
    remaining = deadline - time.monotonic()
    if remaining <= 0:
        return None
    try:
        return inbox.get(timeout=min(0.1, remaining))
    except queue.Empty:
        return None


def read_until_response(
    proc: subprocess.Popen,
    inbox: "queue.Queue[Any]",
    target_id: int,
    deadline: float,
) -> Optional[Dict[str, Any]]:
    """Service agy messages until the response to target_id, EOF or deadline."""
    while time.monotonic() < deadline:
        msg = next_message(inbox, deadline)
        if msg is _EOF:
            return None
        if msg is None:
            continue
        handle_incoming_message(proc, msg)
        if msg.get("id") == target_id and "method" not in msg:
            return msg
    return None


def marker_written(marker_path: str) -> bool:
    return os.path.isfile(marker_path) and os.path.getsize(marker_path) > 0


def wait_for_marker(
    proc: subprocess.Popen,
    inbox: "queue.Queue[Any]",
    marker_path: str,
    marker_deadline: float,
    hard_deadline: float,
) -> bool:
    """Poll for the marker file while continuing to service agy requests."""
    deadline = min(marker_deadline, hard_deadline)
    eof = False
    while time.monotonic() < deadline:
        if marker_written(marker_path):
            return True
        if eof:
            time.sleep(min(0.1, max(0.0, deadline - time.monotonic())))
            continue
        msg = next_message(inbox, deadline)
        if msg is _EOF:
            eof = True
        elif msg is not None:
            handle_incoming_message(proc, msg)
    return marker_written(marker_path)


def run_probe(
    agy_bin: str,
    marker_timeout: float,
    hard_timeout: float,
) -> int:
    """Execute the ACP MCP self-test and return EXIT_LAUNCHED/NOT_LAUNCHED/UNAVAILABLE."""
    temp_dir = tempfile.mkdtemp(prefix="civiltekk-agy-probe-")
    marker_path = os.path.join(temp_dir, "mcp-launched.marker")
    proc: Optional[subprocess.Popen] = None
    inbox: "Optional[queue.Queue[Any]]" = None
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
        inbox = start_reader(proc)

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
        init_resp = read_until_response(proc, inbox, 1, hard_deadline)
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
        sess_resp = read_until_response(proc, inbox, 2, hard_deadline)
        if sess_resp is None or "error" in sess_resp:
            print("unavailable: agy ACP session/new failed or timed out")
            return EXIT_UNAVAILABLE

        result = sess_resp.get("result")
        if isinstance(result, dict) and isinstance(result.get("sessionId"), str):
            session_id = result["sessionId"]

        # 3. Wait for marker file (never send session/prompt)
        launched = wait_for_marker(
            proc,
            inbox,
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
            if session_id and inbox is not None and proc.poll() is None:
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
                    read_until_response(
                        proc,
                        inbox,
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
            for stream in (proc.stdin, proc.stdout):
                if stream is not None:
                    try:
                        stream.close()
                    except OSError:
                        pass
        # Windows holds a lock on the marker until the MCP child exits; a
        # leftover temp dir is harmless, so cleanup stays best-effort.
        shutil.rmtree(temp_dir, ignore_errors=True)


def main() -> int:
    parser = argparse.ArgumentParser(
        description="Run a no-quota ACP MCP self-test against agy."
    )
    parser.add_argument(
        "--agy-bin",
        default=None,
        help=(
            "Optional explicit path to agy binary (defaults to AGY_PATH, PATH, "
            "~/.local/bin/agy or %%LOCALAPPDATA%%\\agy\\bin\\agy.exe)"
        ),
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
        print(
            "unavailable: agy binary not found (AGY_PATH, PATH, ~/.local/bin/agy, "
            "%LOCALAPPDATA%\\agy\\bin\\agy.exe)"
        )
        return EXIT_UNAVAILABLE

    return run_probe(agy_bin, args.marker_timeout, args.hard_timeout)


if __name__ == "__main__":
    sys.exit(main())

#!/usr/bin/env python3
"""
Background token tracker for Claude sessions.

Watches ~/.claude/projects/<project_hash>/ for new session JSONL files,
accumulates input/output token counts, and updates the CMUX workspace
description every UPDATE_INTERVAL seconds.

Usage: token-tracker.py <cwd> <agent> <model> <cmux_workspace_id> <cmux_socket_path>
"""

import json
import os
import subprocess
import sys
import time

UPDATE_INTERVAL = 8  # seconds between CMUX updates

CMUX_BIN = "/Applications/cmux.app/Contents/Resources/bin/cmux"


def cwd_to_project_hash(cwd: str) -> str:
    return cwd.replace("/", "-").replace(" ", "-")


def find_session_file(project_dir: str, started_at: float) -> str | None:
    """Return the most-recently-created JSONL in project_dir, created after started_at."""
    if not os.path.isdir(project_dir):
        return None
    candidates = []
    for name in os.listdir(project_dir):
        if not name.endswith(".jsonl"):
            continue
        path = os.path.join(project_dir, name)
        mtime = os.path.getmtime(path)
        if mtime >= started_at - 2:  # 2s grace
            candidates.append((mtime, path))
    if not candidates:
        return None
    candidates.sort(reverse=True)
    return candidates[0][1]


def sum_tokens(session_file: str) -> tuple[int, int]:
    """Return (total_input, total_output) across all assistant turns."""
    in_total = out_total = 0
    try:
        with open(session_file) as f:
            for line in f:
                try:
                    obj = json.loads(line)
                except json.JSONDecodeError:
                    continue
                if obj.get("type") != "assistant":
                    continue
                usage = obj.get("message", {}).get("usage", {})
                in_total += (
                    usage.get("input_tokens", 0)
                    + usage.get("cache_read_input_tokens", 0)
                    + usage.get("cache_creation_input_tokens", 0)
                )
                out_total += usage.get("output_tokens", 0)
    except OSError:
        pass
    return in_total, out_total


def fmt(n: int) -> str:
    if n >= 1_000_000:
        return f"{n/1_000_000:.1f}M"
    if n >= 1_000:
        return f"{n/1_000:.1f}K"
    return str(n)


def cmux_update(agent: str, model: str, in_tok: int, out_tok: int,
                ws_id: str, socket: str) -> None:
    icon = "⚡" if agent == "Claude" else "✦"
    desc = f"Model: {model}  ·  ↑{fmt(in_tok)} ↓{fmt(out_tok)}"
    tab_title = f"{icon} {agent} │ {model} │ ↑{fmt(in_tok)} ↓{fmt(out_tok)}"

    env = os.environ.copy()
    env["CMUX_WORKSPACE_ID"] = ws_id
    if socket:
        env["CMUX_SOCKET_PATH"] = socket

    subprocess.run(
        [CMUX_BIN, "workspace-action", "--action", "set-description", "--description", desc],
        env=env, capture_output=True,
    )
    subprocess.run(
        [CMUX_BIN, "rename-tab", tab_title],
        env=env, capture_output=True,
    )


def main() -> None:
    if len(sys.argv) < 6:
        sys.exit(1)

    cwd, agent, model, ws_id, socket = sys.argv[1:6]
    started_at = time.time()
    project_dir = os.path.expanduser(
        f"~/.claude/projects/{cwd_to_project_hash(cwd)}"
    )

    session_file: str | None = None
    last_in = last_out = 0

    while True:
        # Discover session file if not yet found
        if session_file is None:
            session_file = find_session_file(project_dir, started_at)

        if session_file is not None:
            in_tok, out_tok = sum_tokens(session_file)
            if (in_tok, out_tok) != (last_in, last_out):
                last_in, last_out = in_tok, out_tok
                cmux_update(agent, model, in_tok, out_tok, ws_id, socket)

        time.sleep(UPDATE_INTERVAL)


if __name__ == "__main__":
    main()

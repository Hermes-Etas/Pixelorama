#!/usr/bin/env python3
"""Zero-dependency stdio-to-HTTP bridge for Pixelorama's built-in MCP server.

Use this bridge with MCP clients that only support stdio transport (for example
Claude Desktop). It reads newline-delimited JSON-RPC 2.0 messages from stdin,
forwards them to Pixelorama's Streamable HTTP endpoint (default
http://127.0.0.1:3847/mcp), and writes JSON-RPC responses to stdout.
"""

from __future__ import annotations

import argparse
import json
import sys
import urllib.error
import urllib.request


def forward_request(endpoint: str, payload: bytes, timeout: float) -> bytes | None:
    req = urllib.request.Request(
        endpoint,
        data=payload,
        headers={
            "Content-Type": "application/json",
            "Accept": "application/json",
        },
        method="POST",
    )
    try:
        with urllib.request.urlopen(req, timeout=timeout) as resp:
            if resp.status == 202:
                return None
            body = resp.read()
            return body if body.strip() else None
    except urllib.error.HTTPError as exc:
        body = exc.read()
        if body.strip():
            return body
        return _make_error(payload, -32603, f"HTTP {exc.code}: {exc.reason}")
    except urllib.error.URLError as exc:
        return _make_error(
            payload,
            -32000,
            f"Could not reach Pixelorama MCP server at {endpoint}: {exc.reason}. "
            "Make sure Pixelorama is running with --mcp.",
        )


def _make_error(raw_payload: bytes, code: int, message: str) -> bytes | None:
    req_id = None
    try:
        parsed = json.loads(raw_payload.decode("utf-8"))
        if isinstance(parsed, dict):
            if "id" not in parsed:
                return None
            req_id = parsed["id"]
    except Exception:
        pass
    err = {
        "jsonrpc": "2.0",
        "id": req_id,
        "error": {"code": code, "message": message},
    }
    return json.dumps(err).encode("utf-8")


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(
        description="stdio <-> Streamable HTTP bridge for Pixelorama MCP"
    )
    parser.add_argument(
        "--url",
        default="http://127.0.0.1:3847/mcp",
        help="Pixelorama MCP HTTP endpoint (default: http://127.0.0.1:3847/mcp)",
    )
    parser.add_argument(
        "--timeout",
        type=float,
        default=30.0,
        help="Per-request HTTP timeout in seconds (default: 30)",
    )
    args = parser.parse_args(argv)

    for raw_line in sys.stdin.buffer:
        line = raw_line.strip()
        if not line:
            continue
        response = forward_request(args.url, line, args.timeout)
        if response is not None:
            sys.stdout.buffer.write(response.rstrip(b"\r\n") + b"\n")
            sys.stdout.buffer.flush()
    return 0


if __name__ == "__main__":
    raise SystemExit(main())

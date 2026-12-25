#!/usr/bin/env python3
"""Option A: thin server — search is filtered server-side.

Loads `nix-search-tv print` once at startup, scores queries in Python,
and shells out to `preview --json` on detail clicks. Stdlib only.
"""

import argparse
import json
import sys
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path
from urllib.parse import parse_qs, urlparse

# Deployed as xdg.configFile symlinks into per-file store paths, so
# sys.path[0] does not reach the sibling modules; add the (unresolved)
# script directory, where all the symlinks live.
sys.path.insert(0, str(Path(__file__).parent))
import common  # noqa: E402

HERE = Path(__file__).parent  # unresolved: symlinks live here, not in the store
NAMES = {}  # index -> [names]
STATIC = {
    "/": ("a.html", "text/html"),
    "/a.js": ("a.js", "text/javascript"),
    "/preview.js": ("preview.js", "text/javascript"),
    "/style.css": ("style.css", "text/css"),
}


def score(query, name):
    """Rank a name against a query; -1 means no match. fzf-flavoured."""
    q, n = query.lower(), name.lower()
    if not q:
        return 0
    if q == n:
        return 1000
    if n.startswith(q):
        return 600 + len(q)
    idx = n.find(q)
    if idx != -1:
        boundary = 100 if n[idx - 1] in ".-/" else 0
        return 300 + boundary - idx // 10
    # subsequence match with gap/consecutive bonuses
    pos, total, run, prev = 0, 0, 0, -2
    for ch in q:
        nxt = n.find(ch, pos)
        if nxt == -1:
            return -1
        total += 10 + (5 if nxt == prev + 1 else 0) - (nxt - pos)
        pos, prev = nxt + 1, nxt
    return total


def search(query, index, limit=100):
    scored = []
    indexes = NAMES if index in (None, "all") else {index: NAMES.get(index, [])}
    for idx, names in indexes.items():
        for name in names:
            s = score(query, name)
            if s >= 0:
                scored.append((idx, name, s))
    scored.sort(key=lambda t: (-t[2], len(t[1]), t[1]))
    return {
        "query": query,
        "index": index or "all",
        "total": len(scored),
        "results": [
            {"index": idx, "name": name, "score": s} for idx, name, s in scored[:limit]
        ],
    }


class Handler(BaseHTTPRequestHandler):
    def _send(self, code, body, content_type):
        data = body if isinstance(body, bytes) else body.encode()
        self.send_response(code)
        self.send_header("Content-Type", content_type)
        self.send_header("Content-Length", str(len(data)))
        self.send_header("Cache-Control", "no-cache")
        self.end_headers()
        self.wfile.write(data)

    def _json(self, code, obj):
        self._send(code, json.dumps(obj), "application/json")

    def do_GET(self):
        parsed = urlparse(self.path)
        params = parse_qs(parsed.query)
        try:
            if parsed.path in STATIC:
                fname, ctype = STATIC[parsed.path]
                self._send(200, (HERE / fname).read_bytes(), ctype)
            elif parsed.path == "/api/status":
                self._json(
                    200,
                    {
                        "total": sum(len(v) for v in NAMES.values()),
                        "indexes": [
                            {
                                "name": idx,
                                "count": len(names),
                                "last_indexed_at": common.last_indexed(idx),
                            }
                            for idx, names in sorted(NAMES.items())
                        ],
                    },
                )
            elif parsed.path == "/api/search":
                self._json(
                    200,
                    search(
                        params.get("q", [""])[0],
                        params.get("index", [None])[0],
                        int(params.get("limit", ["100"])[0]),
                    ),
                )
            elif parsed.path == "/api/preview":
                self._json(
                    200,
                    common.preview(
                        params.get("index", [""])[0],
                        params.get("name", [""])[0],
                    ),
                )
            else:
                self._json(404, {"error": "not found"})
        except Exception as exc:  # surface, don't hang the browser
            self._json(502, {"error": str(exc)})

    def log_message(self, fmt, *args):
        sys.stderr.write("%s - %s\n" % (self.address_string(), fmt % args))


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--port", type=int, default=8505)
    ap.add_argument("--host", default="127.0.0.1")
    args = ap.parse_args()
    global NAMES
    NAMES = common.load_names()
    print(
        f"nix-search-tv A: {sum(len(v) for v in NAMES.values())} entries "
        f"on http://{args.host}:{args.port}",
        file=sys.stderr,
    )
    ThreadingHTTPServer.allow_reuse_address = True
    ThreadingHTTPServer((args.host, args.port), Handler).serve_forever()


if __name__ == "__main__":
    main()

#!/usr/bin/env python3
"""Static data, filtering in the browser.

Builds one JSON array of names per index at startup (from
`nix-search-tv print`) and serves them as static files. The backend
only answers /api/preview and /api/source; all search/filtering is
client-side JS.
Stdlib only.
"""

import argparse
import gzip
import json
import sys
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path
from urllib.parse import parse_qs, urlparse

# Deployed as xdg.configFile symlinks into per-file store paths, so
# sys.path[0] does not reach the sibling modules; add the (unresolved)
# script directory, where all the symlinks live.
sys.path.insert(0, str(Path(__file__).parent))
import nix_search  # noqa: E402

HERE = Path(__file__).parent  # unresolved: symlinks live here, not in the store
DATA = {}  # index -> (raw bytes, gzipped bytes)
STATIC = {
    "/": ("index.html", "text/html"),
    "/app.js": ("app.js", "text/javascript"),
    "/preview.js": ("preview.js", "text/javascript"),
    "/style.css": ("style.css", "text/css"),
}


class Handler(BaseHTTPRequestHandler):
    def _send(self, code, body, content_type, extra=None):
        self.send_response(code)
        self.send_header("Content-Type", content_type)
        self.send_header("Content-Length", str(len(body)))
        self.send_header("Cache-Control", "no-cache")
        for k, v in (extra or {}).items():
            self.send_header(k, v)
        self.end_headers()
        self.wfile.write(body)

    def _json(self, code, obj):
        self._send(code, json.dumps(obj).encode(), "application/json")

    def do_GET(self):
        parsed = urlparse(self.path)
        params = parse_qs(parsed.query)
        try:
            if parsed.path in STATIC:
                fname, ctype = STATIC[parsed.path]
                self._send(200, (HERE / fname).read_bytes(), ctype)
            elif parsed.path.startswith("/data/") and parsed.path.endswith(".json"):
                index = parsed.path[len("/data/") : -len(".json")]
                if index not in DATA:
                    self._json(404, {"error": f"unknown index {index}"})
                    return
                raw, gz = DATA[index]
                if "gzip" in self.headers.get("Accept-Encoding", ""):
                    self._send(
                        200, gz, "application/json", {"Content-Encoding": "gzip"}
                    )
                else:
                    self._send(200, raw, "application/json")
            elif parsed.path == "/api/indexes":
                self._json(
                    200,
                    {
                        "indexes": [
                            {
                                "name": idx,
                                "count": len(json.loads(raw)),
                                "last_indexed_at": nix_search.last_indexed(idx),
                            }
                            for idx, (raw, _gz) in sorted(DATA.items())
                        ]
                    },
                )
            elif parsed.path == "/api/preview":
                self._json(
                    200,
                    nix_search.preview(
                        params.get("index", [""])[0],
                        params.get("name", [""])[0],
                    ),
                )
            elif parsed.path == "/api/source":
                self._json(
                    200,
                    {
                        "url": nix_search.source(
                            params.get("index", [""])[0],
                            params.get("name", [""])[0],
                        )
                    },
                )
            else:
                self._json(404, {"error": "not found"})
        except Exception as exc:
            self._json(502, {"error": str(exc)})

    def log_message(self, fmt, *args):
        sys.stderr.write("%s - %s\n" % (self.address_string(), fmt % args))


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--port", type=int, default=8506)
    ap.add_argument("--host", default="127.0.0.1")
    args = ap.parse_args()
    global DATA
    for index, names in nix_search.load_names().items():
        raw = json.dumps(names).encode()
        DATA[index] = (raw, gzip.compress(raw))
    print(
        f"nix-search-tv B: {sum(len(json.loads(r)) for r, _ in DATA.values())} "
        f"entries on http://{args.host}:{args.port}",
        file=sys.stderr,
    )
    ThreadingHTTPServer.allow_reuse_address = True
    ThreadingHTTPServer((args.host, args.port), Handler).serve_forever()


if __name__ == "__main__":
    main()

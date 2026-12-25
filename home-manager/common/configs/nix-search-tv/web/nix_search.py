"""Shared helpers for the nix-search-tv web frontends (A and B).

Both servers wrap the same `nix-search-tv` binary and its on-disk cache
($XDG_CACHE_HOME/nix-search-tv, refreshed every 7 days by nix-search-tv
itself). The only difference between A and B is where filtering happens.
"""

import json
import os
import subprocess
from pathlib import Path

BIN = os.environ.get("NIX_SEARCH_TV_BIN", "nix-search-tv")
CACHE_DIR = (
    Path(os.environ.get("XDG_CACHE_HOME", str(Path.home() / ".cache")))
    / "nix-search-tv"
)


def load_names():
    """Run `nix-search-tv print` once; return {index: [names...]}."""
    proc = subprocess.run([BIN, "print"], capture_output=True, text=True, timeout=180)
    if proc.returncode != 0:
        raise RuntimeError(f"nix-search-tv print failed: {proc.stderr[:500]}")
    by_index = {}
    for line in proc.stdout.splitlines():
        if "/ " not in line:
            continue
        index, name = line.split("/ ", 1)
        by_index.setdefault(index, []).append(name)
    return by_index


def last_indexed(index):
    """ISO timestamp of the index's last build, or None."""
    try:
        meta = json.loads((CACHE_DIR / index / "metadata.json").read_text())
        return meta.get("last_indexed_at")
    except (OSError, ValueError):
        return None


_source_cache = {}


def source(index, name):
    """`nix-search-tv source 'index/ name'` — GitHub URL of the
    declaration, cached in memory (the `ns` ctrl-s equivalent)."""
    key = (index, name)
    if key not in _source_cache:
        proc = subprocess.run(
            [BIN, "source", f"{index}/ {name}"],
            capture_output=True,
            text=True,
            timeout=60,
        )
        if proc.returncode != 0:
            raise RuntimeError(
                f"source failed for {index}/ {name}: {proc.stderr[:300]}"
            )
        _source_cache[key] = proc.stdout.strip()
    return _source_cache[key]


_preview_cache = {}


def preview(index, name):
    """`nix-search-tv preview --json 'index/ name'`, cached in memory."""
    key = (index, name)
    if key not in _preview_cache:
        proc = subprocess.run(
            [BIN, "preview", "--json", f"{index}/ {name}"],
            capture_output=True,
            text=True,
            timeout=60,
        )
        if proc.returncode != 0:
            raise RuntimeError(
                f"preview failed for {index}/ {name}: {proc.stderr[:300]}"
            )
        _preview_cache[key] = json.loads(proc.stdout)
    return _preview_cache[key]

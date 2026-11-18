#!/usr/bin/env python3
"""conf-to-nix: convert a JSON or TOML settings file to Nix syntax.

Usage:
    conf-to-nix [path/to/file]

The format is detected from the file extension (.json / .toml). If the
extension is unknown, the file is auto-detected by trying JSON first, then
TOML.

Without an argument it opens a file-picker dialog (kdialog on Plasma, zenity
as fallback), then falls back to a terminal prompt, then to
~/.config/zed/settings.json.
"""

import json
import os
import sys
import tomllib
from datetime import datetime, timezone

from _acquire import pick_with_gui, stdin_is_tty


def to_nix(v, ind=0):
    sp = "  " * ind
    if isinstance(v, dict):
        if not v:
            return "{ }"
        items = []
        for k, x in v.items():
            key = (
                k
                if (k.replace("_", "").isalnum() and not k[0].isdigit())
                else json.dumps(k)
            )
            items.append(f"{sp}  {key} = {to_nix(x, ind + 1)};")
        return "{\n" + "\n".join(items) + f"\n{sp}}}"
    if isinstance(v, list):
        # Nix lists are space-separated (commas are not valid Nix syntax)
        return "[ ]" if not v else "[ " + " ".join(to_nix(x) for x in v) + " ]"
    if v is True:
        return "true"
    if v is False:
        return "false"
    if v is None:
        return "null"
    if isinstance(v, str):
        return json.dumps(v)
    if isinstance(v, datetime):
        # Nix has no date type; render as a quoted RFC3339 string
        return json.dumps(v.astimezone(timezone.utc).isoformat())
    if isinstance(v, float):
        return repr(v)
    return str(v)


def _parse(path):
    """Parse `path` as JSON or TOML, detected by extension (or auto-detect)."""
    lower = path.lower()
    try:
        if lower.endswith(".json"):
            with open(path) as f:
                return json.load(f)
        if lower.endswith((".toml", ".conf")):
            with open(path, "rb") as f:
                return tomllib.load(f)
        # Unknown extension: auto-detect — try JSON first, then TOML.
        with open(path, "rb") as f:
            raw = f.read()
        try:
            return json.loads(raw)
        except (json.JSONDecodeError, UnicodeDecodeError):
            return tomllib.loads(raw)
    except FileNotFoundError:
        print(f"error: file not found: {path}", file=sys.stderr)
        sys.exit(1)
    except json.JSONDecodeError as e:
        print(f"error: invalid JSON in {path}: {e}", file=sys.stderr)
        sys.exit(1)
    except tomllib.TOMLDecodeError as e:
        print(f"error: invalid TOML in {path}: {e}", file=sys.stderr)
        sys.exit(1)


def main():
    path = sys.argv[1] if len(sys.argv) > 1 else ""
    if not path:
        path = pick_with_gui("Select a JSON or TOML settings file")
    if not path and stdin_is_tty():
        path = input("Path to JSON/TOML file: ").strip()
    if not path:
        path = os.path.expanduser("~/.config/zed/settings.json")
    print(to_nix(_parse(path)))


if __name__ == "__main__":
    main()

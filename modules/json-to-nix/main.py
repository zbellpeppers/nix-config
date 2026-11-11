#!/usr/bin/env python3
"""json-to-nix: convert a JSON settings file to Nix syntax.

Usage:
    json-to-nix [path/to/file.json]

Without an argument it opens a file-picker dialog (kdialog on Plasma,
zenity as fallback), then falls back to a terminal prompt, then to
~/.config/zed/settings.json.
"""

import json
import os
import sys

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
    return str(v)


def main():
    path = sys.argv[1] if len(sys.argv) > 1 else ""
    if not path:
        path = pick_with_gui("Select a JSON settings file")
    if not path and stdin_is_tty():
        path = input("Path to JSON file: ").strip()
    if not path:
        path = os.path.expanduser("~/.config/zed/settings.json")
    try:
        with open(path) as f:
            data = json.load(f)
    except FileNotFoundError:
        print(f"error: file not found: {path}", file=sys.stderr)
        sys.exit(1)
    except json.JSONDecodeError as e:
        print(f"error: invalid JSON in {path}: {e}", file=sys.stderr)
        sys.exit(1)
    print(to_nix(data))


if __name__ == "__main__":
    main()

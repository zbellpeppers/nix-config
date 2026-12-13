"""Swap mcp-nixos's `nix` tool docstring for the repo's condensed
description.txt. Anchor-asserted: an upstream bump that moves the docstring
boundaries fails the build loudly (pattern: pi/ai-memory/ai-memory-patch-bridge.py).

Usage: python3 patch-description.py <description.txt>   (cwd = source root)
"""

import pathlib
import sys

desc_path = sys.argv[1]
matches = list(pathlib.Path(".").rglob("mcp_nixos/server.py"))
assert len(matches) == 1, f"expected 1 mcp_nixos/server.py, found {len(matches)}"
server = matches[0]
src = server.read_text()

start = '"""Query NixOS, Home Manager, Darwin, FlakeHub'
assert src.count(start) == 1, f"docstring start anchor x{src.count(start)}"
i = src.index(start)
close = '\n    """'
j = src.index(close, i)
new_doc = '"""' + pathlib.Path(desc_path).read_text().rstrip("\n") + close
server.write_text(src[:i] + new_doc + src[j + len(close):])
print(f"mcp-nixos: nix docstring -> {len(new_doc)} chars")
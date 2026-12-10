"""Inject reviewed tool-description overrides into the generated ai-memory-pi
bridge. Runs at build time (king/pi/default.nix runCommand) after
install-hooks generates the bridge; the asserts fail the build loudly if an
upstream ai-memory bump moves either anchor."""

import json
import sys

bridge_path, desc_path = sys.argv[1], sys.argv[2]
src = open(bridge_path).read()
overrides = json.load(open(desc_path))

anchor_line = "          description: tool.description,"
anchor_set = "const DIRECT_TOOLS = new Set("
assert src.count(anchor_line) == 1, f"description anchor x{src.count(anchor_line)}"
assert src.count(anchor_set) == 1, f"DIRECT_TOOLS anchor x{src.count(anchor_set)}"

inject = (
    "// Reviewed description overrides from home-manager/king/pi/"
    "ai-memory-descriptions.json;\n// tools not listed here keep their "
    "upstream (server-provided) description.\nconst AIMEM_DESC_OVERRIDES = "
    + json.dumps(overrides, ensure_ascii=False)
    + ";\n"
)
src = src.replace(anchor_set, inject + anchor_set)
src = src.replace(
    anchor_line,
    "          description: AIMEM_DESC_OVERRIDES[tool.name] ?? tool.description,",
)
open(bridge_path, "w").write(src)
print(f"ai-memory bridge: injected {len(overrides)} description overrides")

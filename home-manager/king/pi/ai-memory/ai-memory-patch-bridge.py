"""Inject reviewed tool-description overrides into the generated ai-memory-pi
bridge. Runs at build time (king/pi/default.nix runCommand) after
install-hooks generates the bridge; the asserts fail the build loudly if an
upstream ai-memory bump moves any anchor. Also retargets the bridge's
tool_search references at semantic_tool_search (the built-in tool_search is
disabled via `-builtin:tool-search` in king/pi/default.nix)."""

import json
import sys

bridge_path, desc_path = sys.argv[1], sys.argv[2]
src = open(bridge_path).read()
overrides = json.load(open(desc_path))

anchor_line = "          description: tool.description,"
anchor_set = "const DIRECT_TOOLS = new Set("
anchor_guideline = "use tool_search to discover and load them when needed."
anchor_selfenable = 'pi.setActiveTools([...new Set([...pi.getActiveTools(), "tool_search"])])'
assert src.count(anchor_line) == 1, f"description anchor x{src.count(anchor_line)}"
assert src.count(anchor_set) == 1, f"DIRECT_TOOLS anchor x{src.count(anchor_set)}"
assert src.count(anchor_guideline) == 1, f"guideline anchor x{src.count(anchor_guideline)}"
assert src.count(anchor_selfenable) == 1, f"self-enable anchor x{src.count(anchor_selfenable)}"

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
src = src.replace(
    anchor_guideline,
    "use semantic_tool_search to discover and load them when needed.",
)
src = src.replace(
    anchor_selfenable,
    'pi.setActiveTools([...new Set([...pi.getActiveTools(), "semantic_tool_search"])])',
)
open(bridge_path, "w").write(src)
print(f"ai-memory bridge: injected {len(overrides)} description overrides; retargeted tool_search -> semantic_tool_search")

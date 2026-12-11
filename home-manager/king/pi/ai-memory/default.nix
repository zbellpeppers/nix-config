# ai-memory pi extension: generated at build time by the ai-memory
# installer (`install-hooks --agent pi --apply`) from the flake input's
# package, so every ai-memory bump regenerates it — no manual re-vendoring.
# Pure local generation; the bearer token resolves at runtime from
# ~/.local/share/ai-memory/auth-token, so no secret enters the store.
# Consumed by pi/default.nix; Pi auto-discovers the deployed file in
# ~/.pi/agent/extensions/, so it is deliberately NOT in the extensions list.
{ pkgs, lib, inputs }:
let
  # Only these stay direct (declared every turn); the rest register as
  # deferred and load on demand via tool_search (~20k first-turn tokens
  # saved; upstream ai-memory#2428).
  directTools = [
    "memory_query"
    "memory_read_page"
    "memory_recent"
    "memory_read_session_observations"
    "memory_handoff_begin"
    "memory_handoff_list"
    "memory_handoff_accept"
    "memory_write_page"
  ];
in
pkgs.runCommand "ai-memory-pi-extension" {
  nativeBuildInputs = [ pkgs.python3 ];
} ''
  mkdir -p $TMP/home $TMP/agent
  HOME=$TMP/home PI_CODING_AGENT_DIR=$TMP/agent \
    AI_MEMORY_PI_DIRECT_TOOLS='${builtins.toJSON directTools}' \
    ${lib.getExe inputs.ai-memory.packages.${pkgs.system}.default} \
    install-hooks --agent pi --apply --capture-assistant --server-url http://127.0.0.1:49374
  mkdir -p $out
  cp $TMP/agent/extensions/ai-memory-pi.ts $out/ai-memory-pi.ts
  # swap the pass-through description for reviewed overrides (first-turn
  # token cost); the script's asserts fail the build on upstream drift
  python3 ${./ai-memory-patch-bridge.py} \
    $out/ai-memory-pi.ts ${./ai-memory-descriptions.json}
''
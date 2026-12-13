# ai-memory pi integration: the generated bridge extension + its auth token.
# Imported by pi/default.nix.
#
# The extension is generated at build time by the ai-memory installer
# (`install-hooks --agent pi --apply`) from the flake input's package, so
# every ai-memory bump regenerates it — no manual re-vendoring. Pure local
# generation; the bearer token resolves at runtime from
# ~/.local/share/ai-memory/auth-token, so no secret enters the store. Pi
# auto-discovers the deployed file in ~/.pi/agent/extensions/, so it is
# deliberately NOT in the extensions list.
{
  config,
  lib,
  pkgs,
  inputs,
  ...
}:
{
  home.file.".pi/agent/extensions/ai-memory-pi.ts".source =
    let
      # Partial direct (2026-12-13): four tools direct — the high-frequency
      # trio (self-review calls read_session_observations every window) plus
      # read_page (the read-half of the query loop; 38 calls/2d nix-config).
      # recent stays deferred — 2 calls total; the SessionStart briefing
      # covers session-start discovery. Everything else registers deferred —
      # tool_search carries discovery (auto-recall skips extension tools).
      # auto-recall's briefing is unaffected — it queries the server over
      # HTTP, not the pi tool. Adjust this list to change the split.
      directTools = [
        "memory_query"
        "memory_write_page"
        "memory_read_session_observations"
        "memory_read_page"
      ];
      ext =
        pkgs.runCommand "ai-memory-pi-extension"
          {
            nativeBuildInputs = [ pkgs.python3 ];
          }
          ''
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
          '';
    in
    # point at the file inside $out — linking the directory itself leaves a
    # directory at the extensions path, which pi's loader ignores (no memory tools)
    "${ext}/ai-memory-pi.ts";

  # Auth for the generated extension: out-of-store symlink to the user-scoped
  # aim_ key so the secret never enters the store and rotation needs no
  # rebuild.
  home.file.".local/share/ai-memory/auth-token".source =
    config.lib.file.mkOutOfStoreSymlink "/run/agenix/ai_memory_pi_key";
}

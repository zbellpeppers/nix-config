# ai-memory for hermes — lifecycle hooks + routing skills, generated from the
# flake input's own installer at build time (every ai-memory bump
# regenerates, no manual re-vendoring).
#
# The server is the system service (hosts/king/ai/ai-memory.nix, :49374), so
# no per-user service: setup runs with --no-service. Its self-check needs the
# server, unreachable in the build sandbox, so the generation tolerates a
# non-zero setup exit but requires the skills to exist.
#
# Auth: the hook CLI reads [auth] bearer_token_file = auth-tokens/default in
# the data dir. It is an out-of-store symlink to the user-scoped aim_ key
# (agenix ai_memory_pi_key — legacy name; pi was the original consumer), so
# no secret enters the store and key rotation needs no rebuild. Writes
# attribute to that key's user (zachary's own account) — by design.
#
# `ai-memory setup` does NOT write hermes' hooks itself (its own output says
# "ai-memory does not write that file") — the hooks: block below is the block
# it prints, with the absolute store path (the gateway unit's curated PATH has
# no `ai-memory`). hooks_auto_accept covers the headless gateway's first-use
# consent (shell_hooks.py: allowlist or auto-accept; no CLI to approve).
{ config, inputs, lib, pkgs, ... }:
let
  ai-memory = inputs.ai-memory.packages.${pkgs.system}.default;
  dataDir = "/home/zachary/.local/share/ai-memory";
  serverUrl = "http://127.0.0.1:49374";

  # One hook per lifecycle event; command is a bare argv line (hermes splits
  # it without a shell). Event names per ai-memory's hermes integration.
  hookEvent = aiEvent: {
    command = "${lib.getExe ai-memory} --data-dir ${dataDir} hook --event ${aiEvent} --agent hermes --server-url ${serverUrl}";
    timeout = 20;
  };
  hooks = {
    pre_tool_call = [ (hookEvent "pre-tool-use") ];
    post_tool_call = [ (hookEvent "post-tool-use") ];
    on_session_start = [ (hookEvent "session-start") ];
    # pre_llm_call captures each prompt and brings the pending handoff into
    # the next turn; on_session_end marks a turn; on_session_finalize ends
    # the session. A gateway session that expires idle is never finalized —
    # close it with `ai-memory finalize-session --agent hermes`.
    pre_llm_call = [ (hookEvent "user-prompt-submit") ];
    on_session_end = [ (hookEvent "stop") ];
    on_session_finalize = [ (hookEvent "session-end") ];
  };

  # Skills: setup writes <skill>/SKILL.md dirs under $HERMES_HOME/skills.
  ai-memory-hermes-skills = pkgs.runCommand "ai-memory-hermes-skills" { } ''
    export HOME=$TMP/home HERMES_HOME=$TMP/home/.hermes
    mkdir -p "$HOME"
    ${lib.getExe ai-memory} setup --yes --agent hermes --no-service || true
    test -f "$HERMES_HOME/skills/ai-memory-retrieval/SKILL.md"
    mkdir -p "$out"
    cp -r "$HERMES_HOME"/skills/ai-memory-* "$out"/
  '';
  skillNames = builtins.attrNames (builtins.readDir ai-memory-hermes-skills);
in
{
  services.hermes-agent = {
    settings = {
      hooks_auto_accept = true;
      inherit hooks;
    };

    # Install each generated skill to skills/<name>/SKILL.md. hermesHomeFiles
    # writes STRING values as file content (paths are copied), so readFile the
    # generated SKILL.md — a bare "${drv}/..." string would write the path
    # itself as the file content (the old bug: junk files at HERMES_HOME root).
    hermesHomeFiles = builtins.listToAttrs (map (name: {
      name = "skills/${name}/SKILL.md";
      value = builtins.readFile "${ai-memory-hermes-skills}/${name}/SKILL.md";
    }) (builtins.filter (n: builtins.match "ai-memory-.*" n != null) skillNames));
  };

  # Hook CLI auth (see header).
  home.file.".local/share/ai-memory/auth-tokens/default".source =
    config.lib.file.mkOutOfStoreSymlink "/run/agenix/ai_memory_pi_key";
  # <data-dir>/auth-token (singular): the hook CLI's persisted-copy fallback
  # that makes spool envelopes `Static` (drainable). Without it, spooled
  # events are `Anonymous` and can never drain against the auth-required
  # server (401, and the live-token retry only applies to Static entries —
  # they sit at attempts=0 until the 7-day TTL eats them). Same key as
  # above: keep both symlinks so rotation stays rebuild-free.
  home.file.".local/share/ai-memory/auth-token".source =
    config.lib.file.mkOutOfStoreSymlink "/run/agenix/ai_memory_pi_key";
}
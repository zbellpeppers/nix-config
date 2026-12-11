# ai-memory for hermes — lifecycle hooks + routing skills generated from the
# flake input's installer at build time (every ai-memory bump regenerates; no
# manual re-vendoring).
#
# The server is the system service (hosts/king/ai/ai-memory.nix, :49374), so
# setup runs with --no-service. Its self-check needs the server, unreachable
# in the build sandbox — generation tolerates a non-zero setup exit but
# requires the skills to exist.
#
# Auth: the hook CLI reads [auth] bearer_token_file = auth-tokens/default in
# the data dir — an out-of-store symlink to the user-scoped aim_ key (agenix
# ai_memory_pi_key; legacy name: pi was the original consumer). No secret
# enters the store and rotation needs no rebuild; writes attribute to that
# key's user (zachary's own account) — by design.
#
# `ai-memory setup` does NOT write hermes' hooks — the hooks: block below is
# the block it prints, with the absolute store path (the gateway's curated
# PATH has no `ai-memory`). hooks_auto_accept covers the headless gateway's
# first-use consent (there is no CLI to approve).
{ config, inputs, lib, pkgs, ... }:
let
  ai-memory = inputs.ai-memory.packages.${pkgs.system}.default;
  dataDir = "/home/zachary/.local/share/ai-memory";
  serverUrl = "http://127.0.0.1:49374";

  # One hook per lifecycle event; command is a bare argv line (hermes splits
  # it without a shell).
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
    # the session. Idle-expired gateway sessions are never finalized — close
    # with `ai-memory finalize-session --agent hermes`.
    pre_llm_call = [ (hookEvent "user-prompt-submit") ];
    on_session_end = [ (hookEvent "stop") ];
    on_session_finalize = [ (hookEvent "session-end") ];
  };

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

    # hermesHomeFiles writes STRING values as file content (paths are copied),
    # so readFile the generated SKILL.md — a bare "${drv}/..." string would
    # write the path itself as content (the old bug: junk files at HERMES_HOME
    # root).
    hermesHomeFiles = builtins.listToAttrs (map (name: {
      name = "skills/${name}/SKILL.md";
      value = builtins.readFile "${ai-memory-hermes-skills}/${name}/SKILL.md";
    }) (builtins.filter (n: builtins.match "ai-memory-.*" n != null) skillNames));
  };

  # Hook CLI auth (see header).
  home.file.".local/share/ai-memory/auth-tokens/default".source =
    config.lib.file.mkOutOfStoreSymlink "/run/agenix/ai_memory_pi_key";
  # The singular <data-dir>/auth-token symlink (hook CLI persisted-copy
  # fallback — without it spooled events are `Anonymous` and never drain) is
  # declared ONCE in ../pi/default.nix; both agents share the key.
}
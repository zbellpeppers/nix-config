# MCP servers (rendered to config.yaml mcp_servers); tool schemas
# auto-defer behind tool_search.
{ lib, pkgs, inputs, ... }:
{
  services.hermes-agent.mcpServers = {
    # Gateway PATH omits Nix profiles, so `nix`/`git` wouldn't resolve —
    # pin the profile/system bins, and cd into the flake repo first so a
    # pathless `flake-inputs` (reads CWD) resolves this repo.
    "mcp-nixos" = {
      command =
        let
          wrap = pkgs.writeShellScriptBin "mcp-nixos-cwd" ''
            cd /home/zachary/nix-config || exit 1
            exec ${pkgs.mcp-nixos}/bin/mcp-nixos "$@"
          '';
        in
        "${wrap}/bin/mcp-nixos-cwd";
      env = {
        PATH = "/nix/var/nix/profiles/default/bin:/run/current-system/sw/bin:/home/zachary/.nix-profile/bin:/nix/profile/bin:/etc/profiles/per-user/zachary/bin";
      };
    };
    # Fetch up-to-date documentation for libraries and frameworks.
    "context7" = {
      command = lib.getExe pkgs.context7-mcp;
    };
    # Free local URL fetcher (HTML → markdown, no API keys).
    "mcp-server-fetch" = {
      command = lib.getExe pkgs.mcp-server-fetch;
    };
    # Web search + page reading via the self-hosted SearXNG (replaces the
    # built-in web_search/web_extract tools).
    "mcp-searxng" = {
      command = lib.getExe pkgs.mcp-searxng;
      env = {
        SEARXNG_URL = "https://searxng.bpf.onl";
      };
    };
    # ai-memory: long-term memory (git-backed wiki + derived index; the server
    # is hosts/king/ai/ai-memory.nix). The stdio mcp-bridge forwards to the
    # local tokenless server, so this entry carries no token. Hermes is a
    # static MCP client — the routing skills (hermes/skills/ai-memory-*) tell
    # the model to pass workspace/project on project-scoped calls.
    "ai-memory" = {
      command =
        let
          bridge = pkgs.writeShellScriptBin "ai-memory-mcp-bridge" ''
            exec ${lib.getExe inputs.ai-memory.packages."x86_64-linux".default} mcp-bridge --no-session-id --server-url http://127.0.0.1:49374/mcp --data-dir /var/lib/ai-memory "$@"
          '';
        in
        "${bridge}/bin/ai-memory-mcp-bridge";
    };
  };
}

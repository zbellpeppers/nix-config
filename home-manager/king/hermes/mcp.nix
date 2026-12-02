# MCP servers (rendered to config.yaml mcp_servers); tool schemas
# auto-defer behind tool_search.
{ lib, pkgs, ... }:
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
  };
}

# Declarative MCP servers for the home-manager `programs.mcp` module
# (writes ~/.config/mcp/mcp.json for clients like zed).
#
# pi no longer consumes this attrset: its ~/.pi/agent/mcp.json is
# hand-maintained at home-manager/king/pi/mcp.json (installed via
# home.file by home-manager/king/pi/default.nix). The two can drift —
# sync manually.

{
  lib,
  pkgs,
  ...
}:
{
  programs.mcp.enable = true;

  programs.mcp.servers = {
    "mcp-nixos" = {
      command = lib.getExe pkgs.mcp-nixos;
      exposure = "direct";
      # Version history is a rare query; keep it out of every prompt.
      toolExposure = {
        nix_versions = "codemode";
      };
      description = "Query NixOS system configuration, services, and options";
    };
    context7 = {
      command = lib.getExe pkgs.context7-mcp;
      description = "Fetch up-to-date documentation for libraries and frameworks";
    };
    "codebase-memory" = {
      command = lib.getExe pkgs.codebase-memory-mcp;
      description = "Persistent memory and code graph analysis for codebases";
    };
    time = {
      command = lib.getExe pkgs.mcp-server-time;
      description = "Current time and timezone conversion queries";
    };
    docker = {
      # Not in nixpkgs; npx fetches the npm package at spawn (no lockfile).
      # Absolute store path so this works regardless of the spawning PATH.
      command = "${pkgs.nodejs}/bin/npx";
      args = [
        "-y"
        "@hypnosis/docker-mcp-server"
      ];
      description = "Docker container, image, and log management via the user-mode socket";
    };
    searxng = {
      command = lib.getExe pkgs.mcp-searxng;
      exposure = "direct";
      # Core search + URL read are direct; the meta tools are rarely needed.
      toolExposure = {
        searxng_search_suggestions = "codemode";
        searxng_instance_info = "codemode";
      };
      env = {
        SEARXNG_URL = "https://searxng.bpf.onl";
      };
      description = "Metasearch the web via a self-hosted SearXNG instance";
    };
    github = {
      command = lib.getExe pkgs.github-mcp-server;
      args = [ "stdio" ];
      # 46 tools: too many to declare in every prompt. deferred = reachable
      # via tool_search (auto-activated by pi) and from codemode; the
      # read-loop tools are pinned direct so common queries skip the
      # discovery round-trip.
      exposure = "deferred";
      toolExposure = {
        search_repositories = "direct";
        search_issues = "direct";
        search_pull_requests = "direct";
        issue_read = "direct";
        pull_request_read = "direct";
      };
      env = {
        GITHUB_PERSONAL_ACCESS_TOKEN.file = "/run/agenix/github_access_token";
      };
      description = "GitHub repository, issue, PR, and code operations";
    };
  };
}

# Declarative MCP for home-manager programs.mcp (~/.config/mcp/mcp.json, e.g. zed).
# NOTE: pi uses its own hand-maintained ~/.pi/agent/mcp.json — these can drift.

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
      # not in nixpkgs — npx at spawn; absolute path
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
      # deferred; read-loop tools pinned direct to skip discovery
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

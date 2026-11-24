# Declarative MCP servers, shared between the home-manager `programs.mcp`
# module (writes ~/.config/mcp/mcp.json for clients like zed) and pi (which
# only reads ~/.pi/agent/mcp.json).
#
# `programs.mcp.servers` is the single source of truth. The home-manager
# module renders the XDG file for its supported clients; the `home.file`
# below renders pi's file from the same attrset. Add/edit a server once.
#
# Field mapping to pi:
#   command/args/env/url  — supported natively by pi
#   description/exposure/ — freeform, passed through (pi-specific extras).
#   toolExposure          — per-tool exposure override; keys are exact server
#                           tool names (or * patterns), wins over server-level.
#
# Commands reference pkgs.* rather than /run/current-system paths so this
# survives a wipe-and-reinstall (the old hand-maintained mcp.json did not).
#
# The attrset was bootstrapped from the live ~/.pi/agent/mcp.json with
# `conf-to-nix` (modules/conf-to-nix); keep the two in sync by regenerating
# it after any manual change.

{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.programs.mcp.servers;

  # pi tolerates unknown fields and derives the transport (stdio vs http)
  # from `command` vs `url` itself, so no `type` synthesis is needed.
  # Env vars given as `{ file = ...; }` file refs (e.g. age secrets) are
  # turned into a wrapper script that cats the file into the environment
  # before exec'ing the server — the same treatment home-manager's client
  # integrations apply, since pi's `env` values must be plain strings.
  piServers = lib.mapAttrs (
    name: server:
    lib.hm.mcp.transformMcpServer {
      inherit server;
      extraTransforms = [ (lib.hm.mcp.wrapEnvFilesCommand { inherit pkgs name; }) ];
    }
  ) cfg;
in
{
  # Writes ~/.config/mcp/mcp.json (for clients like zed) in addition to the
  # pi file rendered below.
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
    playwright = {
      command = lib.getExe pkgs.playwright-mcp;
      description = "Browser automation and web page interaction via Playwright";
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
    memory = {
      command = lib.getExe pkgs.mcp-server-memory;
      env = {
        MEMORY_FILE_PATH = "~/nix-config/memory.jsonl";
      };
      description = "Knowledge-graph-based memory for facts and context";
    };
    firecrawl = {
      command = lib.getExe pkgs.firecrawl-mcp;
      env = {
        FIRECRAWL_API_KEY.file = "/run/agenix/firecrawl_api_key";
      };
      description = "Web scraping, search, and extraction via Firecrawl";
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

  # pi reads user-level servers from ~/.pi/agent/mcp.json only. Render it
  # from the shared attrset so pi tracks programs.mcp.servers exactly.
  # NOTE: home.file keys are relative to ~/.local/share, so the ".pi" key
  # (leading dot) is what places this under ~/.pi/.
  home.file.".pi/agent/mcp.json".source = pkgs.writeText "pi-mcp.json" (
    builtins.toJSON { mcpServers = piServers; }
  );
}

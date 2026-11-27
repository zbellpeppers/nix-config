{
  lib,
  pkgs,
  ...
}:
{
  home.packages = with pkgs; [
    # Dependency of pi-memory
    nur.repos.mattrobenolt.qmd
  ];

  programs.pi-coding-agent = {
    enable = true;
    context = ./context.md;

    models = {
      providers = {
        radiance = {
          api = "openai-completions";
          # pi resolves apiKey values starting with "!" by running the rest as a
          # shell command and using stdout as the key (models.json feature).
          apiKey = "!cat /run/agenix/radiance_api_key";
          baseUrl = "http://127.0.0.1:8000/v1";
          models = [
            {
              id = "qwen";
              contextWindow = 200000;
            }
            {
              id = "inkling";
              contextWindow = 262144;
            }
          ];
        };
      };
    };

    settings = {
      # Model and Thinking
      defaultProvider = "radiance";
      defaultModel = "qwen";

      # Tools
      defaultTools = [
        "read"
        "bash"
        "edit"
        "write"
        "grep"
        "find"
        "ls"
      ];

      # Resources
      packages = [
        "npm:pi-open-tui"
        "npm:billion-context"
        "npm:pi-subagents"
        "npm:@heyhuynhgiabuu/pi-pretty"
        "npm:@juicesharp/rpiv-ask-user-question"
        "npm:@juicesharp/rpiv-todo"
        "npm:@juicesharp/rpiv-workflow"
        "npm:@juicesharp/rpiv-btw"
        "npm:context-mode"
        "npm:pi-hermes-memory"
      ];
      extensions = [
        "pi-open-tui"
        "billion-context"
        "pi-subagents"
        "pi-pretty"
        "rpiv-ask-user-question"
        "rpiv-todo"
        "rpiv-workflow"
        "rpiv-btw"
        "context-mode"
        "npm:pi-hermes-memory"
      ];
    };
  };

  # pi's MCP config, rendered to ~/.pi/agent/mcp.json (home.file keys are
  # relative to ~/.local/share; the leading dot lands under ~/.pi/).
  # Hand-maintained — no transform; commands via lib.getExe so paths stay
  # fresh across nixpkgs updates.
  home.file.".pi/agent/mcp.json".source = pkgs.writeText "pi-mcp.json" (
    builtins.toJSON {
      mcpServers = {
        "mcp-nixos" = {
          command = lib.getExe pkgs.mcp-nixos;
          description = "Query NixOS system configuration, services, and options";
          exposure = "direct";
          toolExposure = {
            nix_versions = "codemode";
          };
        };
        "context7" = {
          command = lib.getExe pkgs.context7-mcp;
          description = "Fetch up-to-date documentation for libraries and frameworks";
          exposure = "direct";
        };
        "codebase-memory" = {
          command = lib.getExe pkgs.codebase-memory-mcp;
          description = "Persistent memory and code graph analysis for codebases";
          exposure = "codemode";
        };
        "docker" = {
          # Not in nixpkgs; npx fetches the npm package at spawn (no lockfile).
          # Absolute store path so this works regardless of the spawning PATH.
          command = "${pkgs.nodejs}/bin/npx";
          args = [
            "-y"
            "@hypnosis/docker-mcp-server"
          ];
          description = "Docker container, image, and log management via the user-mode socket";
        };
        "searxng" = {
          command = lib.getExe pkgs.mcp-searxng;
          env = {
            SEARXNG_URL = "https://searxng.bpf.onl";
          };
          exposure = "direct";
          toolExposure = {
            searxng_search_suggestions = "codemode";
            searxng_instance_info = "codemode";
          };
          description = "Metasearch the web via a self-hosted SearXNG instance";
        };
        "github" = {
          command = lib.getExe pkgs.github-mcp-server;
          args = [ "stdio" ];
          # 46 tools: deferred = reachable via tool_search (auto-activated
          # by pi); the read-loop tools are pinned direct so common queries
          # skip the discovery round-trip.
          exposure = "deferred";
          toolExposure = {
            search_repositories = "direct";
            search_issues = "direct";
            search_pull_requests = "direct";
            issue_read = "direct";
            pull_request_read = "direct";
          };
          env = {
            GITHUB_PERSONAL_ACCESS_TOKEN = "!cat /run/agenix/github_access_token";
          };
          description = "GitHub repository, issue, PR, and code operations";
        };
      };
    }
  );
}

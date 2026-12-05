{
  lib,
  pkgs,
  modules,
  ...
}:
{
  imports = [ ./skills ];

  # self-maintained package — tracks upstream without waiting on nixpkgs
  programs.pi-coding-agent.package = pkgs.callPackage modules.pi-coding-agent { };

  programs.pi-coding-agent = {
    enable = true;

    models = {
      providers = {
        radiance = {
          api = "openai-completions";
          # "!" prefix: run as shell command, stdout becomes the key
          apiKey = "!cat /run/agenix/radiance_api_key";
          baseUrl = "http://127.0.0.1:8000/v1";
          models = [
            {
              id = "qwen";
              contextWindow = 524288;
            }
            {
              id = "qwen4";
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

      # embedded, fully local; embedder = llama-cpp sidecar (:9931)
      pi-memory-mem0 = {
        mode = "embedded";
        memoryMode = "hybrid";
        userId = "zachary";
        oss = {
          llm = {
            provider = "radiance";
            config = {
              model = "qwen";
            };
          };
          embedder = {
            provider = "openai";
            config = {
              apiKey = "llama.cpp";
              baseURL = "http://127.0.0.1:9931/v1";
              model = "qwen3-embedding";
            };
          };
          vectorStore = {
            provider = "memory";
            config = {
              dimension = 1024;
            };
          };
        };
      };

      # pi-smart-compact: verified compaction + recoverable cleanup.
      # background strategy precomputes summaries at idle boundaries,
      # hiding compaction latency on the local GPU (precompact's niche,
      # built in — do not also install pi-precompact: competing
      # speculative summaries would double GPU spend).
      # settings.json is a store symlink: TUI edits don't persist, so
      # defaults live here. Threshold default: minContextPercent 80.
      smartCompact = {
        autoTriggerStrategy = "background";
      };

      # Tools
      defaultTools = [
        "read"
        "bash"
        "edit"
        "write"
      ];

      # Resources
      packages = [
        "npm:pi-subagents"
        "npm:@juicesharp/rpiv-ask-user-question"
        "npm:@juicesharp/rpiv-todo"
        "npm:@juicesharp/rpiv-workflow"
        "npm:@juicesharp/rpiv-btw"
        "npm:pi-soul"
        "npm:@amaster.ai/pi-memory-mem0"
        "npm:pi-background-tasks"
        "npm:pi-smart-compact"
        "npm:pi-rtk-rewrite"
        # better-sqlite3: pi suppresses peer-dep installs for managed npm
        "npm:better-sqlite3@^12.6.2"
      ];
      extensions = [
        # tokenjuice: compacts bash output pre-model (/tj on|off)
        "${pkgs.callPackage modules.tokenjuice { }}/pi-extension/tokenjuice.js"
        # in-repo: self-review nudge
        "${./self-review/index.ts}"
        # in-repo: commit nudge
        "${./git-commit-nudge/index.ts}"
        "pi-subagents"
        "rpiv-ask-user-question"
        "rpiv-todo"
        "rpiv-workflow"
        "rpiv-btw"
        "pi-soul"
        "pi-memory-mem0"
        "pi-background-tasks"
        "pi-smart-compact"
        # rtk: auto-rewrites bash calls to token-efficient rtk commands
        "rtk-rewrite"
      ];
    };
  };

  home.file.".pi/agent/soul.md".source = ./soul.md;

  # hand-maintained pi MCP config; lib.getExe keeps paths fresh
  home.file.".pi/agent/mcp.json".source = pkgs.writeText "pi-mcp.json" (
    builtins.toJSON {
      mcpServers = {
        "mcp-nixos" = {
          command = lib.getExe pkgs.mcp-nixos;
          description = "Query NixOS system configuration, services, and options";
          exposure = "deferred";
        };
        "context7" = {
          command = lib.getExe pkgs.context7-mcp;
          description = "Fetch up-to-date documentation for libraries and frameworks";
          exposure = "deferred";
        };
        "codebase-memory" = {
          command = lib.getExe pkgs.codebase-memory-mcp;
          description = "Persistent memory and code graph analysis for codebases";
          exposure = "codemode";
        };
        "docker" = {
          # not in nixpkgs — npx fetches at spawn; absolute path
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
        "opnsense" = {
          # PyPI (not nixpkgs); absolute path
          command = "/home/zachary/.local/bin/opnsense-mcp";
          env = {
            # API rides the web server on :8443; self-signed cert
            OPNSENSE_URL = "https://192.168.5.1:8443/api";
            OPNSENSE_API_KEY = "!grep API_KEY /run/agenix/opnsense_api | cut -d= -f2";
            OPNSENSE_API_SECRET = "!grep API_SECRET /run/agenix/opnsense_api | cut -d= -f2";
            OPNSENSE_VERIFY_SSL = "false";
            # writes enabled for vhost migration — revert when done
            OPNSENSE_ALLOW_WRITES = "true";
          };
          exposure = "deferred";
          description = "Manage the OPNsense router via REST API: 81 tools across system, firewall, network, DNS, DHCP, VPN, services, diagnostics; read-only by default, reboot/halt/firmware endpoints hard-blocked";
        };
        "github" = {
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
            GITHUB_PERSONAL_ACCESS_TOKEN = "!cat /run/agenix/github_access_token";
          };
          description = "GitHub repository, issue, PR, and code operations";
        };
      };
    }
  );
}

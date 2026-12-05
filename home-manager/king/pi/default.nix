{
  lib,
  pkgs,
  modules,
  ...
}:
{
  imports = [ ./skills ];

  # Self-maintained pi-coding-agent package (modules registry) so the CLI can
  # track upstream releases without waiting on nixpkgs.
  programs.pi-coding-agent.package = pkgs.callPackage modules.pi-coding-agent { };

  programs.pi-coding-agent = {
    enable = true;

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
              contextWindow = 262144;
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

      # pi-memory-mem0: embedded mode, fully local.
      # LLM (fact extraction) reuses the radiance registry provider; the
      # embedder points at the llama-cpp OpenAI-compatible sidecar
      # (Qwen3-Embedding-0.6B, 1024 dims). Vectors land in a local SQLite
      # file under ~/.pi/agent/memories/ (mem0 default).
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
        # pi-memory-mem0's embedded vector store needs better-sqlite3, but
        # pi suppresses automatic peer-dep installation for managed npm
        "npm:better-sqlite3@^12.6.2"
      ];
      extensions = [
        # tokenjuice: compacts successful bash output before the model sees
        # it (/tj status|on|off|raw-next). Generated from the pinned npm
        # tarball; same bytes `tokenjuice install pi` would write.
        "${pkgs.callPackage modules.tokenjuice { }}/pi-extension/tokenjuice.js"
        # Local, in-repo extension: end-of-session self-review nudge.
        "${./self-review/index.ts}"
        # Local, in-repo extension: commit-message nudge after completed tasks.
        "${./git-commit-nudge/index.ts}"
        "pi-subagents"
        "rpiv-ask-user-question"
        "rpiv-todo"
        "rpiv-workflow"
        "rpiv-btw"
        "pi-soul"
        "pi-memory-mem0"
        "pi-background-tasks"
      ];
    };
  };

  # Soul for pi-soul
  home.file.".pi/agent/soul.md".source = ./soul.md;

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
        "opnsense" = {
          # PyPI package (not in nixpkgs); `uv tool install opnsense-mcp-server`.
          # Absolute path so this works regardless of the spawning PATH.
          command = "/home/zachary/.local/bin/opnsense-mcp";
          env = {
            # Web GUI + API moved from :8080 (http) to :8443 (https) in Dec
            # 2026; the API rides on the web server. VERIFY_SSL=false covers
            # the self-signed cert.
            OPNSENSE_URL = "https://192.168.5.1:8443/api";
            # Secret file holds `export OPNSENSE_API_KEY=...` + `..._SECRET=...`
            OPNSENSE_API_KEY = "!grep API_KEY /run/agenix/opnsense_api | cut -d= -f2";
            OPNSENSE_API_SECRET = "!grep API_SECRET /run/agenix/opnsense_api | cut -d= -f2";
            OPNSENSE_VERIFY_SSL = "false";
            # Writes enabled: batch-creating the 37 migrated vhosts via the
            # MVC API. Revert to false when the migration is done.
            OPNSENSE_ALLOW_WRITES = "true";
          };
          exposure = "deferred";
          description = "Manage the OPNsense router via REST API: 81 tools across system, firewall, network, DNS, DHCP, VPN, services, diagnostics; read-only by default, reboot/halt/firmware endpoints hard-blocked";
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

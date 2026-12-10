{
  config,
  lib,
  pkgs,
  modules,
  inputs,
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
              input = [
                "text"
                "image"
              ];
              reasoning = true;
              # qwen4 template accepts only xhigh/high/low/off; medium is
              # pi's startup default so it maps to the nearest supported level
              thinkingLevelMap = {
                off = "off";
                minimal = null;
                low = "low";
                medium = "high";
                high = "high";
                xhigh = "xhigh";
                max = null;
              };
              contextWindow = 262144; # radiance max-model-len (2 full sessions in the KV pool)
              # Default 16384 truncated long subagent reviews; the fleet now
              # carries two full sessions, so a large output cap is safe.
              maxTokens = 262144;
            }
          ];
        };
      };
    };

    settings = {
      # Model and Thinking
      defaultProvider = "radiance";
      defaultModel = "qwen";
      modelThinkingLevels = {
        "radiance/qwen" = "high";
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

      # built-in auto-compaction off; pi-smart-compact + /compact remain.
      # workspace/checkpoint policy handles context instead.
      compaction = {
        enabled = false;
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
        "npm:@juicesharp/rpiv-ask-user-question"
        "npm:pi-background-tasks"
        "npm:pi-voluntary-compaction"
        "npm:pi-break"
        "npm:pi-rtk-optimizer"
        "npm:pi-attachments"
      ];
      extensions = [
        # in-repo: soul.md injected verbatim (replaces npm:pi-soul); the whole
        # dir is interpolated so soul.md lands beside index.ts in the store
        "${./soul}/index.ts"
        # in-repo: self-review nudge
        "${./self-review/index.ts}"
        # in-repo: commit nudge
        "${./git-commit-nudge/index.ts}"
        # in-repo: ephemeral scratch janitor (/disk-cleanup)
        "${./disk-cleanup/index.ts}"
        # in-repo: embedding-backed loader for deferred/codemode tools
        "${./semantic-tool-search/index.ts}"
        # in-repo: mem0-style turn preflight (memory + tool recall per message)
        "${./auto-recall/index.ts}"
        # in-repo: closes stale ai-memory pi sessions on new-session start
        "${./ai-memory-reaper/index.ts}"
        # self-maintained nix package (modules/pi-subagents) with the king
        # defer-wake-while-busy delivery fix; replaces the npm:pi-subagents
        # package so the patch survives reinstalls/updates
        "${pkgs.callPackage modules.pi-subagents { }}/lib/node_modules/pi-subagents"
        "rpiv-ask-user-question"
        "pi-background-tasks"
        "pi-voluntary-compaction"
        "pi-break"
        "pi-rtk-optimizer"
        "pi-attachments"
      ];
    };
  };

  # pi-markdown-preview launches a headless Chromium for browser/PDF preview;
  # its probe list has no vivaldi, so point it at the daily browser
  home.sessionVariables.PUPPETEER_EXECUTABLE_PATH = "${pkgs.vivaldi}/bin/vivaldi";

  # ai-memory pi extension: generated at build time by the ai-memory
  # installer (`install-hooks --agent pi --apply`) from the flake input's
  # package, so every ai-memory bump regenerates it — no manual re-vendoring.
  # Pure local generation; the bearer token resolves at runtime from
  # ~/.local/share/ai-memory/auth-token, so no secret enters the store. Pi
  # auto-discovers it in ~/.pi/agent/extensions/, so it is deliberately NOT
  # in the extensions array below.
  home.file.".pi/agent/extensions/ai-memory-pi.ts".source =
    let
      # Only these stay direct (declared every turn); the rest register as
      # deferred and load on demand via tool_search (~20k first-turn tokens
      # saved; upstream ai-memory#2428).
      directTools = [
        "memory_query"
        "memory_read_page"
        "memory_recent"
        "memory_read_session_observations"
        "memory_handoff_begin"
        "memory_handoff_list"
        "memory_handoff_accept"
        "memory_write_page"
      ];
      ext = pkgs.runCommand "ai-memory-pi-extension" {
        nativeBuildInputs = [ pkgs.python3 ];
      } ''
        mkdir -p $TMP/home $TMP/agent
        HOME=$TMP/home PI_CODING_AGENT_DIR=$TMP/agent \
          AI_MEMORY_PI_DIRECT_TOOLS='${builtins.toJSON directTools}' \
          ${lib.getExe inputs.ai-memory.packages.${pkgs.system}.default} \
          install-hooks --agent pi --apply --capture-assistant --server-url http://127.0.0.1:49374
        mkdir -p $out
        cp $TMP/agent/extensions/ai-memory-pi.ts $out/ai-memory-pi.ts
        # swap the pass-through description for reviewed overrides (first-turn
        # token cost); the script's asserts fail the build on upstream drift
        python3 ${./ai-memory-patch-bridge.py} \
          $out/ai-memory-pi.ts ${./ai-memory-descriptions.json}
      '';
    in
    # point at the file inside $out — linking the directory itself leaves a
    # directory at the extensions path, which pi's loader ignores (no memory tools)
    "${ext}/ai-memory-pi.ts";

  # Auth for the generated extension: out-of-store symlink to the user-scoped
  # aim_ key so the secret never enters the store and rotation needs no
  # rebuild.
  home.file.".local/share/ai-memory/auth-token".source =
    config.lib.file.mkOutOfStoreSymlink "/run/agenix/ai_memory_pi_key";

  # hand-maintained pi MCP config; lib.getExe keeps paths fresh
  home.file.".pi/agent/mcp.json".source = pkgs.writeText "pi-mcp.json" (
    builtins.toJSON {
      mcpServers = {
        "mcp-nixos" = {
          command = lib.getExe pkgs.mcp-nixos;
          description = "Query NixOS system configuration, services, and options";
          exposure = "deferred";
        };
        "nix-agent" = {
          # wrapper resolves `sudo` to the setuid /run/wrappers/bin copy (the
          # store sudo is not setuid-capable) — required by the
          # privilegedAutomation rules in hosts/king/ai/nix-agent.nix
          command = pkgs.writeShellScript "nix-agent-mcp" ''
            export PATH=/run/wrappers/bin:$PATH
            exec /run/current-system/sw/bin/nix-agent "$@"
          '';
          description = "Operate on this NixOS/Home Manager config: build, diff, eval_config, locate_option, check, generations";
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
          # self-maintained nix package (not in nixpkgs): modules/opnsense-mcp-server
          # (python-scope callPackage: explicit-arg nixpkgs style)
          command = lib.getExe (pkgs.python3Packages.callPackage modules.opnsense-mcp-server { });
          env = {
            # API rides the web server on :8443; self-signed cert
            OPNSENSE_URL = "https://192.168.5.1:8443/api";
            OPNSENSE_API_KEY = "!grep API_KEY /run/agenix/opnsense_api | cut -d= -f2";
            OPNSENSE_API_SECRET = "!grep API_SECRET /run/agenix/opnsense_api | cut -d= -f2";
            OPNSENSE_VERIFY_SSL = "false";
            # read-only; vhost migration finished 2026-12-07
            OPNSENSE_ALLOW_WRITES = "false";
          };
          exposure = "deferred";
          description = "Manage the OPNsense router via REST API: 81 tools across system, firewall, network, DNS, DHCP, VPN, services, diagnostics; read-only by default, reboot/halt/firmware endpoints hard-blocked";
        };
        "github" = {
          command = lib.getExe pkgs.github-mcp-server;
          args = [ "stdio" ];
          # deferred; the search→read loop pinned direct to skip discovery
          exposure = "deferred";
          toolExposure = {
            search_issues = "direct";
            issue_read = "direct";
            search_pull_requests = "deferred";
            search_repositories = "deferred";
            pull_request_read = "deferred";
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

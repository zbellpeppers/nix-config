# OpenClaw — declarative gateway + web dashboard, managed by nix-openclaw.
#
# Topology (golden path for this desktop box):
#   * Runs as a systemd *user* service (`openclaw-gateway`) via the nix-openclaw
#     Home Manager module — no separate/Determinate Nix install, everything
#     routes through this flake's nixpkgs + home-manager.
#   * No chat channel: just the gateway's built-in web dashboard (Control UI),
#     bound to the LAN and secured with a token.
#   * LLM: local vLLM (OpenAI-compatible) on radiance at 127.0.0.1:8000.
#
# The `programs.openclaw` option set comes from the nix-openclaw Home Manager
# module imported below; this file only fills in values.
{
  inputs,
  lib,
  pkgs,
  ...
}:
{
  imports = [
    inputs.nix-openclaw.homeManagerModules.openclaw
  ];

  programs.openclaw =
    let
      # lossless-claw: pinned npm tarballs + typebox dep + OpenClaw peer link.
      # Built against the same gateway package the module uses.
      losslessClawPlugin = pkgs.callPackage ./plugins/lossless-claw.nix {
        openclawPackage = inputs.nix-openclaw.packages.x86_64-linux.openclaw-gateway;
      };
      # searxng: prebuilt nix-openclaw catalog plugin package.
      searxngPlugin = inputs.nix-openclaw.packages.x86_64-linux.openclaw-runtime-plugin-searxng;

      # tokenjuice: prebuilt nix-openclaw catalog plugin package
      tokenJuicePlugin = inputs.nix-openclaw.packages.x86_64-linux.openclaw-runtime-plugin-tokenjuice;

      # deep-research: hand-packaged ClawHub legacy-zip plugin (see deep-research.nix).
      deepResearchPlugin = pkgs.callPackage ./plugins/deep-research.nix {
        openclawPackage = inputs.nix-openclaw.packages.x86_64-linux.openclaw-gateway;
      };
    in
    {
      enable = true;

      # systemd user service (default on Linux); kept explicit for clarity.
      systemd.enable = true;

      # goplaces is the only bundled plugin that is enabled by default. Its source
      # is a flake (github:openclaw/nix-openclaw-tools?dir=tools/goplaces) that the
      # module resolves with builtins.getFlake, which tries to fetch + lock a flake
      # that isn't an input here and fails the build. We don't use it, so disable it
      # to keep evaluation offline/self-contained.
      bundledPlugins.goplaces.enable = false;

      # Runtime plugins: none through the nix-openclaw catalog path. The module
      # forbids mixing runtimePlugins with raw config.plugins.load.paths, and
      # lossless-claw (see plugins.load.paths below) needs that raw path — so
      # searxng moves there too. Both are Nix-built package paths:
      #   * searxng       — nix-openclaw catalog plugin (SearXNG as the built-in
      #                     web_search provider, same self-hosted instance the
      #                     searxng MCP server uses)
      #   * tokenjuice    — nix-openclaw catalog plugin (compacts noisy tool results)
      #   * lossless-claw — @martian-engineering/lossless-claw (LCM: lossless
      #                     context management / compaction). NOT in the
      #                     nix-openclaw catalog and un-buildable via
      #                     runtimePluginSources (real runtime dep, no shipped
      #                     lockfile), so it is hand-packaged in lossless-claw.nix
      #                     (pinned npm tarballs + OpenClaw peer link).
      #   * deep-research — ClawHub legacy-zip artifact (no npm-pack/lockfile),
      #                     so also hand-packaged in deep-research.nix (pinned zip
      #                     + typebox dep + OpenClaw peer link).

      # Workspace bootstrap files: copied into ~/.openclaw/workspace/ on each
      # activation. Setting these forces agents.defaults.skipBootstrap = true, so
      # OpenClaw no longer seeds its own templates — these are the source of truth
      # (edit them here, not in ~/.openclaw).
      workspace.bootstrapFiles = {
        agents = ./workspace/AGENTS.md;
        soul = ./workspace/SOUL.md;
        identity = ./workspace/IDENTITY.md;
        user = ./workspace/USER.md;
        tools = ./workspace/TOOLS.md;
      };

      # Provider key + gateway token: ragenix secrets decrypt to /run/agenix/<name>,
      # owned by zachary (0400). ragenix is a *system* module, so we reference the
      # literal path (not config.age.*). nix-openclaw reads file-valued env vars at
      # startup, so each becomes the raw secret content in the gateway env.
      environment = {
        RADIANCE_API_KEY = "/run/agenix/radiance_api_key";
        OPENCLAW_GATEWAY_TOKEN = "/run/agenix/openclaw_gateway_token";
        GITHUB_PERSONAL_ACCESS_TOKEN = "/run/agenix/github_access_token";
      };

      config = {
        gateway = {
          mode = "local";
          # Listen on the LAN so the dashboard is reachable from other devices,
          # secured by the token below.
          bind = "lan";
          auth = {
            mode = "token";
            # Token comes from the age secret via the env var above — never plaintext
            # (this repo is public).
            token = {
              source = "env";
              provider = "default";
              id = "OPENCLAW_GATEWAY_TOKEN";
            };
          };
        };

        # Default model for all agents: <provider>/<model> = radiance/radiance.
        agents.defaults.model = "radiance/inkling";

        # Local vLLM (OpenAI-compatible chat completions).
        models.providers = {
          radiance = {
            api = "openai-completions";
            baseUrl = "http://127.0.0.1:8000/v1";
            apiKey = {
              source = "env";
              provider = "default";
              id = "RADIANCE_API_KEY";
            };
            models = [
              {
                id = "inkling";
                name = "Inkling-2-Mini";
                contextWindow = 262144;
              }
              {
                id = "qwen";
                name = "Qwen3.8-27B";
                contextWindow = 196608;
              }
            ];
          };
        };

        # Context-engine + web-search plugins loaded from Nix-built package paths.
        plugins = {
          load.paths = map toString [
            losslessClawPlugin
            searxngPlugin
            tokenJuicePlugin
            deepResearchPlugin
          ];
          # lossless-claw registers the contextEngine; select it explicitly.
          entries.lossless-claw.enabled = true;
          slots.contextEngine = "lossless-claw";

          # searxng runtime plugin: built-in web search against our own instance.
          entries.searxng.config = {
            webSearch = {
              baseUrl = "https://searxng.bpf.onl";
              language = "en";
            };
          };

          # tokenjuice runtime plugin: compacts exec and bash tool results that can be quite noisy in context
          entries.tokenjuice.enabled = true;

          # deep-research: local research state, source capture, synthesis tools.
          entries.deep-research.enabled = true;
        };

        mcp.servers = {
          "mcp-nixos" = {
            command = lib.getExe pkgs.mcp-nixos;
            enabled = true;
          };
          context7 = {
            command = lib.getExe pkgs.context7-mcp;
            enabled = true;
          };
          docker = {
            command = "${pkgs.nodejs}/bin/npx";
            args = [
              "-y"
              "@hypnosis/docker-mcp-server"
            ];
            enabled = true;
          };
          github = {
            command = lib.getExe pkgs.github-mcp-server;
            args = [ "stdio" ];
            enabled = true;
          };
          "fff-mcp" = {
            command = lib.getExe pkgs.fff-mcp;
            args = [ "/home/zachary/nix-config" ];
            enabled = true;
          };
          "mcp-server-git" = {
            command = lib.getExe pkgs.mcp-server-git;
            enabled = true;
          };
        };
      };
    };

  # nix-openclaw writes only the [Unit]/[Service] sections of the gateway unit,
  # so it is installed but NOT enabled (no [Install] section → no
  # default.target.wants symlink → stays "inactive (dead)"). Add the [Install]
  # section so Home Manager enables it at login. This merges recursively with the
  # module's own Unit/Service definition for the same unit.
  systemd.user.services."openclaw-gateway".Install.WantedBy = [ "default.target" ];
}

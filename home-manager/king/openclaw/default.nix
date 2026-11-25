{
  inputs,
  ...
}:

{
  imports = [
    inputs.openclaw.homeManagerModules.openclaw
  ];

  # The generated openclaw-gateway unit carries no Install section by
  # default, which means it never starts by itself. Merge an Install
  # section in so the unit is enabled for the user session.
  systemd.user.services.openclaw-gateway.Install.WantedBy = [
    "default.target"
  ];

  programs.openclaw = {
    enable = true;

    # Disable the one default-enabled bundled plugin. Its sub-flake ships a
    # mutable relative-path lock that hard-errors Nix's lock update; it is
    # also not something we use.
    bundledPlugins = {
      goplaces = {
        enable = false;
      };
    };

    # Runtime plugins Nix packages and loads via plugins.load.paths.
    # OpenClaw runs with OPENCLAW_NIX_MODE=1, so the `openclaw plugins install`
    # CLI is not available.
    runtimePlugins = [
      # SearXNG web search (self-hosted, key-free).
      "searxng"
      # exec-output compaction: keeps large nix-build/switch logs small.
      "tokenjuice"
      # Read-only diff viewer for agents.
      "diffs"
    ];

    # Secrets (file-backed values are read at gateway startup by the wrapper).
    # The gateway auth token MUST come from an age-backed file (never inline in
    # the Nix store); OPENCLAW_GATEWAY_TOKEN wins over any config.gateway.auth.token.
    environment = {
      RADIANCE_API_KEY = "/run/agenix/radiance_api_key";
      OPENCLAW_GATEWAY_TOKEN = "/run/agenix/openclaw-gateway-token";
    };

    workspace = {
      # Nix-managed workspace files — these source files live in the repo and are
      # materialized into ~/.openclaw/workspace at activation (replaced each
      # switch). Edit these in the repo, not in the workspace. TOOLS.md gets a
      # generated Nix tool inventory appended at build time.
      bootstrapFiles = {
        agents = ./workspace/AGENTS.md;
        soul = ./workspace/SOUL.md;
        tools = ./workspace/TOOLS.md;
        identity = ./workspace/IDENTITY.md;
        user = ./workspace/USER.md;
      };
    };
    # agents.defaults.skipBootstrap stays true on purpose: Nix materializes the
    # bootstrap files itself, so upstream must never seed its own.

    config = {
      gateway = {
        mode = "local";
        bind = "lan";
        auth = {
          mode = "token";
        };
        controlUi = {
          enabled = true;
        };
      };

      models = {
        providers = {
          radiance = {
            baseUrl = "http://127.0.0.1:8000/v1";
            apiKey = {
              source = "env";
              provider = "default";
              id = "RADIANCE_API_KEY";
            };
            api = "openai-completions";
            timeoutSeconds = 300;
            models = [
              {
                id = "radiance";
                name = "radiance";
                reasoning = false;
                input = [
                  "text"
                ];
                cost = {
                  input = 0;
                  output = 0;
                  cacheRead = 0;
                  cacheWrite = 0;
                };
                contextWindow = 196608;
              }
            ];
          };
        };
      };

      tools = {
        web.search = {
          maxResults = 10;
          timeoutSeconds = 60;
          provider = "searxng";
        };
      };

      plugins.entries = {
        searxng.config.webSearch = {
          baseUrl = "https://searxng.bpf.onl";
          categories = "general";
          language = "en";
        };
      };

      agents = {
        defaults = {
          model = {
            primary = "radiance/radiance";
          };
          # Files are Nix-managed (see workspace.bootstrapFiles above); upstream
          # must not seed its own.
          skipBootstrap = true;
          models = {
            "radiance/radiance" = {
              alias = "radiance";
            };
          };
        };
      };
    };
  };
}

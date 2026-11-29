{
  inputs,
  config,
  lib,
  pkgs,
  ...
}: {
  services.hermes-agent = {
    enable = true;
    gateway.enable = true;

    # The Nix package defaults to version "0.0.0" (nix/hermes-agent.nix);
    # stamp the release the flake input is pinned to.
    package = inputs.hermes-agent.packages."x86_64-linux".default.override {
      version = "0.23.5";
    };

    environmentFiles = [
      "/run/agenix/radiance_api_env"
    ];

    # Mutable agent workspace — deliberately NOT in this repo. documents/
    # below is the source of truth; activation copies it into the workspace.
    workingDirectory = "${config.home.homeDirectory}/.hermes/workspace";
    documents = {
      "AGENTS.md" = ./docs/AGENTS.md;
    };

    # Non-secret env vars, written to $HERMES_HOME/.env on activation.
    environment = {
      # Self-hosted SearXNG (same instance pi's mcp-searxng uses).
      SEARXNG_URL = "https://searxng.bpf.onl";
    };

    settings = {
      display = {
        skin = "dark-kanagawa";
      };
      # Enable Hermes webapp
      webapp = {
        enabled = true;
        host = "127.0.0.1";
        port = 9120;
      };

      memory = {
        enabled = true;
        user_profile_enabled = true;
      };

      # Local vLLM fleet (ai/radiance): OpenAI-compatible endpoint.
      providers.radiance = {
        base_url = "http://127.0.0.1:8000/v1";
        # Name of the env var holding the key; must match the variable in the
        # radiance_api_env secret (merged into $HERMES_HOME/.env by the module).
        key_env = "RADIANCE_API_KEY";
      };
      model = {
        provider = "radiance";
        default = "inkling";
      };

      # Web search via SearXNG (search-only backend; web_extract falls back
      # to the keyless free-tier ring unless an extract provider key is added).
      web.search_backend = "searxng";

      # Disable metrics
      telemetry = {
        shared_metrics = {
          enabled = false;
          send = false;
          };
        };
    };

    # MCP servers (rendered to config.yaml mcp_servers). Tool schemas
    # auto-defer behind tool_search, so each server costs one catalog
    # line, not its full schemas.
    mcpServers = {
      # Query NixOS system configuration, services, and options.
      "mcp-nixos" = {
        command = lib.getExe pkgs.mcp-nixos;
      };
      # Fetch up-to-date documentation for libraries and frameworks.
      "context7" = {
        command = lib.getExe pkgs.context7-mcp;
      };
      # Free local URL fetcher (HTML → markdown, no API keys). Complements
      # web_extract's keyless ring: deterministic for static pages, no
      # vendor roulette.
      "mcp-server-fetch" = {
        command = lib.getExe pkgs.mcp-server-fetch;
      };
    };
  };

  # Hermes CLI on the user PATH + HERMES_HOME for shells, sharing state with
  # the gateway user service (~/.hermes).
  programs.hermes-agent.enable = true;

  # Custom skills and skins. Every directory in ./skills/ and every .yaml in
  # ./skins/ is placed into ~/.hermes/skills/<name>/ and ~/.hermes/skins/<name>
  # respectively (hermes reads both at startup). Skill directories are
  # symlinked into the store — they are read-only, so don't let the agent edit
  # them in place; edit the repo copy instead.
  home.file =
    (lib.mapAttrs'
      (name: _: lib.nameValuePair ".hermes/skills/${name}"
        { source = ./skills + "/${name}"; })
      (lib.filterAttrs
        (name: type: type == "directory")
        (builtins.readDir ./skills)))
    // (lib.mapAttrs'
      (name: _: lib.nameValuePair ".hermes/skins/${name}"
        { source = ./skins + "/${name}"; })
      (lib.filterAttrs
        (name: type: type == "regular" && lib.hasSuffix ".yaml" name)
        (builtins.readDir ./skins)));
}

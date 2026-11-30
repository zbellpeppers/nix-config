{
  inputs,
  config,
  lib,
  pkgs,
  ...
}:
let
  # LCM-X — lossless context management (SQLite-backed DAG context engine,
  # hermes-lcm-x plugin / lcm-x engine). Whole source tree: plugin.yaml and
  # __init__.py live at the repo root. Pinned to the marketplace-pinned commit.
  lcmXPlugin = pkgs.fetchFromGitHub {
    owner = "electricsheephq";
    repo = "lcm-x";
    rev = "f77d6ed98c8f2e896851b31720876e4c9d10f7b4";
    hash = "sha256-Zm2wsVk1bGMe6Eij14i2dAwn5RtYg7P4wu4YKwiwK54=";
  };

  # OpenViking — long-term memory provider (volcengine/OpenViking). The
  # hermes plugin source is a subdir of the monorepo, pinned to the same sha
  # the upstream plugin-catalog (openviking.yaml) pins.
  #
  # Deliberately NOT in extraPlugins: the module force-symlinks those as
  # nix-managed-<name>, and Hermes' memory-provider lookup
  # (plugins/memory find_provider_dir) resolves memory.provider by directory
  # name under $HERMES_HOME/plugins — the prefix makes it "not installed".
  # Placed as a plain-named symlink below instead; the module's activation
  # only deletes nix-managed-* links, so it survives.
  openvikingPlugin = pkgs.runCommand "openviking" { } ''
    mkdir -p $out
    cp -r ${
      pkgs.fetchFromGitHub {
        owner = "volcengine";
        repo = "OpenViking";
        rev = "e855796c83f9eb575d9b0f3082926660730f6a63";
        hash = "sha256-TKIS84rNC4ULnxeFwMN5Q5Sb3gWPBSKVbEbFbiAe2i0=";
      }
    }/examples/hermes-plugin/. $out/
  '';
in
{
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
      # LCM_EMBEDDING_API_KEY for lcm-x semantic embeddings (env format).
      "/run/agenix/lcm_api_env"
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
      # OpenViking memory provider. The plugin's availability gate requires
      # an explicit endpoint (the documented default is not enough); dev-auth
      # server, so no API key.
      OPENVIKING_ENDPOINT = "http://127.0.0.1:1933";
      # LCM-X: durable redaction of the default sensitive-pattern catalog
      # (api keys, bearer tokens, password assignments, private keys) before
      # storage, FTS indexing, summarization, replay and externalized payloads.
      # Opt-in; the default sends everything to the store in plaintext.
      LCM_SENSITIVE_PATTERNS_ENABLED = "true";
      # LCM-X semantic embeddings: reuse the same radiance vLLM endpoint
      # OpenViking uses (gemma2, 768-dim) instead of a second embedding
      # stack. Key arrives via /run/agenix/lcm_api_env above. HTTP
      # providers count as "non-local" to lcm-x, so the explicit enable is
      # the required consent — the endpoint is loopback-only, so nothing
      # leaves the machine.
      LCM_EMBEDDINGS_ENABLED = "true";
      LCM_EMBEDDING_PROVIDER = "openai-compatible";
      LCM_EMBEDDING_MODEL = "gemma2";
      LCM_EMBEDDING_BASE_URL = "http://127.0.0.1:8000/v1";
      # Registers the /lcm slash commands. Required for the one-time
      # non-local-provider setup (`/lcm embed warmup`, `/lcm embed
      # backfill --apply`), which no config key can replace; also keeps
      # /lcm status and /lcm doctor available afterwards.
      LCM_ENABLE_SLASH_COMMAND = "1";
    };

    settings = {
      display = {
        skin = "dark-kanagawa";
      };

      sessions = {
        auto_prune = true;
        retention_days = 90;   # only ENDED sessions; open/pinned are never touched
      };

      # Enable Hermes webapp
      webapp = {
        enabled = true;
        host = "127.0.0.1";
        port = 9120;
      };

      updates.check = false;

      memory = {
        # OpenViking (self-hosted OCI container, hosts/king/ai/openviking) is
        # the memory provider; built-in flat-file stores off so the model
        # doesn't split between them (flip back to true to restore).
        # NOTE: the key is `memory_enabled`, not `enabled` — tools/memory_tool.py
        # reads memory.memory_enabled and a missing key defaults to true.
        memory_enabled = false;
        user_profile_enabled = false;
        provider = "openviking";
      };

      # Local vLLM fleet (ai/radiance): OpenAI-compatible endpoint.
      providers.radiance = {
        base_url = "http://127.0.0.1:8000/v1";
        # Name of the env var holding the key; must match the variable in the
        # radiance_api_env secret (merged into $HERMES_HOME/.env by the module).
        key_env = "RADIANCE_API_KEY";
      };

      ageant.reasoning_effort = "xhigh";

      model = {
        provider = "radiance";
        default = "qwen";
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

      # Plugins (opt-in). The bundled names use Hermes's plugin name; the
      # external plugins come from extraPlugins below.
      plugins = {
        enabled = [
          "disk-cleanup"
          "security-guidance"
          "advanced-delegation"
          "tokenjuice"
          "openviking"
          "hermes-lcm-x"
        ];
      };

      # Lossless context management: replaces the built-in compressor with the
      # lcm-x context engine (plugin manifest name is hermes-lcm-x).
      context = {
        engine = "lcm-x";
      };
    };

    # External plugins via the module's declarative path — each is a source
    # tree (plugin.yaml + __init__.py at its root) that activation symlinks
    # into $HERMES_HOME/plugins (nix-managed-*).
    extraPlugins = [
      # Advanced Delegation — extra delegate_task modes (model routes /
      # profile routes). Official, NousResearch/hermes-official-plugins.
      (pkgs.runCommand "advanced-delegation" { } ''
        mkdir -p $out
        cp -r ${
          pkgs.fetchFromGitHub {
            owner = "NousResearch";
            repo = "hermes-official-plugins";
            rev = "610da681bc9d1ce86b7ce600ace33d3e614d09c9";
            hash = "sha256-Jdq7RHXyyBrXOdItVBLtXYbY/okv5hKpddZA2h1Yf8k=";
          }
        }/advanced-delegation/. $out/
      '')
      # Tokenjuice — compacts successful terminal output before the model sees
      # it. Requires the separate `tokenjuice` CLI (see README: npm install -g
      # tokenjuice); not in nixpkgs. The plugin shells out to it via PATH or
      # TOKENJUICE_BIN.
      (pkgs.runCommand "tokenjuice" { } ''
        mkdir -p $out
        cp -r ${
          pkgs.fetchFromGitHub {
            owner = "vincentkoc";
            repo = "tokenjuice";
            rev = "825eaa98214c73174156eea582042e1f8b6fdc9a";
            hash = "sha256-bgSHBxqGCapKdEq3rJ7fMaSJ0e6Uj1QpLQg70FPZGwo=";
          }
        }/src/python/tokenjuice_integrations/. $out/
      '')
      # LCM-X — lossless context management. Whole source tree lives at the
      # plugin root (plugin.yaml + __init__.py), so the fetch is used as-is.
      lcmXPlugin
    ];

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
  programs.hermes-agent = {
    enable = true;
    desktop.enable = true;
  };

  # Custom skills and skins. Every directory in ./skills/ and every .yaml in
  # ./skins/ is placed into ~/.hermes/skills/<name>/ and ~/.hermes/skins/<name>
  # respectively (hermes reads both at startup). Skill directories are
  # symlinked into the store — they are read-only, so don't let the agent edit
  # them in place; edit the repo copy instead.
  home.file =
    (lib.mapAttrs' (
      name: _: lib.nameValuePair ".hermes/skills/${name}" { source = ./skills + "/${name}"; }
    ) (lib.filterAttrs (name: type: type == "directory") (builtins.readDir ./skills)))
    // (lib.mapAttrs'
      (name: _: lib.nameValuePair ".hermes/skins/${name}" { source = ./skins + "/${name}"; })
      (
        lib.filterAttrs (name: type: type == "regular" && lib.hasSuffix ".yaml" name) (
          builtins.readDir ./skins
        )
      )
    )
    // {
      # The bundled hermes-lcm skill that ships with the LCM-X plugin.
      ".hermes/skills/hermes-lcm" = { source = "${lcmXPlugin}/skills/hermes-lcm"; };
    };

  # OpenViking as a plain-named plugin symlink (see openvikingPlugin above):
  # memory.provider is resolved by directory name, and the module's
  # activation only prunes nix-managed-* links, so this survives.
  # (home.symlink does not exist in this home-manager, hence the activation
  # hook, which in this HM is a plain string per entry. The `zz` prefix
  # makes it sort after the writeBoundary block, where side-effecting
  # scripts belong; `run` respects DRY_RUN; ln -sfn is idempotent.)
  home.activation.zzLinkOpenvikingPlugin = ''
    run mkdir -p ${config.home.homeDirectory}/.hermes/plugins
    run ln -sfn ${openvikingPlugin} ${config.home.homeDirectory}/.hermes/plugins/openviking
  '';
}

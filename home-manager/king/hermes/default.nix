{
  inputs,
  config,
  lib,
  pkgs,
  ...
}:
let
  # Hindsight — long-term memory provider (Vectorize). Pinned to the commit in
  # NousResearch/hermes-agent plugin-catalog/hindsight.yaml (v2.0.0), same
  # source `hermes plugins install hindsight` would fetch.
  #
  # Deliberately NOT in extraPlugins: the module force-symlinks those as
  # nix-managed-<name>, and Hermes' memory-provider lookup
  # (plugins/memory find_provider_dir) resolves memory.provider by directory
  # name under $HERMES_HOME/plugins — the prefix makes it "not installed" and
  # external memory comes up off. Placed as a plain-named symlink below
  # instead; the module's activation only deletes nix-managed-* links, so it
  # survives.
  hindsightPlugin = pkgs.runCommand "hindsight" { } ''
    mkdir -p $out
    cp -r ${
      pkgs.fetchFromGitHub {
        owner = "vectorize-io";
        repo = "hindsight";
        rev = "0aca9f80ec87237756c445ac27bf9e5affdc67fe";
        hash = "sha256-7eG12P7synJxuxZ4Dg/resCmoM+mLFcGiKjnOwOuCYQ=";
      }
    }/hindsight-integrations/hermes/. $out/
  '';
  # The Nix package defaults to version "0.0.0" (nix/hermes-agent.nix);
  # stamp the release the flake input is pinned to.
  #
  # extraPythonPackages: the hindsight plugin's Python runtime deps. nixpkgs
  # does not ship hindsight-client / hindsight-embed, so build them from the
  # same pinned source as the plugin (below). Both are built WITHOUT
  # propagated dependencies on purpose: hermes-agent's build fails when any
  # package in an extra's transitive closure shares a name with the sealed
  # venv (checkPackageCollisions), and everything they import (aiohttp,
  # aiohttp-retry, pydantic, yarl, urllib3, typing-extensions,
  # python-dateutil, rich) is already in the venv.
  hermesAgentPackage = let
    hermesBase = inputs.hermes-agent.packages."x86_64-linux".default;
    # Interpreter the sealed venv is built against (pm/lock.json pin);
    # exposed as a passthru by nix/hermes-agent.nix.
    python = hermesBase.python;
    pythonPkgs = python.pkgs;
    # Same source pin as hindsightPlugin.
    hindsightSrc = pkgs.fetchFromGitHub {
      owner = "vectorize-io";
      repo = "hindsight";
      rev = "0aca9f80ec87237756c445ac27bf9e5affdc67fe";
      hash = "sha256-7eG12P7synJxuxZ4Dg/resCmoM+mLFcGiKjnOwOuCYQ=";
    };
    mkPyPackage =
      { name, sub }:
      pythonPkgs.buildPythonPackage {
        inherit name;
        version = "1.3.0";
        src = "${hindsightSrc}/${sub}";
        pyproject = true;
        nativeBuildInputs = [ pythonPkgs.hatchling ];
        # No propagated deps — see the collision-check comment above.
        dependencies = [ ];
        # The wheel's METADATA still lists the real deps; skip the check
        # that would demand them in the build env (they come from the
        # hermes venv at runtime).
        dontCheckRuntimeDeps = 1;
        # Tests need live network (inference endpoint); skip.
        doCheck = false;
      };
  in
    hermesBase.override {
      version = "0.23.5";
      extraPythonPackages = [
        (mkPyPackage { name = "hindsight-client"; sub = "hindsight-clients/python"; })
        (mkPyPackage { name = "hindsight-embed"; sub = "hindsight-embed"; })
      ];
    };
in
{
  services.hermes-agent = {
    enable = true;
    gateway.enable = true;

    package = hermesAgentPackage;

    environmentFiles = [
      "/run/agenix/radiance_api_env"
      # Hindsight local_embedded LLM key (same radiance key, renamed for the
      # plugin: HINDSIGHT_LLM_API_KEY).
      "/run/agenix/hindsight_api_env"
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
      # Hindsight local_embedded: run the daemon against the radiance vLLM
      # fleet. HINDSIGHT_MODE only applies until `hermes memory setup`
      # writes config.json (the wizard sets mode/llm_provider/llm_model).
      HINDSIGHT_MODE = "local_embedded";
      HINDSIGHT_API_LLM_BASE_URL = "http://127.0.0.1:8000/v1";
      HINDSIGHT_API_RERANKER_PROVIDER = "rrf";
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
        # Hindsight is the memory provider; built-in flat-file stores off so
        # the model doesn't split between them (flip back to true to restore).
        enabled = false;
        user_profile_enabled = false;
        provider = "hindsight";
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

      # Plugins (opt-in). The bundled names use Hermes's plugin name; the
      # external plugins come from extraPlugins below.
      plugins = {
        enabled = [
          "disk-cleanup"
          "security-guidance"
          "advanced-delegation"
          "tokenjuice"
          "hindsight"
        ];
      };
    };

    # Binaries the hindsight plugin needs on the gateway's PATH: the
    # hindsight CLI, and hindsight-api-slim (mainProgram `hindsight-api`) so
    # local_embedded uses the store daemon instead of a uvx runtime fetch.
    extraPackages = [
      pkgs.hindsight-cli
      pkgs.hindsight-api-slim
    ];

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

  # Hindsight env for the gateway unit. The gateway is a systemd --user
  # service: it never sources ~/.hermes/.env (and home.sessionVariables
  # would not help either — those only apply to login shells). The unit
  # gets the non-secret values inline and the secret file via
  # EnvironmentFile=. HINDSIGHT_API_KEY stays unset: local_embedded mode
  # never uses the cloud key.
  systemd.user.services.hermes-agent = {
    Service = {
      Environment = [
        "HINDSIGHT_MODE=local_embedded"
        "HINDSIGHT_API_LLM_BASE_URL=http://127.0.0.1:8000/v1"
        "HINDSIGHT_API_RERANKER_PROVIDER=rrf"
      ];
      EnvironmentFile = "/run/agenix/hindsight_api_env";
    };
  };

  # Hindsight as a plain-named plugin symlink (see hindsightPlugin above):
  # memory.provider is resolved by directory name, and the module's
  # activation only prunes nix-managed-* links, so this survives.
  # (home.symlink does not exist in this home-manager, hence the activation
  # hook, which in this HM is a plain string per entry. The `zz` prefix
  # makes it sort after the writeBoundary block, where side-effecting
  # scripts belong; `run` respects DRY_RUN; ln -sfn is idempotent.)
  home.activation.zzLinkHindsightPlugin = ''
    run mkdir -p ${config.home.homeDirectory}/.hermes/plugins
    run ln -sfn ${hindsightPlugin} ${config.home.homeDirectory}/.hermes/plugins/hindsight
  '';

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
    );
}

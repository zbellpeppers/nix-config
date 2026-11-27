{
  inputs,
  config,
  lib,
  pkgs,
  ...
}:
let
  # Pinned to the commit the Nous catalog reviewed
  # (plugin-catalog/hindsight.yaml).
  hindsightSrc = pkgs.fetchFromGitHub {
    owner = "vectorize-io";
    repo = "hindsight";
    rev = "0aca9f80ec87237756c445ac27bf9e5affdc67fe";
    hash = "sha256-7eG12P7synJxuxZ4Dg/resCmoM+mLFcGiKjnOwOuCYQ=";
  };
  # The plugin directory as shipped. Placed via home.files (below), not
  # extraPlugins: memory-provider discovery matches the child directory
  # NAME against the configured provider ("hindsight"), and extraPlugins
  # symlinks as plugins/nix-managed-<name>, which never matches.
  hindsightPlugin = pkgs.runCommand "hindsight" {
    src = hindsightSrc;
  } ''
    cp -r ${hindsightSrc}/hindsight-integrations/hermes $out
    # cp preserves the store source's 0555 dir mode, which makes $out
    # unwritable for sed -i's temp file on non-sandboxed builds.
    chmod -R u+rwX $out
    # 0.23.4's pm: any declared [project] dependencies (or [dependency-groups])
    # make the plugin a venv-sync member -> pm.sync_venv -> the uv.lock a Nix
    # build does not ship. The deps arrive via extraPythonPackages (PYTHONPATH),
    # so declare none: the setup wizard skips the sync, runtime imports are
    # unaffected.
    sed -i '/^dependencies = \[$/,/^\]/c\dependencies = []' $out/pyproject.toml
    sed -i '/^\[dependency-groups\]/,/^$/d' $out/pyproject.toml
  '';
in
{
  imports = [ inputs.hermes-agent.homeManagerModules.default ];

  # Provider must land at ~/.hermes/plugins/hindsight (exact name).
  home.file.hindsight = {
    source = hindsightPlugin;
    target = ".hermes/plugins/hindsight";
  };

  # Provider config (what `hermes memory setup` would write). Without it the
  # plugin defaults to cloud mode and reports unavailable. local_embedded
  # runs the hindsight-api daemon in-process against radiance (local vLLM).
  # The LLM key stays out of this file: HINDSIGHT_LLM_API_KEY comes from the
  # hindsight_api_env secret (environmentFiles below).
  home.file."hindsight-config" = {
    source = pkgs.writeText "hindsight-config.json" ''
      {
        "mode": "local_embedded",
        "llm_provider": "openai_compatible",
        "llm_base_url": "http://127.0.0.1:8000/v1",
        "llm_model": "qwen",
        "bank_id": "hermes"
      }
    '';
    target = ".hermes/hindsight/config.json";
  };

  services.hermes-agent = {
    enable = true;
    gateway.enable = true;

    # The Nix package defaults to version "0.0.0" (nix/hermes-agent.nix),
    # which trips the plugin catalog's requires_hermes gate (hindsight
    # wants >=0.21.4). The flake input is pinned to the v0.23.4 tag, so
    # stamp the exact release.
    package = inputs.hermes-agent.packages."x86_64-linux".default.override {
      version = "0.23.4";
    };

    environmentFiles = [
      "/run/agenix/radiance_api_env"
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
      # The embedded hindsight daemon starts via `uvx hindsight-api`, and
      # uv defaults to the newest CPython it can find (3.15), for which
      # onnxruntime ships no wheel yet — dependency resolution dies. Pin
      # it to the nixpkgs interpreter (3.14) the hermes venv is built on.
      UV_PYTHON = "${pkgs.python3}/bin/python3";
    };

    settings = {
      # Enable Hermes webapp
      webapp = {
        enabled = true;
        host = "127.0.0.1";
        port = 9120;
      };
      # Local vLLM fleet (ai/radiance): OpenAI-compatible endpoint.
      providers.custom = {
        base_url = "http://127.0.0.1:8000/v1";
        # Name of the env var holding the key; must match the variable in the
        # radiance_api_env secret (merged into $HERMES_HOME/.env by the module).
        key_env = "RADIANCE_API_KEY";
      };
      model = {
        provider = "custom";
        default = "qwen";
      };
      # Web search via SearXNG (search-only backend; web_extract falls back
      # to the keyless free-tier ring unless an extract provider key is added).
      web.search_backend = "searxng";
      # Memory: Hindsight provider. Mode/bank config lives in
      # ~/.hermes/hindsight/ + ~/.hindsight/ (written by `hermes memory
      # setup`); only the provider selection belongs in config.yaml.
      memory.provider = "hindsight";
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

    # uv: the local_embedded daemon falls back to `uvx hindsight-api` when
    # no hindsight-api binary is on the agent's PATH.
    extraPackages = [ pkgs.uv ];
  };

  # Hindsight plugin's Python deps, built with Hermes' own venv Python
  # (the documented pattern) from the same pinned source. The runtime's
  # `pm.sync_venv` is unusable on a Nix-managed install (it expects a
  # uv.lock next to the package), so these land on PYTHONPATH instead of
  # a venv.
  #
  # `dependencies` must stay EMPTY: the package builder
  # (nix/hermes-agent.nix) flattens each extra package's dependencies
  # into PYTHONPATH (requiredPythonModules) and hard-fails the build if
  # any of them collides with a dist already in the sealed venv. Every
  # runtime import the plugin needs (aiohttp, aiohttp-retry, pydantic,
  # urllib3, dateutil, typing_extensions, yarl, rich) is already in the
  # venv, so nothing needs declaring.
  services.hermes-agent.extraPythonPackages = [
    (config.services.hermes-agent.package.python.pkgs.buildPythonPackage {
      pname = "hindsight-client";
      version = "1.3.0";
      src = hindsightSrc + "/hindsight-clients/python";
      pyproject = true;
      # doCheck off: the import check runs in a build sandbox that lacks
      # the sealed venv's packages.
      doCheck = false;
      # Skip the strict runtime-deps check: the declared deps are
      # deliberately absent from the build env (the sealed venv has them).
      dontCheckRuntimeDeps = 1;
      nativeBuildInputs = [ config.services.hermes-agent.package.python.pkgs.hatchling ];
      dependencies = [ ];
    })
    (config.services.hermes-agent.package.python.pkgs.buildPythonPackage {
      pname = "hindsight-embed";
      version = "1.3.0";
      src = hindsightSrc + "/hindsight-embed";
      pyproject = true;
      doCheck = false;
      dontCheckRuntimeDeps = 1;
      nativeBuildInputs = [ config.services.hermes-agent.package.python.pkgs.hatchling ];
      dependencies = [ ];
    })
  ];

  # hermes CLI on the user PATH + HERMES_HOME for shells, sharing state with
  # the gateway user service (~/.hermes).
  programs.hermes-agent.enable = true;
}

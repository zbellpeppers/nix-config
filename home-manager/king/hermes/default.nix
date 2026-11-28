{
  inputs,
  config,
  lib,
  pkgs,
  ...
}: let
  # Hindsight plugin source: the catalog pin (v2.0.0) is a commit in the
  # hindsight repo; the integration lives in a subdirectory, carved out
  # below for extraPlugins (which wants plugin.yaml at the package root).
  hindsightSrc = pkgs.fetchFromGitHub {
    owner = "vectorize-io";
    repo = "hindsight";
    rev = "0aca9f80ec87237756c445ac27bf9e5affdc67fe";
    hash = "sha256-7eG12P7synJxuxZ4Dg/resCmoM+mLFcGiKjnOwOuCYQ=";
  };
  # The interpreter the hermes venv was built with — extraPythonPackages
  # must come from this set so versions always match.
  hermesPyPkgs = config.services.hermes-agent.package.python.pkgs;
  # hindsight-api must source an age secret before exec'ing, and systemd's
  # ExecStart does not run a shell — hence the wrapper script.
  hindsightApiStart = pkgs.writeShellScript "hindsight-api-start" ''
    # Re-export the radiance key under Hindsight's variable names.
    . /run/agenix/radiance_api_env
    export HINDSIGHT_API_LLM_API_KEY="$RADIANCE_API_KEY"
    export HINDSIGHT_API_EMBEDDINGS_OPENAI_API_KEY="$RADIANCE_API_KEY"
    exec ${pkgs.hindsight-api-slim}/bin/hindsight-api "$@"
  '';
in {
  services.hermes-agent = {
    enable = true;
    gateway.enable = true;

    # The Nix package defaults to version "0.0.0" (nix/hermes-agent.nix),
    # which trips the plugin catalog's requires_hermes gate. The flake input
    # is pinned to the v0.23.4 tag, so stamp the exact release.
    package = inputs.hermes-agent.packages."x86_64-linux".default.override {
      version = "0.23.5";
    };

    environmentFiles = [
      "/run/agenix/radiance_api_env"
      # HINDSIGHT_API_KEY for the hindsight plugin. Also carries
      # HINDSIGHT_API_DATABASE_URL, which the plugin ignores in
      # local_external mode (harmless; same user owns both).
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
      # Hindsight plugin → local hindsight-api service (see ./hindsight.nix).
      # With no $HERMES_HOME/hindsight/config.json, the plugin reads these.
      HINDSIGHT_MODE = "local_external";
      HINDSIGHT_API_URL = "http://127.0.0.1:8888";
      HINDSIGHT_BANK_ID = "hermes";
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
        default = "inkling";
      };
      # Web search via SearXNG (search-only backend; web_extract falls back
      # to the keyless free-tier ring unless an extract provider key is added).
      web.search_backend = "searxng";
      # Hindsight as the memory provider. memory_enabled / user_profile_enabled
      # gate Hermes' built-in flat-file stores (MEMORY.md / USER.md), per the
      # plugin README's "Disabling Hermes' built-in memory" section: both
      # false removes the built-in memory tool entirely, leaving hindsight as
      # the only memory system.
      memory = {
        provider = "hindsight";
        memory_enabled = false;
        user_profile_enabled = false;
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

    # The plugin imports hindsight_client at runtime. Built against the
    # venv's own interpreter set (see the module's extraPythonPackages
    # docs). All of hindsight-client's runtime deps (aiohttp-retry, aiohttp,
    # pydantic, python-dateutil, typing-extensions, urllib3, yarl) are already
    # in hermes' sealed venv, hence no declared dependencies — declaring any
    # would add them to PYTHONPATH and trip the plugin/core collision check.
    # hindsight-embed is not needed in local_external mode.
    extraPythonPackages = [
      (hermesPyPkgs.buildPythonPackage {
        pname = "hindsight-client";
        version = "1.2.1";
        pyproject = true;
        build-system = [ hermesPyPkgs.hatchling ];
        # fetchPypi can't express the uploaded filename (hindsight_client-…
        # has an underscore), so fetch the sdist directly.
        src = pkgs.fetchurl {
          url = "https://files.pythonhosted.org/packages/source/h/hindsight-client/hindsight_client-1.2.1.tar.gz";
          hash = "sha256-JRxUX6KJCZfbTlxEfC2XHfQzOnOhzmBWCuXqvH/iMQY=";
        };
        # The wheel metadata declares the upstream deps, but none are in this
        # derivation — they live in hermes' sealed venv, resolved at runtime.
        # Declared deps would collide; a bare wheel here is the intended shape.
        dontCheckRuntimeDeps = true;
      })
    ];

  };

  # Hindsight memory plugin, placed at $HERMES_HOME/plugins/hindsight.
  # Deliberately NOT extraPlugins: that symlinks as
  # plugins/nix-managed-<name>, and the memory-provider resolver matches
  # the child directory NAME against the configured provider
  # ("hindsight") — a nix-managed-* name never resolves, so the gateway
  # retries a failing catalog install on every turn.
  home.file."hindsight" = {
    source = pkgs.runCommand "hermes-plugin-hindsight" { } ''
      cp -r ${hindsightSrc}/hindsight-integrations/hermes/. $out/
      # cp preserves the source tree's read-only perms (dirs 555), so the
      # rm below would fail with Permission denied without u+w.
      chmod -R u+w $out
      rm -rf $out/tests $out/docs $out/uv.lock
    '';
    target = ".hermes/plugins/hindsight";
  };

  # Hindsight memory API as a USER service — same session lifetime as the
  # hermes-agent gateway it serves (both are user units). Runs as zachary,
  # so it can read both age secrets (owned by zachary, 0400) directly.
  # PostgreSQL and the hindsight-pg-password oneshot are system units
  # (./hindsight.nix) that come up at boot, before any user session, so no
  # cross-boundary ordering is needed here.
  systemd.user.services.hindsight-api = {
    Install.WantedBy = [ "default.target" ];
    Service = {
      ExecStart = "${hindsightApiStart} --host 127.0.0.1 --port 8888";
      # HINDSIGHT_API_DATABASE_URL + HINDSIGHT_API_KEY
      EnvironmentFile = [ "/run/agenix/hindsight_api_env" ];
      # Reranker: rrf = passthrough, no model/dependencies. The nixpkgs
      # hindsight-api-slim package lacks the optional local-ml extras
      # (sentence-transformers), so the default 'local' reranker fails at
      # startup. Swap to 'onnx'/'flashrank' later if real reranking is
      # worth the extra packages and a model download.
      Environment = [
        "HINDSIGHT_API_RERANKER_PROVIDER=rrf"
        "HINDSIGHT_API_LLM_PROVIDER=openai"
        "HINDSIGHT_API_LLM_MODEL=inkling"
        "HINDSIGHT_API_LLM_BASE_URL=http://127.0.0.1:8000/v1"
        "HINDSIGHT_API_EMBEDDINGS_PROVIDER=openai"
        "HINDSIGHT_API_EMBEDDINGS_OPENAI_MODEL=gemma2"
        "HINDSIGHT_API_EMBEDDINGS_OPENAI_BASE_URL=http://127.0.0.1:8000/v1"
      ];
    };
  };

  # hermes CLI on the user PATH + HERMES_HOME for shells, sharing state with
  # the gateway user service (~/.hermes).
  programs.hermes-agent.enable = true;

  # Hindsight vector DB + API (PostgreSQL + pgvector + hindsight-api) live
  # in ./hindsight.nix — a system fragment imported from
  # hosts/king/services, because system services can't be declared from a
  # home-manager module.
}

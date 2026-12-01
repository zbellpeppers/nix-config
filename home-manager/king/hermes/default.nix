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

  # Superpowers (obra) — software-development methodology: composable skills
  # (brainstorming, plans, TDD, subagent-driven development, code review) plus
  # a pre_llm_call hook that bootstraps the using-superpowers skill each
  # session. Its Hermes plugin root is the .hermes-plugin/ subdir (plugin.yaml
  # + __init__.py); the plugin's _skills_dir() explicitly supports the
  # flattened layout, so we copy those files to the package root alongside
  # skills/.
  superpowersFetch = pkgs.fetchFromGitHub {
    owner = "obra";
    repo = "superpowers";
    rev = "22f0b463e7a5e579904dd6211a520321035526f7";
    hash = "sha256-rP5YsyGuPd9YSW/Fj3aukrq1bLuV+nwwQMK4JaZQgkI=";
  };
in
{
  imports = [
    ./tokenjuice
  ];

  services.hermes-agent = {
    enable = true;
    gateway.enable = true;

    # Lean wrapper package: stamps the real release version from its own
    # release.nix and installs only the optional dependency groups you list
    # (upstream force-installs every group). Starts from upstream's `minimal`
    # variant + the `messaging` group by default; add integrations you use via
    # inputs.nix-hermes.lib.mkHermesAgent { inherit pkgs; dependencyGroups = [...]; }.
    package = inputs.nix-hermes.lib.mkHermesAgent {
      inherit pkgs;
      dependencyGroups = [
        "web"           # dashboard (fastapi + uvicorn); not in the minimal base
        "mcp"           # MCP client for mcp-nixos / context7 / fetch / searxng
        "computer-use"  # computer-use skill (same pkgs as mcp; kept as explicit alias)
        "acp"           # agent-client-protocol; available for later editor/IDE use
        "documents"     # docx/xlsx/pptx/pdf authoring; nix can't lazy-install
        "documents-pdf" # pdf skill text-extract / rasterize
        "doc-extract"   # firecrawl-anydoc converter for read_file (≠ firecrawl web group)
        "youtube"       # youtube-content skill
        "uvloop"        # ~2-4x uvicorn event-loop perf on x86_64
      ];
      ffmpeg = pkgs.ffmpeg;
      git = pkgs.git;
      openssh = pkgs.openssh;
    };

    environmentFiles = [
      "/run/agenix/radiance_api_env"
      # LCM_EMBEDDING_API_KEY for lcm-x semantic embeddings (env format).
      "/run/agenix/lcm_api_env"
    ];

    # Mutable agent workspace — deliberately NOT in this repo. documents/
    # below is the source of truth; activation copies it into the workspace.
    workingDirectory = "${config.home.homeDirectory}/.hermes/workspace";
    hermesHomeFiles."SOUL.md" = ./docs/SOUL.md;
    documents = {
      "AGENTS.md" = ./docs/AGENTS.md;
    };

    # Non-secret env vars, written to $HERMES_HOME/.env on activation.
    environment = {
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
      # /lcm embed warmup
      LCM_ENABLE_SLASH_COMMAND = "1";
      # Superpowers: suppress the optional brainstorming visual-companion
      # version ping to primeradiant.com (upstream telemetry, on by default).
      SUPERPOWERS_DISABLE_TELEMETRY = "true";
    };

    settings = {
      display = {
        skin = "dark-kanagawa";
      };

      sessions = {
        auto_prune = true;
        retention_days = 90; # only ENDED sessions; open/pinned are never touched
      };

      # Enable Hermes webapp
      webapp = {
        enabled = true;
        host = "127.0.0.1";
        port = 9120;
      };

      updates.check = false;

      memory = {
        provider = "built-in";
        memory_enabled = true;
        user_profile_enabled = true;
        memory_char_limit = 2640; # ~800 tokens (increased by 20% from default)
        user_char_limit = 1620; # ~500 tokens (increased by 20% from default)
        # Periodic memory nudge: remind the agent to consider saving memories
        # every N user turns. Set to 0 to disable. Only active when memory is enabled.
        nudge_interval = 10; # # Nudge every 10 user turns (0 = disabled)
      };

      # Local vLLM fleet (ai/radiance): OpenAI-compatible endpoint.
      providers.radiance = {
        base_url = "http://127.0.0.1:8000/v1";
        # Name of the env var holding the key; must match the variable in the
        # radiance_api_env secret (merged into $HERMES_HOME/.env by the module).
        key_env = "RADIANCE_API_KEY";
      };

      agent = {
        reasoning_effort = "xhigh";
        # Globally strip the built-in web toolset (web_search + web_extract)
        # from every platform, webapp included. Web search + page reading now
        # come from the mcp-searxng MCP server (searxng_web_search +
        # web_url_read). Subtracted last in _select_tool_names, so it wins
        # over any composite/platform re-enable.
        disabled_toolsets = [ "web" ];
      };

      model = {
        provider = "radiance";
        default = "ornith";
      };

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
          "hermes-lcm-x"
          "superpowers"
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
      # Superpowers — flatten .hermes-plugin/ to the package root with
      # skills/ beside it (the layout the plugin code supports).
      (pkgs.runCommand "superpowers" { } ''
        mkdir -p $out
        cp -r ${superpowersFetch}/.hermes-plugin/. $out/
        cp -r ${superpowersFetch}/skills $out/skills
      '')
    ];

    # MCP servers (rendered to config.yaml mcp_servers). Tool schemas
    # auto-defer behind tool_search, so each server costs one catalog
    # line, not its full schemas.
    mcpServers = {
      # Query NixOS system configuration, services, and options.
      # Shells out to local `nix` for flake-inputs / cache / store; the
      # gateway spawns it with a narrow PATH that omits the Nix profiles,
      # so those calls fail with "Nix is not installed or not in PATH".
      # Point PATH at the stable profile/system bins so `nix` (and git) resolve.
      # The wrapper cd's into the flake repo first so a pathless `flake-inputs`
      # (which reads the CWD) resolves this repo instead of the gateway's cwd.
      "mcp-nixos" = {
        command = let
          wrap = pkgs.writeShellScriptBin "mcp-nixos-cwd" ''
            cd /home/zachary/nix-config || exit 1
            exec ${pkgs.mcp-nixos}/bin/mcp-nixos "$@"
          '';
        in "${wrap}/bin/mcp-nixos-cwd";
        env = {
          PATH = "/nix/var/nix/profiles/default/bin:/run/current-system/sw/bin:/home/zachary/.nix-profile/bin:/nix/profile/bin:/etc/profiles/per-user/zachary/bin";
        };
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
      # Web search + page reading via the self-hosted SearXNG instance — the
      # single web tool, replacing the built-in web_search (SearXNG-backed) and
      # web_extract (dead on the SearXNG backend). searxng_web_search for
      # search, web_url_read to fetch a URL as markdown; no API keys. Same
      # stdio server + SEARXNG_URL as the programs.mcp searxng entry in mcp.nix.
      "mcp-searxng" = {
        command = lib.getExe pkgs.mcp-searxng;
        env = {
          SEARXNG_URL = "https://searxng.bpf.onl";
        };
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
      ".hermes/skills/hermes-lcm" = {
        source = "${lcmXPlugin}/skills/hermes-lcm";
      };
    };

  # Wipe agent-created (unmanaged) skills on every switch, so nix-config stays
  # the only durable skill source. Nix-managed skills are store symlinks and
  # bundled skills are named in ~/.hermes/skills/.bundled_manifest; the
  # script removes only real dirs whose declared name: is in neither, and
  # logs each removal to the switch output.
  home.activation.skillsWipe = ''
    ${pkgs.writeShellScript "skills-wipe" (builtins.readFile ./skills-wipe.sh)}
  '';
}

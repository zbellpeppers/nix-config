{
  inputs,
  config,
  lib,
  pkgs,
  ...
}:
let
  # LCM-X plugin (lossless context management). Pinned to the marketplace commit.
  lcmXPlugin = pkgs.fetchFromGitHub {
    owner = "electricsheephq";
    repo = "lcm-x";
    rev = "v0.31.0";
    hash = "sha256-VVuvVWsl/4I2om0f4dIjYgAoSk/B2H+g/19b5Wy+dK0=";
  };

  # Mnemosyne — local-first memory provider (marketplace id: mnemosyne,
  # pinned to the marketplace commit). Repo root = `mnemosyne-memory` core;
  # integrations/hermes = the `mnemosyne-hermes` provider plugin.
  #
  # Both are pip-style packages with entry points, so they go into the sealed
  # venv via extraPythonPackages (below) — not extraPlugins: entry points
  # self-register, and a memory provider is `kind: exclusive`, activated
  # solely by memory.provider.
  # rtk-rewrite — rewrites terminal commands through the `rtk` binary (on
  # PATH) before execution. Pinned to the marketplace commit.
  rtkRewriteFetch = pkgs.fetchFromGitHub {
    owner = "kerrz2020";
    repo = "hermes-rtk-rewrite";
    rev = "4c5f8a5abdfd7980cba5ef02df86b8efe52c00d6";
    hash = "sha256-WQbdijsQsWsROVDR2Npwx/IGTQdbNxO4CzNkjwpRS/k=";
  };

  mnemosyneFetch = pkgs.fetchFromGitHub {
    owner = "mnemosyne-oss";
    repo = "mnemosyne";
    name = "mnemosyne";
    rev = "7106311a95683cbb908b1f4f0f9f4df034aad50b";
    hash = "sha256-MPcFeiYgBgDiw8R9OGvVtkR06ZhqGB1oRYayVILIdPY=";
  };

  # Base hermes package, `full` variant (upstream's complete optional dep
  # groups); reused below to extract the interpreter the venv is locked to.
  hermesBase = inputs.hermes-agent.packages."x86_64-linux".default;

  # Interpreter the hermes venv is locked to. The venv builder
  # (nix/python.nix) SILENTLY drops any extraPythonPackages built for a
  # different interpreter — injected packages must use THIS one, and must be
  # buildPythonPackage (buildPythonApplication sets pythonModule = false and
  # is dropped too).
  hermesPython = hermesBase.passthru.python;
  hermesPythonPackages = hermesPython.pkgs;

  # PyYAML is deliberately kept OUT of propagatedBuildInputs: the sealed venv
  # already ships it, and checkPackageCollisions fails the build on any
  # overlap. dontCheckRuntimeDeps silences the hook that would demand it.
  mnemosyneMemory = hermesPythonPackages.buildPythonPackage {
    pname = "mnemosyne-memory";
    version = "4.0.0";
    src = mnemosyneFetch;
    format = "pyproject";
    # Build backend (setuptools.build_meta); without it pypaBuildPhase fails
    # with "Backend not available".
    nativeBuildInputs = [ hermesPythonPackages.setuptools ];
    dontCheckRuntimeDeps = true;
    # [embeddings] extra omitted: embeddings go through the radiance vLLM
    # API (MNEMOSYNE_EMBEDDING_API_URL below), not local ONNX models.
    propagatedBuildInputs = [ hermesPythonPackages."sqlite-vec" ];
  };

  mnemosyneHermes = hermesPythonPackages.buildPythonPackage {
    pname = "mnemosyne-hermes";
    version = "0.7.7";
    src = "${mnemosyneFetch}/integrations/hermes";
    format = "pyproject";
    # Build backend, as above.
    nativeBuildInputs = [ hermesPythonPackages.setuptools ];
    dontCheckRuntimeDeps = true;
    propagatedBuildInputs = [ mnemosyneMemory ];
  };

  # Skills: two levels under ./skills/. A top-level dir with its own
  # SKILL.md is a skill; one without is a category (children link as
  # <category>/<name>, plus DESCRIPTION.md when present). Category dirs are
  # real dirs, so hub-installed skills coexist with the store symlinks.
  skillsDir = ./skills;
  skillsTop = lib.attrNames
    (lib.filterAttrs (_: type: type == "directory") (builtins.readDir skillsDir));
  isSkillDir = d: (builtins.readDir d) ? "SKILL.md";
  flatSkillFiles = lib.map
    (name: lib.nameValuePair ".hermes/skills/${name}" { source = skillsDir + "/${name}"; })
    (lib.filter (n: isSkillDir (skillsDir + "/${n}")) skillsTop);
  categoryFiles = cat:
    let
      kids = builtins.readDir (skillsDir + "/${cat}");
    in
    (lib.map
      (s: lib.nameValuePair ".hermes/skills/${cat}/${s}" { source = skillsDir + "/${cat}/${s}"; })
      (lib.attrNames (lib.filterAttrs (_n: t: t == "directory") kids)))
    ++ lib.optional (kids ? "DESCRIPTION.md")
      (lib.nameValuePair ".hermes/skills/${cat}/DESCRIPTION.md" {
        source = skillsDir + "/${cat}/DESCRIPTION.md";
      });
  skillFiles = flatSkillFiles
    ++ lib.flatten (
      lib.map categoryFiles
      (lib.filter (n: !isSkillDir (skillsDir + "/${n}")) skillsTop));
in
{
  imports = [
    ./tokenjuice
  ];

  services.hermes-agent = {
    enable = true;
    gateway.enable = true;
    # `full` variant stamped with the real release version (upstream: 0.0.0);
    # the mnemosyne packages enter via extraPythonPackages (see let-block).
    package = hermesBase.override {
      version = "0.23.6";
      extraPythonPackages = [
        mnemosyneMemory
        mnemosyneHermes
      ];
    };

    # extraPackages is the one channel reaching BOTH the user profile
    # (home.packages) and the gateway unit's curated PATH.
    extraPackages = with pkgs; [
      rtk
      ripgrep
      fd
      gnumake
    ];

    environmentFiles = [
      "/run/agenix/radiance_api_env"
      "/run/agenix/lcm_api_env"        # LCM_EMBEDDING_API_KEY
      "/run/agenix/mnemosyne_api_env"  # MNEMOSYNE_EMBEDDING_API_KEY
      "/run/agenix/context7_api_env"
    ];

    # Mutable agent workspace — deliberately NOT in this repo; documents/ is
    # the source of truth, copied into the workspace on activation.
    workingDirectory = "${config.home.homeDirectory}/.hermes/workspace";
    hermesHomeFiles."SOUL.md" = ./docs/SOUL.md;
    documents = {
      "AGENTS.md" = ./docs/AGENTS.md;
    };

    # Non-secret env vars, written to $HERMES_HOME/.env on activation.
    environment = {
      # LCM-X: durable redaction of the default sensitive-pattern catalog
      # (api keys, bearer tokens, private keys, ...) before storage/indexing.
      LCM_SENSITIVE_PATTERNS_ENABLED = "true";
      # LCM-X embeddings: standalone llama.cpp sidecar (qwen3-embedding 0.6B,
      # 1024-dim), kept off the radiance fleet so it never fights the primary
      # model for VRAM. HTTP counts as "non-local" to lcm-x, so this explicit
      # enable is the required consent; key via /run/agenix/lcm_api_env.
      LCM_EMBEDDINGS_ENABLED = "true";
      LCM_EMBEDDING_PROVIDER = "openai-compatible";
      LCM_EMBEDDING_MODEL = "qwen3-embedding";
      LCM_EMBEDDING_BASE_URL = "https://embed.bpf.onl/v1";
      # Mnemosyne embeddings: the same sidecar, through the TLS reverse proxy
      # — the plugin refuses credentialed calls over non-HTTPS (and redirects),
      # so a loopback URL is unusable while a key is set. Key via
      # /run/agenix/mnemosyne_api_env.
      MNEMOSYNE_EMBEDDING_API_URL = "https://embed.bpf.onl/v1";
      MNEMOSYNE_EMBEDDING_MODEL = "qwen3-embedding";
      MNEMOSYNE_EMBEDDING_DIM = "1024";
      # Registers the /lcm slash commands (needed for the one-time
      # /lcm embed warmup).
      LCM_ENABLE_SLASH_COMMAND = "1";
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
        # Mnemosyne (local SQLite) is the memory provider.
        provider = "mnemosyne";
        memory_enabled = false;
        user_profile_enabled = false;
        # Periodic "consider saving memories" nudge every N user turns;
        # 0 = off; only active when memory is enabled.
        nudge_interval = 10;
      };

      # Local vLLM fleet (ai/radiance): OpenAI-compatible endpoint.
      providers.radiance = {
        base_url = "http://127.0.0.1:8000/v1";
        key_env = "RADIANCE_API_KEY";
      };

      agent = {
        reasoning_effort = "xhigh";
        # Globally strip the built-in web toolset (web_search + web_extract).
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

      # Disable self-improvement review as it was disregarding nix-config
      auxiliary = {
        background_review = {
          enabled = false;
        };
      };

      # Plugins (opt-in). The bundled names use Hermes's plugin name;
      plugins = {
        enabled = [
          "disk-cleanup"
          "security-guidance"
          "advanced-delegation"
          "tokenjuice"
          "hermes-lcm-x"
          "rtk-rewrite"
          "mnemosyne-nudge"
        ];
      };

      # lcm-x context engine (replaces the built-in compressor; see the
      # hermes-config skill for the engine catalog).
      context = {
        engine = "lcm-x";
      };
    };

    # External plugins via the declarative path: each is a source tree
    # (plugin.yaml + __init__.py at root) symlinked into $HERMES_HOME/plugins.
    extraPlugins = [
      # Mnemosyne nudge: periodic save-reminder (every memory.nudge_interval
      # turns) as a pre_llm_call injection — the built-in background review
      # only fires with the built-in store, which is off here.
      (pkgs.runCommand "mnemosyne-nudge" { } ''
        mkdir -p $out
        cp -r ${./plugins/mnemosyne-nudge}/. $out/
      '')
      # Advanced Delegation — extra delegate_task modes (model/profile routes);
      # official NousResearch plugins.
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
      # it; requires the `tokenjuice` CLI (see ./tokenjuice).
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
      # LCM-X (see lcmXPlugin); source tree at the plugin root, used as-is.
      lcmXPlugin
      # rtk-rewrite (see rtkRewriteFetch); the desktop/ subdir is linked into
      # $HERMES_HOME/desktop-plugins by zzLinkRtkRewriteDesktop below.
      (pkgs.runCommand "rtk-rewrite" { } ''
        mkdir -p $out
        cp -r ${rtkRewriteFetch}/. $out/
      '')
    ];

    # MCP servers (rendered to config.yaml mcp_servers); tool schemas
    # auto-defer behind tool_search.
    mcpServers = {
      # Gateway PATH omits Nix profiles, so `nix`/`git` wouldn't resolve —
      # pin the profile/system bins, and cd into the flake repo first so a
      # pathless `flake-inputs` (reads CWD) resolves this repo.
      "mcp-nixos" = {
        command =
          let
            wrap = pkgs.writeShellScriptBin "mcp-nixos-cwd" ''
              cd /home/zachary/nix-config || exit 1
              exec ${pkgs.mcp-nixos}/bin/mcp-nixos "$@"
            '';
          in
          "${wrap}/bin/mcp-nixos-cwd";
        env = {
          PATH = "/nix/var/nix/profiles/default/bin:/run/current-system/sw/bin:/home/zachary/.nix-profile/bin:/nix/profile/bin:/etc/profiles/per-user/zachary/bin";
        };
      };
      # Fetch up-to-date documentation for libraries and frameworks.
      "context7" = {
        command = lib.getExe pkgs.context7-mcp;
      };
      # Free local URL fetcher (HTML → markdown, no API keys).
      "mcp-server-fetch" = {
        command = lib.getExe pkgs.mcp-server-fetch;
      };
      # Web search + page reading via the self-hosted SearXNG (replaces the
      # built-in web_search/web_extract tools).
      "mcp-searxng" = {
        command = lib.getExe pkgs.mcp-searxng;
        env = {
          SEARXNG_URL = "https://searxng.bpf.onl";
        };
      };
    };
  };

  # Hermes CLI on the user PATH, sharing state (~/.hermes) with the gateway
  # user service.
  programs.hermes-agent = {
    enable = true;
    desktop.enable = true;
  };

  # Skills and skins (hermes reads both at startup). Store symlinks are
  # read-only: edit the repo copy, never the live link (hermes-config skill).
  home.file =
    (lib.listToAttrs skillFiles)
    // (lib.mapAttrs'
      (name: _: lib.nameValuePair ".hermes/skins/${name}" { source = ./skins + "/${name}"; })
      (
        lib.filterAttrs (name: type: type == "regular" && lib.hasSuffix ".yaml" name) (
          builtins.readDir ./skins
        )
      )
    )
    // {
      # Bundled hermes-lcm skill from the LCM-X plugin.
      ".hermes/skills/hermes-lcm" = {
        source = "${lcmXPlugin}/skills/hermes-lcm";
      };
    };

  # Wipe unmanaged skills on every switch, skills are declared or die.
  home.activation.skillsWipe = ''
    ${pkgs.writeShellScript "skills-wipe" ''
      exec ${pkgs.xonsh}/bin/xonsh ${
        pkgs.writeTextFile {
          name = "skills-wipe.xsh";
          destination = "/skills-wipe.xsh";
          text = builtins.readFile ./skills-wipe.xsh;
        }
      }/skills-wipe.xsh "$@"
    ''}
  '';

  # rtk-rewrite desktop UI (optional pane + status chip). Symlinked under the
  # bare plugin name — activation prunes only nix-managed-* under plugins/,
  # so this survives switches (Pattern A').
  home.activation.zzLinkRtkRewriteDesktop = ''
    run mkdir -p ${config.home.homeDirectory}/.hermes/desktop-plugins
    run ln -sfn ${rtkRewriteFetch}/desktop ${config.home.homeDirectory}/.hermes/desktop-plugins/rtk-rewrite
  '';
}

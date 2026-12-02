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
    rev = "v0.31.0";
    hash = "sha256-VVuvVWsl/4I2om0f4dIjYgAoSk/B2H+g/19b5Wy+dK0=";
  };

  # Mnemosyne — local-first memory provider (SQLite + sqlite-vec + FTS5,
  # episodic consolidation, temporal knowledge graph). Marketplace catalog
  # id: mnemosyne; pinned to the marketplace-pinned commit (v0.7.7). The
  # repo root is the `mnemosyne-memory` core package; integrations/hermes is
  # the `mnemosyne-hermes` provider plugin.
  #
  # Both are pip-style packages with entry points (hermes_agent.plugins /
  # hermes_agent.memory_providers), so they go into the sealed venv via
  # extraPythonPackages (see `package` below) — not extraPlugins: the entry
  # points self-register, and a memory provider is `kind: exclusive`, which
  # activates solely via memory.provider (no plugins.enabled entry needed).
  # rtk-rewrite — rewrites Hermes terminal commands through the `rtk`
  # binary (rtk-ai/rtk, from nixpkgs, on PATH) before execution, so RTK's
  # compressed output (git status, cargo/npm test, ls, grep, ...) is what
  # reaches the model context. Community plugin (kerrz2020): a
  # pre_tool_call bridge to `rtk rewrite`; all rewrite logic lives in the
  # binary. Whole source tree at the repo root (plugin.yaml + __init__.py).
  # Pinned to the marketplace-pinned commit.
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

  # Base hermes package (the `full` variant: upstream's complete optional
  # dependency groups). Reused below to extract the interpreter the venv is
  # locked to.
  hermesBase = inputs.hermes-agent.packages."x86_64-linux".default;

  # Interpreter the hermes venv is locked to (pm/lock.json -> nix/pythonLock.nix,
  # exposed via the package passthru). The venv builder (nix/python.nix)
  # SILENTLY drops any extraPythonPackages built for a *different* interpreter
  # (filter on pythonModule) — so injected packages must be built with THIS
  # interpreter. buildPythonPackage (not buildPythonApplication) is required:
  # applications set pythonModule = false and get dropped as well.
  hermesPython = hermesBase.passthru.python;
  hermesPythonPackages = hermesPython.pkgs;

  # PyYAML is declared in both wheels' metadata but deliberately kept OUT of
  # propagatedBuildInputs: the sealed venv already ships it, and the venv
  # collision check (hermes-agent.nix checkPackageCollisions) fails the
  # build on any overlapping name in the extraPythonPackages closure.
  # dontCheckRuntimeDeps silences the python-runtime-deps-check hook, which
  # would otherwise demand the omitted PyYAML.
  mnemosyneMemory = hermesPythonPackages.buildPythonPackage {
    pname = "mnemosyne-memory";
    version = "4.0.0";
    src = mnemosyneFetch;
    format = "pyproject";
    # Build backend for the pyproject build-system (setuptools.build_meta);
    # without it pypaBuildPhase fails with "Backend not available".
    nativeBuildInputs = [ hermesPythonPackages.setuptools ];
    dontCheckRuntimeDeps = true;
    # The [embeddings] extra pulls fastembed + onnxruntime (local ONNX
    # models). Omitted: embeddings go through the radiance vLLM
    # OpenAI-compatible API (MNEMOSYNE_EMBEDDING_API_URL below); fastembed
    # imports are lazy/optional.
    propagatedBuildInputs = [ hermesPythonPackages."sqlite-vec" ];
  };

  mnemosyneHermes = hermesPythonPackages.buildPythonPackage {
    pname = "mnemosyne-hermes";
    version = "0.7.7";
    src = "${mnemosyneFetch}/integrations/hermes";
    format = "pyproject";
    # Build backend for the pyproject build-system (setuptools.build_meta);
    # without it pypaBuildPhase fails with "Backend not available".
    nativeBuildInputs = [ hermesPythonPackages.setuptools ];
    dontCheckRuntimeDeps = true;
    propagatedBuildInputs = [ mnemosyneMemory ];
  };

  # Skills: two levels under ./skills/. A top-level dir that has its own
  # SKILL.md is a skill -> ~/.hermes/skills/<name>. A top-level dir without
  # one is a category: each child dir -> ~/.hermes/skills/<category>/<name>,
  # plus a DESCRIPTION.md blurb when present (web/ ships none — the hub
  # already owns that file in the live web/ dir). Home-manager makes the
  # category dir a real directory, so hub-installed skills coexist with our
  # store symlinks inside it.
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
    # `full` variant (upstream's complete optional dependency groups),
    # stamped with the real release version (upstream defaults to 0.0.0) and
    # extended with the mnemosyne memory provider: an entry-point-based
    # plugin, self-registers in the venv (no extraPlugins directory needed).
    # Built against the venv's locked interpreter (hermesPython above) —
    # packages built for any other interpreter are silently dropped by
    # nix/python.nix.
    package = hermesBase.override {
      version = "0.23.6";
      extraPythonPackages = [
        mnemosyneMemory
        mnemosyneHermes
      ];
    };

    # extraPackages is the one channel that reaches BOTH the user profile
    # (home.packages) and the gateway unit's curated PATH
    extraPackages = with pkgs; [
      rtk
      ripgrep
      fd
    ];

    environmentFiles = [
      "/run/agenix/radiance_api_env"
      # LCM_EMBEDDING_API_KEY for lcm-x semantic embeddings (env format).
      "/run/agenix/lcm_api_env"
      # MNEMOSYNE_EMBEDDING_API_KEY for mnemosyne's radiance embedding
      # endpoint (env format).
      "/run/agenix/mnemosyne_api_env"
      "/run/agenix/context7_api_env"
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
      # LCM-X: durable redaction of the default sensitive-pattern catalog
      # (api keys, bearer tokens, password assignments, private keys) before
      # storage, FTS indexing, summarization, replay and externalized payloads.
      # Opt-in; the default sends everything to the store in plaintext.
      LCM_SENSITIVE_PATTERNS_ENABLED = "true";
      # LCM-X semantic embeddings: served by the standalone llama.cpp
      # sidecar (qwen3-embedding 0.6B, 1024-dim) at
      # https://embed.bpf.onl/v1 — kept off the radiance fleet so it never
      # fights the primary model for VRAM. Key arrives via
      # /run/agenix/lcm_api_env above. HTTP providers count as "non-local"
      # to lcm-x, so the explicit enable is the required consent.
      # OpenViking keeps gemma2 (768-dim) from the radiance fleet.
      LCM_EMBEDDINGS_ENABLED = "true";
      LCM_EMBEDDING_PROVIDER = "openai-compatible";
      LCM_EMBEDDING_MODEL = "qwen3-embedding";
      LCM_EMBEDDING_BASE_URL = "https://embed.bpf.onl/v1";
      # Mnemosyne semantic embeddings: the same standalone llama.cpp
      # sidecar as LCM-X (qwen3-embedding 0.6B, 1024-dim), reached through
      # the TLS reverse proxy — the plugin refuses credentialed calls over
      # non-HTTPS endpoints (and over redirects), so a loopback URL is
      # unusable while a key is set. A non-OpenRouter
      # MNEMOSYNE_EMBEDDING_API_URL routes every embedding call to that API
      # (no local ONNX model download); the key arrives via
      # /run/agenix/mnemosyne_api_env above.
      MNEMOSYNE_EMBEDDING_API_URL = "https://embed.bpf.onl/v1";
      MNEMOSYNE_EMBEDDING_MODEL = "qwen3-embedding";
      MNEMOSYNE_EMBEDDING_DIM = "1024";
      # Registers the /lcm slash commands. Required for the one-time
      # /lcm embed warmup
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
        # Periodic memory nudge: remind the agent to consider saving memories
        # every N user turns. Set to 0 to disable. Only active when memory is enabled.
        nudge_interval = 10; # # Nudge every 10 user turns (0 = disabled)
      };

      # Local vLLM fleet (ai/radiance): OpenAI-compatible endpoint.
      providers.radiance = {
        base_url = "http://127.0.0.1:8000/v1";
        key_env = "RADIANCE_API_KEY";
      };

      agent = {
        reasoning_effort = "xhigh";
        # Globally strip the built-in web toolset (web_search + web_extract)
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
      # Mnemosyne nudge — periodic in-prompt reminder (every
      # memory.nudge_interval user turns) to consider saving to the Mnemosyne
      # store. The built-in background memory review only fires when the
      # built-in MEMORY.md/USER.md store is enabled, which is deliberately
      # off here (memory.provider = mnemosyne), so the plugin re-creates the
      # cadence as a pre_llm_call context injection.
      (pkgs.runCommand "mnemosyne-nudge" { } ''
        mkdir -p $out
        cp -r ${./plugins/mnemosyne-nudge}/. $out/
      '')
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
      # rtk-rewrite — terminal command rewriting through rtk (see
      # rtkRewriteFetch). Whole source tree at the plugin root; the
      # desktop/ subdir is additionally linked into
      # $HERMES_HOME/desktop-plugins (zzLinkRtkRewriteDesktop below).
      (pkgs.runCommand "rtk-rewrite" { } ''
        mkdir -p $out
        cp -r ${rtkRewriteFetch}/. $out/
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
      # Free local URL fetcher (HTML → markdown, no API keys). Complements
      # web_extract's keyless ring: deterministic for static pages, no
      # vendor roulette.
      "mcp-server-fetch" = {
        command = lib.getExe pkgs.mcp-server-fetch;
      };
      # Web search + page reading via the self-hosted SearXNG instance
      # This replaces the built-in web_search and web_extract tools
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

  # Custom skills and skins (hermes reads both at startup). Skills: two-level
  # mapping built above — flat skills link as <name>, category children as
  # <category>/<name>. Skins: every .yaml in ./skins/ -> ~/.hermes/skins/<name>.
  # Skill dirs are symlinked into the store — they are read-only, so don't
  # let the agent edit them in place; edit the repo copy instead.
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

  # rtk-rewrite desktop UI (optional pane + status-bar chip). Desktop
  # plugins load from $HERMES_HOME/desktop-plugins on the machine running
  # the desktop app; the agent side works without it. Symlinked under the
  # bare plugin name — activation prunes only nix-managed-* under
  # plugins/, so this survives switches (Pattern A').
  home.activation.zzLinkRtkRewriteDesktop = ''
    run mkdir -p ${config.home.homeDirectory}/.hermes/desktop-plugins
    run ln -sfn ${rtkRewriteFetch}/desktop ${config.home.homeDirectory}/.hermes/desktop-plugins/rtk-rewrite
  '';
}

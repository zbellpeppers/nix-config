# hermes-agent (NousResearch) — the box's personal agent.
# HM module from the hermes-agent flake input: user services, no root.
# Model: local radiance (OpenAI-compatible; loopback needs no auth).
# Long-term memory: ai-memory over HTTP MCP — the bearer is rendered at
# connect time from the process environment (${AI_MEMORY_TOKEN}, loaded from
# the agenix env file), so the token never enters the nix store.
# Attribution: the aim_ key is zachary's own user-scoped ai-memory account
# (restricted to his projects by design); hermes reuses it (see ai-memory.nix).
{
  inputs,
  lib,
  pkgs,
  modules,
  ...
}:
{
  imports = [
    inputs.hermes-agent.homeManagerModules.default
    ./ai-memory.nix # lifecycle hooks + routing skills from the ai-memory flake input
    ./mcp.nix # MCP server declarations
  ];

  # Upstream hardens the gateway/backend units with NoNewPrivileges=true,
  # which makes the NOPASSWD rules from programs.nix-agent.privilegedAutomation
  # unreachable from agent sessions (sudo cannot escalate under NoNewPrivs).
  # Policy 2026-12-09: agents may dry-activate/switch via nix-agent (flake-scoped
  # NOPASSWD; dry-activate preferred, switch to apply). Revert = delete these
  # two lines + privilegedAutomation in hosts/king/ai/nix-agent.nix.
  systemd.user.services.hermes-agent.Service.NoNewPrivileges = lib.mkForce false;
  systemd.user.services.hermes-backend.Service.NoNewPrivileges = lib.mkForce false;

  # CLI on PATH (+ HERMES_HOME for the interactive session).
  programs.hermes-agent = {
    enable = true;
    # Electron desktop app + launcher; without a sessionTokenFile it runs
    # its own backend against the shared HERMES_HOME.
    desktop.enable = true;
  };

  services.hermes-agent = {
    enable = true;
    # The flake never passes `version` to the package (it defaults to
    # "0.0.0"), so pin the release version explicitly.
    package = inputs.hermes-agent.packages.${pkgs.system}.default.override {
      version = "1.0.0";
    };
    gateway.enable = true; # session hub; unit: hermes-agent
    backend.mode = "dashboard"; # + hermes-backend unit, admin panel on :9119
    backend.port = 9119;

    # Repo cwd: hook payloads carry Path.cwd(), so events resolve
    # ~/nix-config/.ai-memory.toml (local marker → project pinning +
    # session-start briefing). Also renders terminal.cwd in config.yaml.
    workingDirectory = "/home/zachary/nix-config";

    # Tools for the gateway unit's curated PATH (it omits nix profiles).
    extraPackages = with pkgs; [
      ripgrep
      fd
      gnumake
      # rtk binary the rtk-rewrite plugin shells out to (rtk rewrite).
      (callPackage modules.rtk { })
    ];

    # Advanced Delegation: model_map / profile_routes backends for
    # delegate_task. Catalog plugin pinned to the sha this hermes release's
    # plugin-catalog ships; the repo keeps it in a subdirectory, but
    # extraPlugins wants plugin.yaml + __init__.py at the package root.
    extraPlugins = [
      (pkgs.stdenvNoCC.mkDerivation {
        pname = "advanced-delegation";
        version = "1.2.0";
        src = pkgs.fetchFromGitHub {
          owner = "NousResearch";
          repo = "hermes-official-plugins";
          rev = "610da681bc9d1ce86b7ce600ace33d3e614d09c9";
          hash = "sha256-Jdq7RHXyyBrXOdItVBLtXYbY/okv5hKpddZA2h1Yf8k=";
        };
        installPhase = ''
          runHook preInstall
          mkdir -p $out
          cp -r $src/advanced-delegation/. $out/
          runHook postInstall
        '';
      })
      # rtk-rewrite: pre_tool_call adapter rewriting terminal commands
      # through `rtk rewrite` (upstream installer: rtk init --agent hermes).
      # Thin Python shim — all rewrite logic is in the rtk binary, which
      # rides along via extraPackages. Pinned to the v1.3.0 tag modules/rtk
      # builds; same tree, so the fetch hash matches that module's src.
      (pkgs.stdenvNoCC.mkDerivation {
        pname = "rtk-rewrite";
        version = "0.1.0"; # plugin manifest version, not the rtk release
        src = pkgs.fetchFromGitHub {
          owner = "rtk-ai";
          repo = "rtk";
          rev = "b3693b49c56ce2bf8d6529600a8a586345a6f226"; # tag v1.3.0
          hash = "sha256-xLHs8+kw9hSGbenKBryCSpkLsYB5LseqBpLV/XCyAd0=";
        };
        installPhase = ''
          runHook preInstall
          mkdir -p $out
          cp -r $src/hooks/hermes/rtk-rewrite/. $out/
          runHook postInstall
        '';
      })
      # self-review: pi-style periodic session self-review. post_llm_call
      # gate (turn interval + user-correction/tool-failure signals) spends
      # the turn's side_question_token on ctx.fork_session; the reviewer
      # fork edits the repo skills under ./skills (never skill_manage, never
      # commits). Replaces the built-in auxiliary.background_review fork,
      # disabled in settings below. Needs the llm.session_fork capability
      # grant + fork_tools (plugins.entries below).
      (pkgs.stdenvNoCC.mkDerivation {
        pname = "self-review";
        version = "0.1.0";
        src = ./plugins/self-review;
        installPhase = ''
          runHook preInstall
          mkdir -p $out
          cp plugin.yaml __init__.py $out/
          runHook postInstall
        '';
      })
      # intelligent-tool-break: /break marks a stalled in-flight tool call
      # broken without cancelling the turn; /break {note} rides the note into
      # the broken result; /again reissues the call once. Catalog plugin
      # pinned to the sha this hermes release's plugin-catalog ships (public
      # edition: hooks only, no process kills, no host patching). Desktop-
      # first: the app runs slash commands while a turn is live; the classic
      # CLI queues them until the turn ends.
      (pkgs.stdenvNoCC.mkDerivation {
        pname = "intelligent-tool-break";
        version = "1.3.6";
        src = pkgs.fetchFromGitHub {
          owner = "apoapostolov";
          repo = "hermes-agent-awesome-plugins";
          rev = "2d72584692123172705769b9de7fcee00af6a0d7"; # catalog pin
          hash = "sha256-XHnPffW8DBVe4YbDoqXR1Hbb4lZ2y7XZUMng6ayjUks=";
        };
        installPhase = ''
          runHook preInstall
          mkdir -p $out
          cp -r $src/public/intelligent-tool-break/. $out/
          runHook postInstall
        '';
      })
    ];

    hermesHomeFiles."SOUL.md" = ./docs/SOUL.md;
    # TUI/desktop theme; selected by display.skin in settings below.
    hermesHomeFiles."skins/dark-kanagawa.yaml" = ./skins/dark-kanagawa.yaml;

    environmentFiles = [ "/run/agenix/hermes_env" ];

    settings = {
      model = {
        base_url = "http://127.0.0.1:8000/v1";
        default = "qwen";
      };
      # keep auxiliary/compression LLM calls on radiance too (the default
      # summary model would reach for OpenRouter, which has no key here).
      # threshold 0.8: compact at 80% of the window (default 0.50; also
      # overrides the 0.75 floor for sub-512K windows).
      compression = {
        summary_model = "qwen";
        threshold = 0.8;
      };
      webapp.enabled = false; # desktop app replaces the browser webapp
      updates.check = false; # declarative box: no self-update checks
      # Declarative box: nothing installs or fetches at runtime outside the store.
      model_catalog.enabled = false; # model picker lists from the in-repo snapshot
      security.allow_lazy_installs = false; # no PyPI lazy-installs of backend extras
      lsp.install_strategy = "manual"; # language servers from PATH only, never npm-installed
      telemetry.shared_metrics = {
        enabled = false;
        send = false;
      };
      sessions = {
        auto_prune = true;
        retention_days = 90; # only ENDED sessions; open/pinned untouched
      };
      # Per-model reasoning effort: qwen -> xhigh (docs/hermes-yaml-reference.yml,
      # agent.reasoning_overrides; checked before global agent.reasoning_effort).
      agent.reasoning_overrides = {
        qwen = "xhigh";
      };
      # Toolsets: drop web (no cloud keys), image gen and TTS everywhere.
      # video (video_analyze) is default-off -> explicit cli pin (what
      # `hermes tools` writes) layers it on the hermes-cli composite.
      agent.disabled_toolsets = [
        "web"
        "image_gen"
        "tts"
      ];
      platform_toolsets.cli = [
        "hermes-cli"
        "video"
      ];
      display.skin = "dark-kanagawa";
      # Desktop tapbacks: enables the react_to_message tool (desktop_ui
      # toolset); off by default upstream.
      display.message_reactions = true;
      # Memory-save notices (/refine; the built-in background review is off,
      # see auxiliary below): report WHAT changed (content previews from the
      # tool calls) instead of the generic "Skill 'x' patched" line. The
      # desktop renders these as persistent transcript rows (review.summary),
      # not transients.
      display.memory_notifications = "verbose";
      # Built-in post-turn review OFF: the self-review plugin (extraPlugins
      # above) replaces it with a pi-style signal-gated fork that edits repo
      # skills instead of ~/.hermes state. /refine still works.
      auxiliary.background_review.enabled = false;

      # Built-in memory stores off — long-term memory is ai-memory via MCP
      # (./ai-memory.nix). Keys: docs/hermes-yaml-reference.yml (memory section).
      memory = {
        memory_enabled = false;
        user_profile_enabled = false;
      };
      # Repo-managed skills (./skills: nix-config, nix-verify, ...): pinned
      # into the store via external_dirs, which hermes treats READ-ONLY —
      # skill_manage creation still lands in ~/.hermes/skills/, so declarative
      # skills cannot drift. Edit the repo copy + rebuild to change them.
      # write_approval gates every skill_manage mutation (foreground turns AND
      # the background review fork) behind /skills pending -> diff -> approve.
      skills = {
        external_dirs = [ "${./skills}" ];
        write_approval = true;
      };
      # Plugins are opt-in: plugins.enabled is the allow-list, plugins.disabled
      # wins over it. Nix owns these lists — activation replaces the desktop
      # app's runtime toggles. Bundled backends/platforms auto-load regardless.
      # advanced-delegation, rtk-rewrite, and intelligent-tool-break install
      # via extraPlugins above; matched by their manifest names (flat-tree
      # plugins key on the manifest name:).
      plugins = {
        enabled = [
          "hermes-mobile-app-connector"
          "disk-cleanup"
          "security-guidance"
          "advanced-delegation"
          "rtk-rewrite"
          "self-review"
          "intelligent-tool-break"
        ];
        disabled = [
          "google"
          "qqbot"
          "weixin"
        ];
        # self-review needs the session-fork lease capability (declared in its
        # manifest) plus the core tools its reviewer fork may call: repo skill
        # editing (read/search/patch/write) and `git add -N` via terminal.
        entries.self-review = {
          granted_capabilities = [ "llm.session_fork" ];
          fork_tools = [
            "read_file"
            "search_files"
            "patch"
            "write_file"
            "terminal"
          ];
        };
      };
      # Model-routes ladder (advanced-delegation model_map backend): one local
      # model, so routes differ only in reasoning effort — cheap tiers keep
      # background subagents off the interactive session's GPU queue (radiance
      # caps at max-num-seqs=2). Cheapest first; `default` serves tasks that
      # pick no route. Schema: plugin model_map.py ROUTE_FIELDS (name,
      # description, model + provider|base_url; no named provider here, so
      # each route targets radiance directly).
      delegation = {
        backend = "model_map";
        backends.model_map = {
          options = [
            {
              name = "fast";
              description = "Fully specified, verifiable work: renames, reformatting, bulk edits.";
              base_url = "http://127.0.0.1:8000/v1";
              model = "qwen";
              reasoning_effort = "low";
            }
            {
              name = "standard";
              description = "Specified feature slice or bug fix with tests.";
              base_url = "http://127.0.0.1:8000/v1";
              model = "qwen";
              reasoning_effort = "medium";
            }
            {
              name = "deep";
              description = "Cross-module work, hard debugging, final review.";
              base_url = "http://127.0.0.1:8000/v1";
              model = "qwen";
              reasoning_effort = "high";
            }
          ];
          default = "standard";
        };
      };
    };
  };
}

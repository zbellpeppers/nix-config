{
  pkgs,
  ...
}:
{
  imports = [
    ./skills
    ./mcp/default.nix
    ./ai-memory
  ];

  # Global standing instructions for the top-of-mind extension
  # (king/pi/extensions/top-of-mind/); per-cwd content lives in each repo's
  # .pi/top-of-mind.md. Edit here, rebuild to apply.
  home.file.".pi/agent/top-of-mind.md".source = ./top-of-mind.md;

  programs.pi-coding-agent = {
    enable = true;
    # Global system prompt appended to auto-generated
    appendSystem = ./SYSTEM.md;

    models = {
      providers = {
        radiance = {
          api = "openai-completions";
          # "!" prefix: run as shell command, stdout becomes the key
          apiKey = "!cat /run/agenix/radiance_api_key";
          baseUrl = "http://127.0.0.1:8000/v1";
          models = [
            {
              id = "qwen";
              input = [
                "text"
                "image"
              ];
              reasoning = true;
              # qwen4 template accepts only xhigh/high/low/off; medium is
              # pi's startup default so it maps to the nearest supported level
              thinkingLevelMap = {
                off = "off";
                minimal = null;
                low = "low";
                medium = "high";
                high = "high";
                xhigh = "xhigh";
                max = null;
              };
              contextWindow = 327680; # radiance max-model-len (2 full sessions in the KV pool)
              # Output cap (not window): 65536 covers long reviews and
              # keeps a sane per-response ceiling below the window.
              maxTokens = 65536;
            }
          ];
        };
      };
    };

    settings = {
      # Model and Thinking
      defaultProvider = "radiance";
      defaultModel = "qwen";
      modelThinkingLevels = {
        "radiance/qwen" = "high";
      };

      # Compaction is managed by pi-vcc (npm:@sting8k/pi-vcc): algorithmic
      # extraction, no LLM calls, transcript preserved (vcc_recall searches
      # the raw session file). It hooks session_before_compact and takes
      # over /compact + automatic compaction — Pi's native trigger must
      # stay ON (pi-vcc replaces the summarizer, not the trigger).
      # (pi-voluntary-compaction removed 2026-12-13: its checkpoint-jump
      # payloads could go stale vs. the live request and confuse the agent;
      # smart-compact removed 2026-12-12: auto-recall's per-message tool
      # churn invalidated its background-prepared summaries before reuse.)
      compaction = {
        enabled = true;
        reserveTokens = 24576;
      };

      # Tools
      defaultTools = [
        "read"
        "bash"
        "edit"
        "write"
      ];

      # Resources
      packages = [
        "npm:@juicesharp/rpiv-ask-user-question"
        "npm:pi-background-tasks"
        "npm:pi-attachments"
        "npm:@sting8k/pi-vcc"
      ];
      extensions = (import ./extensions { inherit pkgs; }) ++ [
        # built-in BM25 tool_search disabled; the in-repo embedder-backed
        # tool-search extension registers the same name (with reachesTools)
        # and is the sole deferred-tool loader + already-declared echo
        "-builtin:tool-search"
        "rpiv-ask-user-question"
        "pi-background-tasks"
        # in-repo: vendored rtk.ts pi extension (rtk 1.3.0 `rtk init --agent
        # pi --global` output; rewrite-only bash compaction — probe-verified
        # 11/11 round-trip, recall sqlite recovers full output). Replaces
        # tokenjuice (archived 2026-12-15); write-class commands excluded in
        # ~/.config/rtk/config.toml [hooks] exclude_commands.
        "${./rtk/rtk.ts}"
        "pi-attachments"
        "pi-vcc"
      ];
    };
  };

  # pi-markdown-preview launches a headless Chromium for browser/PDF preview;
  # its probe list has no vivaldi, so point it at the daily browser
  home.sessionVariables.PUPPETEER_EXECUTABLE_PATH = "${pkgs.vivaldi}/bin/vivaldi";

  # rtk config: recall sqlite on (lossless recovery of elided output),
  # telemetry off, write-class commands never auto-rewritten (Dec-8/Dec-12
  # brick risk lives in rewrite of mutating commands).
  xdg.configFile."rtk/config.toml".text = ''
    [tracking]
    enabled = false
    history_days = 90

    [telemetry]
    enabled = false

    [retriever]
    mode = "sqlite"

    [hooks]
    exclude_commands = ["sudo", "shutdown", "reboot", "rm ", "git push", "git commit", "git checkout", "nixos-rebuild", "agenix"]
  '';
}

{pkgs, ...}: let
  # Shared with radiance: context.<model> is the fleet max-model-len.
  inherit ((import ../../../hosts/king/ai/radiance/context.nix)) context;
in {
  imports = [
    ./skills
    ./mcp/default.nix
    ./ai-memory
  ];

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
              contextWindow = context.qwen; # radiance max-model-len (2 full sessions in the KV pool)
              # Output cap (not window): 65536 covers long reviews and
              # keeps a sane per-response ceiling below the window.
              maxTokens = 65536;
            }
            {
              id = "muse";
              # Fleet entry runs mm-max-patches: 0 — vision tower not loaded.
              input = [
                "text"
                "image"
              ];
              reasoning = true;
              # muse15.jinja branches on reasoning_effort with keys
              # low/medium/high/xhigh only (default xhigh); off/minimal clamp
              # to the template's floor (low), max to its ceiling (xhigh) —
              # same clamps as the author's reasoning-effort-map.
              thinkingLevelMap = {
                off = "low";
                minimal = "low";
                low = "low";
                medium = "medium";
                high = "high";
                xhigh = "xhigh";
                max = "xhigh";
              };
              contextWindow = context.muse; # radiance max-model-len (muse fleet entry)
              # Output cap (not window), same ceiling as the qwen entry.
              maxTokens = 65536;
            }
          ];
        };
      };
    };

    settings = {
      # Model and Thinking
      defaultProvider = "radiance";
      defaultModel = "muse";
      modelThinkingLevels = {
        "radiance/qwen" = "xhigh";
        "radiance/muse" = "xhigh";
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
        "npm:@agegr/pi-ask-user"
        "npm:pi-background-tasks"
        "npm:pi-attachments"
        "npm:@sting8k/pi-vcc"
        "npm:pi-context-view"
      ];
      extensions =
        (import ./extensions {inherit pkgs;})
        ++ [
          # built-in BM25 tool_search disabled; use tool-search extension
          "-builtin:tool-search"
          "pi-ask-user"
          "pi-background-tasks"
          "pi-attachments"
          "pi-vcc"
          "pi-context-view"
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

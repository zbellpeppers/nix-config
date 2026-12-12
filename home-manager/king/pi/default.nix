{
  pkgs,
  ...
}:
{
  imports = [
    ./skills
    ./mcp.nix
    ./ai-memory
  ];

  # nixpkgs package (mkPackageOption default); self-maintained module archived
  # 2026-12-12 — pi-web bundles its own pi-coding-agent, terminal CLI tracks
  # nixpkgs instead.
  programs.pi-coding-agent = {
    enable = true;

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

      # Compaction is managed by pi-voluntary-compaction (VC) — the agent
      # drives checkpoint jumps instead of a third-party summarizer. Pi's
      # native compaction must stay OFF or the two flows compete (VC warns
      # "replaces built-in auto-compact"). VC defaults are tuned for
      # Qwen-family models (king = radiance/qwen); tune live via /vc.
      # (smart-compact removed 2026-12-12: auto-recall's per-message tool
      # churn invalidated its background-prepared summaries before reuse.)
      compaction = {
        enabled = false;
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
        "npm:pi-voluntary-compaction"
      ];
      extensions = (import ./extensions { }) ++ [
        # built-in BM25 tool_search disabled; semantic_tool_search is the
        # sole deferred-tool loader (see king/pi/extensions/semantic-tool-search)
        "-builtin:tool-search"
        "rpiv-ask-user-question"
        "pi-background-tasks"
        # in-repo: vendored tokenjuice pi extension (v0.11.3 `tokenjuice
        # install pi` output; result-replacement bash compaction only —
        # never rewrites commands). Replaces pi-rtk-optimizer (removed
        # 2026-12-12: live command rewriting + head-only truncation bricks).
        "${./tokenjuice/tokenjuice.js}"
        "pi-attachments"
        "pi-voluntary-compaction"
      ];
    };
  };

  # pi-markdown-preview launches a headless Chromium for browser/PDF preview;
  # its probe list has no vivaldi, so point it at the daily browser
  home.sessionVariables.PUPPETEER_EXECUTABLE_PATH = "${pkgs.vivaldi}/bin/vivaldi";
}

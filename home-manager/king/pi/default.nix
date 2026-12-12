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
              # Output cap (not window): 65536 covers long reviews. Must
              # stay below contextWindow — smart-compact's apply-time
              # revalidation reserves max(8192, maxTokens) headroom; with
              # maxTokens = contextWindow every prepared summary failed
              # as stale (2026-12-12).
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

      # pi-smart-compact: verified compaction + recoverable cleanup.
      # background strategy precomputes summaries at idle boundaries,
      # hiding compaction latency on the local GPU (precompact's niche,
      # built in — do not also install pi-precompact: competing
      # speculative summaries would double GPU spend).
      # settings.json is a store symlink: TUI edits don't persist, so
      # defaults live here. Gates: prep at 75% → apply at 80% (idle
      # boundaries); pi's native threshold (92.5% = window - reserveTokens)
      # is the backstop. Revalidation needs maxTokens < contextWindow and
      # discards a prepared summary once growth exceeds target*1.05.
      smartCompact = {
        autoTriggerStrategy = "background";
        prepareContextPercent = 75;
        # pendingTtlMs governs background-task reuse; pendingFingerprintTtlMs
        # only extends the foreground staged-summary slot (v10.9.0).
        pendingTtlMs = 1800000;
        pendingFingerprintTtlMs = 1800000;
        # ai-memory is the one memory store on this box; hide
        # smart-compact's local memory graph + its tool group.
        contextGraphEnabled = false;
      };

      # Off due to the usage of Voluntary Compaction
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
        "npm:pi-smart-compact"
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
        "pi-smart-compact"
      ];
    };
  };

  # pi-markdown-preview launches a headless Chromium for browser/PDF preview;
  # its probe list has no vivaldi, so point it at the daily browser
  home.sessionVariables.PUPPETEER_EXECUTABLE_PATH = "${pkgs.vivaldi}/bin/vivaldi";
}

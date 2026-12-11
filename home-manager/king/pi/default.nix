{
  pkgs,
  modules,
  ...
}:
{
  imports = [ ./skills ./mcp.nix ./ai-memory ];

  # self-maintained package — tracks upstream without waiting on nixpkgs
  programs.pi-coding-agent.package = pkgs.callPackage modules.pi-coding-agent { };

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
              contextWindow = 262144; # radiance max-model-len (2 full sessions in the KV pool)
              # Default 16384 truncated long subagent reviews; the fleet now
              # carries two full sessions, so a large output cap is safe.
              maxTokens = 262144;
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
      # defaults live here. Threshold default: minContextPercent 80.
      smartCompact = {
        autoTriggerStrategy = "background";
      };

      # Pi's own auto-compaction stays ON as a backstop: _checkCompaction
      # gates BOTH the threshold trigger and overflow recovery on `enabled`,
      # so off = a provider overflow error has no automatic recovery. Pi
      # fires at ~88% (reserveTokens = 12% of radiance's 262144 window);
      # smart-compact's 80% idle gate gets first chance, Pi's threshold is
      # the late net for long tool runs that reach no idle boundary.
      compaction = {
        enabled = true;
        reserveTokens = 31456;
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
        "npm:pi-smart-compact"
        "npm:pi-break"
        "npm:pi-rtk-optimizer"
        "npm:pi-attachments"
      ];
      extensions =
        (import ./extensions { inherit pkgs modules; })
        ++ [
          "rpiv-ask-user-question"
          "pi-background-tasks"
          "pi-smart-compact"
          "pi-break"
          "pi-rtk-optimizer"
          "pi-attachments"
        ];
    };
  };

  # pi-markdown-preview launches a headless Chromium for browser/PDF preview;
  # its probe list has no vivaldi, so point it at the daily browser
  home.sessionVariables.PUPPETEER_EXECUTABLE_PATH = "${pkgs.vivaldi}/bin/vivaldi";
}

{
  config,
  lib,
  pkgs,
  modules,
  inputs,
  ...
}:
{
  imports = [ ./skills ./mcp.nix ];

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

  # ai-memory pi extension: generated + patched in pi/ai-memory/ at build
  # time from the flake input (no committed copy). Pi auto-discovers the
  # deployed file in ~/.pi/agent/extensions/, so it is deliberately NOT in
  # the extensions list above.
  home.file.".pi/agent/extensions/ai-memory-pi.ts".source =
    # point at the file inside $out — linking the directory itself leaves a
    # directory at the extensions path, which pi's loader ignores (no memory tools)
    "${(import ./ai-memory { inherit pkgs lib inputs; })}/ai-memory-pi.ts";

  # Auth for the generated extension: out-of-store symlink to the user-scoped
  # aim_ key so the secret never enters the store and rotation needs no
  # rebuild.
  home.file.".local/share/ai-memory/auth-token".source =
    config.lib.file.mkOutOfStoreSymlink "/run/agenix/ai_memory_pi_key";
}

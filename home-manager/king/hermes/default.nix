{
  inputs,
  pkgs,
  ...
}: let
  system = pkgs.stdenv.hostPlatform.system;
  hermesPackage = inputs.hermes-agent.packages.${system}.default.override {version = "1.1.1";};
in {
  imports = [
    inputs.hermes-agent.homeManagerModules.default
    ./mcp.nix # MCP fleet (pi's servers, translated) — see mcp.nix
  ];

  # Needed for the home-manager module specifically
  programs.hermes-agent = {
    enable = true;
  };

  # Full key reference: ./docs/settings-reference.md (generated from v1.0.8 source; stale vs v1.1.1 — regenerate per release).
  services.hermes-agent = {
    enable = true;
    package = hermesPackage;
    gateway.enable = true;
    settings.webapp = {
      enabled = true;
      host = "127.0.0.1";
      port = 9120;
    };

    # Default workspace: sessions/terminal tools (and the gateway unit) start
    # here instead of $HOME. The module writes this to terminal.cwd.
    workingDirectory = "/home/zachary/nix-config";
    environmentFiles = ["/run/agenix/radiance_api_env"];

    hermesHomeFiles = {
      "SOUL.md" = ./homefiles/SOUL.md;
    };

    settings = {
      agent = {
        reasoning_effort = "xhigh";
        reasoning_overrides."radiance/muse" = "xhigh";
      };
      skills = {
        # 0 = never fire the automatic post-turn skill review; memory reviews
        # (memory.nudge_interval, default 10) keep running memory-only.
        creation_nudge_interval = 0;
      };
      model = {
        default = "muse";
        provider = "radiance";
      };
      providers.radiance = {
        base_url = "http://127.0.0.1:8000/v1";
        api_mode = "chat_completions";
        key_env = "RADIANCE_API_KEY";
        model = "muse"; # Let hermes auto-detect context-length
      };
    };
  };
}

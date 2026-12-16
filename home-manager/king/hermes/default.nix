{
  inputs,
  pkgs,
  ...
}: {
  imports = [
    inputs.hermes-agent.homeManagerModules.default
    ./ai-memory.nix
    ./mcp.nix
    ./plugins
    ./settings.nix
  ];

  programs.hermes-agent = {
    enable = true;
    desktop.enable = true;
  };

  services.hermes-agent = {
    enable = true;
    # The flake defaults the package version to "0.0.0"; pin the release.
    package = inputs.hermes-agent.packages.${pkgs.system}.default.override {
      version = "1.0.5";
    };
    gateway.enable = true;
    backend.mode = "dashboard";
    backend.port = 9119;

    # Hook payloads carry Path.cwd(), so events resolve
    # ~/nix-config/.ai-memory.toml (local marker → project pinning +
    # session-start briefing). Also renders terminal.cwd in config.yaml.
    workingDirectory = "/home/zachary/nix-config";

    # The gateway unit's curated PATH omits nix profiles; plugin-specific
    # binaries ride with their plugin file (rtk in plugins/rtk-rewrite.nix).
    extraPackages = with pkgs; [
      ripgrep
      fd
      gnumake
      gnupg # provides gpg — repo commit signing from gateway sessions (git invokes gpg from PATH)
    ];

    hermesHomeFiles."SOUL.md" = ./docs/SOUL.md;
    # Selected by display.skin in settings.nix.
    hermesHomeFiles."skins/dark-kanagawa.yaml" = ./skins/dark-kanagawa.yaml;

    environmentFiles = [
      "/run/agenix/hermes_env"
      # TRILIUM_API_KEY for the trilium MCP header (rendered at connect time).
      "/run/agenix/hermes_trilium_env"
    ];
  };
}

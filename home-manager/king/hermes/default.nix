{
  inputs,
  lib,
  pkgs,
  ...
}:
{
  imports = [
    inputs.hermes-agent.homeManagerModules.default
    ./ai-memory.nix
    ./mcp.nix
    ./plugins
    ./settings.nix
  ];

  # Upstream hardens the gateway/backend units with NoNewPrivileges=true,
  # under which sudo can never escalate — the NOPASSWD rules from
  # programs.nix-agent.privilegedAutomation would be unreachable. Lifting it
  # is necessary but not sufficient: the hermes gateway also self-sandboxes
  # into a user namespace (uid 0 unmapped), so activation stays human
  # (./rebuild.sh; AGENTS.md). Revert = delete these two lines +
  # privilegedAutomation in hosts/king/ai/nix-agent.nix.
  systemd.user.services.hermes-agent.Service.NoNewPrivileges = lib.mkForce false;
  systemd.user.services.hermes-backend.Service.NoNewPrivileges = lib.mkForce false;

  programs.hermes-agent = {
    enable = true;
    desktop.enable = true;
  };

  services.hermes-agent = {
    enable = true;
    # The flake defaults the package version to "0.0.0"; pin the release.
    package = inputs.hermes-agent.packages.${pkgs.system}.default.override {
      version = "1.0.0";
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
    ];

    hermesHomeFiles."SOUL.md" = ./docs/SOUL.md;
    # Selected by display.skin in settings.nix.
    hermesHomeFiles."skins/dark-kanagawa.yaml" = ./skins/dark-kanagawa.yaml;

    environmentFiles = [ "/run/agenix/hermes_env" ];
  };
}
# hermes-agent (NousResearch) — the box's personal agent.
# HM module from the hermes-agent flake input: user services, no root.
# Model: local radiance (OpenAI-compatible; loopback needs no auth).
# Long-term memory: ai-memory over HTTP MCP — the bearer is rendered at
# connect time from the process environment (${AI_MEMORY_TOKEN}, loaded from
# the agenix env file), so the token never enters the nix store.
# Attribution: the aim_ key is zachary's own user-scoped ai-memory account
# (restricted to his projects by design); hermes reuses it (see ai-memory.nix).
#
# Layout: root wiring only. settings.* -> settings.nix; plugin derivations +
# allow-list -> plugins/; MCP servers -> mcp.nix; ai-memory hooks ->
# ai-memory.nix.
{
  inputs,
  lib,
  pkgs,
  ...
}:
{
  imports = [
    inputs.hermes-agent.homeManagerModules.default
    ./ai-memory.nix # lifecycle hooks + routing skills from the ai-memory flake input
    ./mcp.nix # MCP server declarations
    ./plugins # plugin derivations + settings.plugins allow-list
    ./settings.nix # the settings block (everything except plugins.*)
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
    # Plugin-specific binaries live with their plugin file (rtk in
    # plugins/rtk-rewrite.nix).
    extraPackages = with pkgs; [
      ripgrep
      fd
      gnumake
    ];

    hermesHomeFiles."SOUL.md" = ./docs/SOUL.md;
    # TUI/desktop theme; selected by display.skin in settings.nix.
    hermesHomeFiles."skins/dark-kanagawa.yaml" = ./skins/dark-kanagawa.yaml;

    environmentFiles = [ "/run/agenix/hermes_env" ];
  };
}
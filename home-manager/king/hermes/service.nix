# How hermes RUNS on this box: the gateway unit (services.hermes-agent),
# the CLI/desktop program (programs.hermes-agent), and the bits that wire
# them to the rest of the system — packages on the unit's PATH, ragenix env
# files, and the mutable workspace.
#
# The app's own config lives in settings.nix; MCP servers in mcp.nix.
#
# Memory is ai-memory (a system service wired in via lifecycle hooks + an MCP
# server), NOT a hermes plugin or venv package — so there is no
# extraPythonPackages here and no memory dashboard unit.
{
  config,
  lib,
  pkgs,
  inputs,
  ...
}:
let
  # The sealed-venv package: base hermes (full variant) stamped with the real
  # release version (upstream reports 0.0.0). No extraPythonPackages — memory
  # lives in ai-memory, not the venv.
  hermesPackage = inputs.hermes-agent.packages."x86_64-linux".default.override {
    version = "0.23.6";
  };

  # The plugin registry (see plugins/default.nix).
  pluginDefs = import ./plugins { inherit lib pkgs; };
in
{
  services.hermes-agent = {
    enable = true;
    gateway.enable = true;
    package = hermesPackage;

    # extraPackages is the one channel reaching BOTH the user profile
    # (home.packages) and the gateway unit's curated PATH.
    extraPackages = with pkgs; [
      ripgrep
      fd
      gnumake
    ];

    environmentFiles = [
      "/run/agenix/radiance_api_env" # RADIANCE_API_KEY=***
      "/run/agenix/context7_api_env" # CONTEXT7_API_KEY=***
    ];

    # Mutable agent workspace — deliberately NOT in this repo; documents/ is
    # the source of truth, copied into the workspace on activation.
    workingDirectory = "${config.home.homeDirectory}/.hermes/workspace";
    hermesHomeFiles."SOUL.md" = ./docs/SOUL.md;

    # External plugins via the declarative path: each is a source tree
    # (plugin.yaml + __init__.py at root) symlinked into
    # $HERMES_HOME/plugins. One file each: ./plugins/<name>/default.nix
    # (see plugins/default.nix for the registry).
    extraPlugins = lib.attrValues (lib.mapAttrs (_: pluginDef: pluginDef.plugin) pluginDefs);
  };

  # Hermes CLI on the user PATH, sharing state (~/.hermes) with the gateway
  # user service.
  programs.hermes-agent = {
    enable = true;
    desktop.enable = true;
  };
}
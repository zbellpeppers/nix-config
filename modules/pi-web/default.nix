# pi-web (https://pi-web.dev) — Web UI / remote-first runtime for the Pi
# coding agent, as NixOS *user* services for zachary.
#
# Two services:
#   pi-web-sessiond  — session daemon; keeps pi sessions alive in workspaces,
#                      owns the PTY/terminal features
#   pi-web           — web/API gateway on 127.0.0.1:8504 (reach it over
#                      Tailscale or an SSH tunnel; do NOT expose publicly)
#
# Declarative config: the `services.pi-web.*` options below are rendered
# into a read-only JSON file consumed via PI_WEB_DEFAULTS_CONFIG. pi-web
# never writes to that file; writable overrides (Settings UI) still land in
# ~/.config/pi-web/config.json as usual.
#
# The derivation lives in ./pi-web.nix (see its header for upgrade steps).

{
  config,
  lib,
  pkgs,
  ...
}:

let
  cfg = config.services.pi-web;
  user = config.users.users.${cfg.user};
  # Read-only deployment defaults rendered from the options above.
  defaultsFile = pkgs.writeTextFile {
    name = "pi-web-defaults";
    destination = "/config/defaults.json";
    text = builtins.toJSON (
      {
        installationName = cfg.installationName;
        host = cfg.host;
        port = cfg.port;
        basePaths = cfg.basePaths;
      }
      # Only send the hostname policy when it was actually configured.
      // lib.optionalAttrs (cfg.allowedHosts != [ ]) {
        hostAccess = {
          mode = "restricted";
          hosts = cfg.allowedHosts;
        };
      }
    );
  };
  commonEnv = [
    "PI_WEB_RUNTIME=node"
    "PI_WEB_SKIP_VERSION_CHECK=1"
    "PI_WEB_DEFAULTS_CONFIG=${defaultsFile}/config/defaults.json"
    "PI_WEB_PI_PACKAGE_DIR=${cfg.piSdkDir}"
    # systemd user services run with a minimal PATH; sessiond spawns pi to
    # run sessions, so make sure the usual profile bins are reachable.
    "PATH=${lib.makeBinPath [ cfg.package pkgs.pi-coding-agent pkgs.git pkgs.bash pkgs.coreutils pkgs.findutils pkgs.gnused ]}"
  ];
in
{
  options.services.pi-web = {
    enable = lib.mkEnableOption "pi-web, the web UI for the Pi coding agent";
    package = lib.mkOption {
      type = lib.types.package;
      default = pkgs.callPackage ./pi-web.nix { };
      defaultText = lib.literalExpression "(pkgs.callPackage ./pi-web.nix { })";
      description = "The pi-web package to use.";
    };
    piSdkDir = lib.mkOption {
      type = lib.types.package;
      default = pkgs.callPackage ./pi-sdk.nix { };
      defaultText = lib.literalExpression "(pkgs.callPackage ./pi-sdk.nix { })";
      description = "Derivation whose store path is the Pi npm SDK package root (package.json named @earendil-works/pi-coding-agent). Passed to pi-web as PI_WEB_PI_PACKAGE_DIR.";
    };
    user = lib.mkOption {
      type = lib.types.str;
      default = "zachary";
      description = "User whose agent config (~/.pi/agent) pi-web runs with.";
    };
    installationName = lib.mkOption {
      type = lib.types.str;
      default = "king";
      description = "Machine name shown in the pi-web UI.";
    };
    host = lib.mkOption {
      type = lib.types.str;
      default = "127.0.0.1";
      description = "Bind address for the web/API gateway. Keep it loopback and reach it over Tailscale or an SSH tunnel.";
    };
    port = lib.mkOption {
      type = lib.types.port;
      default = 8504;
      description = "Port for the web/API gateway.";
    };
    basePaths = lib.mkOption {
      type = lib.types.listOf lib.types.path;
      default = [ ];
      description = "Base filesystem roots the pi-web file browser may access.";
    };
    allowedHosts = lib.mkOption {
      type = lib.types.listOf lib.types.str;
      default = [ ];
      description = "Hostname allowlist (hostAccess policy). Empty leaves pi-web's default behavior.";
    };
  };

  config = lib.mkIf cfg.enable {
    systemd.user.services = {
      pi-web-sessiond = {
        description = "pi-web session daemon";
        wantedBy = [ "default.target" ];
        after = [ "network.target" ];
        serviceConfig = {
          Type = "simple";
          Restart = "on-failure";
          RestartSec = "2s";
          Environment = commonEnv;
          ExecStart = "${lib.getExe' cfg.package "pi-web-sessiond"}";
        };
      };
      pi-web = {
        description = "pi-web web/API gateway";
        wantedBy = [ "default.target" ];
        after = [ "network.target" "pi-web-sessiond.service" ];
        wants = [ "pi-web-sessiond.service" ];
        serviceConfig = {
          Type = "simple";
          Restart = "on-failure";
          RestartSec = "2s";
          Environment =
            commonEnv
            ++ [
              "PI_WEB_HOST=${cfg.host}"
              "PI_WEB_PORT=${toString cfg.port}"
            ];
          ExecStart = "${lib.getExe' cfg.package "pi-web-server"}";
        };
      };
    };

    # Convenience: pi-web CLI (status/logs/restart/doctor) in the user env.
    users.users.${cfg.user}.packages = [ cfg.package ];
  };
}

# drm-colortemp — fixed DRM color temperature for COSMIC DE (wlr-gamma-control workaround).
# Config rendered via environment.etc — edit the options; daemon inotify-watches, switch applies live.
# See skill `drm-colortemp`.

{
  config,
  lib,
  pkgs,
  ...
}:

let
  cfg = config.services.drm-colortemp;

  confFile = pkgs.writeTextFile {
    name = "drm-colortemp-conf";
    destination = "/drm-colortemp.conf";
    text = ''
      # Rendered by NixOS — edit the services.drm-colortemp options.

      ${
        if cfg.devices != [ ] then
          lib.concatMapStrings (
            d: i: "DEVICE${toString (i + 1)}=\"${d}\"\n"
          )
          (lib.range 0 (lib.length cfg.devices - 1))
          cfg.devices
        else
          "# DEVICE auto-detection: no DEVICEn keys → all cards with active CRTCs.\n"
      }
      # day == night → scheduling never kicks in
      DAY_TEMP=${toString cfg.temperature}
      NIGHT_TEMP=${toString cfg.temperature}
      SUNSET_HOUR=20
      SUNRISE_HOUR=8
      MONITOR_TTY=${toString cfg.monitorTty}
      WARM_TTY=${toString cfg.warmTty}
      COOL_TTY=${toString cfg.coolTty}
      LOCATION=""
      CONNECTOR=""
      GAMMA_SIZE=0
      CHECK_INTERVAL=1
      VERBOSE=0
      NOTIFY_ENABLED=0
      NOTIFY_USER=""
      NOTIFY_MINUTES_BEFORE=5
    '';
  };
in
{
  options.services.drm-colortemp = {
    enable = lib.mkEnableOption "drm-colortemp, a fixed DRM color temperature for COSMIC DE";
    package = lib.mkOption {
      type = lib.types.package;
      default = pkgs.callPackage ./drm-colortemp.nix { };
      defaultText = lib.literalExpression "(pkgs.callPackage ./drm-colortemp.nix { })";
      description = "The drm-colortemp package to use.";
    };
    temperature = lib.mkOption {
      type = lib.types.ints.between 1000 10000;
      default = 2000;
      description = "Fixed color temperature in Kelvin to pin on all connected displays.";
    };
    monitorTty = lib.mkOption {
      type = lib.types.ints.positive;
      default = 1;
      description = "VT number running the graphical session (COSMIC on king is tty1).";
    };
    warmTty = lib.mkOption {
      type = lib.types.ints.positive;
      default = 2;
      description = "Pure TTY where the daemon applies the (night) temperature; SETGAMMA only succeeds while the compositor has released DRM master, i.e. on a TTY.";
    };
    coolTty = lib.mkOption {
      type = lib.types.ints.positive;
      default = 2;
      description = "Pure TTY where the daemon applies the (day) temperature; with a fixed temperature this equals warmTty.";
    };
    devices = lib.mkOption {
      type = lib.types.listOf lib.types.str;
      default = [ ];
      example = [ "/dev/dri/card1" ];
      description = "Explicit DRM devices (up to 8, DEVICE1..DEVICE8). Empty = auto-detect all cards with active CRTCs.";
    };
  };

  config = lib.mkIf cfg.enable {
    # Manual one-shot usage: sudo drm-colortemp -d /dev/dri/card1 -t 2000
    environment.systemPackages = [ cfg.package ];

    environment.etc."default/drm-colortemp.conf".source = "${confFile}/drm-colortemp.conf";

    # mirrors upstream hardening; char-drm covers all /dev/dri/*; tty0/console for VT_GETSTATE
    systemd.services.drm-colortemp = {
      description = "DRM Color Temperature Daemon";
      documentation = [ "https://github.com/jjo/drm-colortemp" ];
      wantedBy = [ "multi-user.target" ];
      after = [ "display-manager.service" ];
      wants = [ "display-manager.service" ];
      serviceConfig = {
        Type = "simple";
        ExecStart = "${lib.getExe cfg.package} --daemon";
        Restart = "on-failure";
        RestartSec = "5s";
        Environment = [ "RUST_LOG=info" ];

        NoNewPrivileges = true;
        ProtectSystem = "strict";
        ProtectHome = true;
        PrivateTmp = true;
        DeviceAllow = [
          "char-drm rw"
          "/dev/tty0 r"
          "/dev/console r"
        ];
      };
    };
  };
}

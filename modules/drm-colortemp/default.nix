# drm-colortemp (https://github.com/jjo/drm-colortemp) — DRM color temperature
# for COSMIC DE, as a system service.
#
# Workaround for COSMIC not implementing wlr-gamma-control-unstable-v1: the
# daemon watches for VT switches (when the compositor briefly releases DRM
# master) and re-applies the gamma LUT, so the temperature persists across
# Wayland sessions.
#
# We only use it to pin a fixed warm temperature: DAY_TEMP and NIGHT_TEMP
# are both set to `services.drm-colortemp.temperature`, so the daemon's
# day/night scheduling is a no-op.
#
# The rendered /etc/default/drm-colortemp.conf is written via
# environment.etc — edit the options, not the file. The daemon watches the
# directory with inotify, so `nixos-rebuild switch` applies changes live.
#
# The derivation lives in ./drm-colortemp.nix (see its header for upgrade
# steps).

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
      # Rendered by NixOS from services.drm-colortemp — edit the options,
      # not this file.

      ${
        if cfg.devices != [ ] then
          lib.concatMapStrings (
            d: i: "DEVICE${toString (i + 1)}=\"${d}\"\n"
          )
          (lib.range 0 (lib.length cfg.devices - 1))
          cfg.devices
        else
          # No DEVICEn keys → auto-detect all cards with active CRTCs.
          "# DEVICE auto-detection: no DEVICEn keys → all cards with active CRTCs.\n"
      }
      # Fixed ${toString cfg.temperature}K: day and night identical, so the
      # daemon's scheduling never kicks in.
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

    # Mirrors upstream scripts/drm-colortemp.service, including the
    # hardening. DeviceAllow=char-drm covers every /dev/dri/* (including
    # future renderD*); the tty0/console read access is required for
    # VT_GETSTATE (active VT detection).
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

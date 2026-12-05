{ modules, pkgs, ... }:
let
  settingsBackupDir = "/home/zachary/nix-config/desktop-envs/cosmic/cosmic-ctl-back";
in
{
  imports = [ modules."drm-colortemp" ];

  services = {
    displayManager.cosmic-greeter.enable = true;
    desktopManager.cosmic.enable = true;
    # system76-scheduler removed — CachyOS kernel ships its own scheduler
    # tuning. scx_bpfland unusable: zen4 build lacks /sys/kernel/sched_ext
    # (services.scx-loader on a kernel that exposes it).

    # pin fixed warm color temp on all displays
    drm-colortemp.enable = true;
  };

  environment.systemPackages = with pkgs; [
    simple-scan
    cosmic-ext-applet-weather
    cosmic-ext-applet-minimon
    cosmic-ext-ctl
  ];

  # snapshot COSMIC settings on activation
  system.activationScripts.cosmicSettingsSnapshot = ''
    export HOME="/home/zachary"
    mkdir -p "${settingsBackupDir}"
    ${pkgs.cosmic-ext-ctl}/bin/cosmic-ctl backup -x config "${settingsBackupDir}/cosmic-settings.json"
    if [ -f "${settingsBackupDir}/cosmic-settings.json" ]; then
      chown zachary:users "${settingsBackupDir}/cosmic-settings.json"
    fi
  '';
}

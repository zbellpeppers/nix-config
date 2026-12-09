{ modules, pkgs, ... }:
let
  # snapshot COSMIC settings on activation — outside the repo so the
  # machine-generated JSON never dirties the git tree (it lands in the
  # restic-backed ~/Desktop/All backup set instead)
  settingsBackupDir = "/home/zachary/Desktop/All/Cosmic-Settings";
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

  # night light for the COSMIC session: warms the screen by writing gamma
  # through cosmic-comp's own DRM master handle, so it works on tty1 where
  # drm-colortemp's SETGAMMA gets EACCES (compositor holds master). Warmth
  # slider reaches 1900K, so 2000K is in range (~98% of the track, warm end).
  programs.cosmic-ext-nightlight.enable = true;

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
      chown zachary:users "${settingsBackupDir}" "${settingsBackupDir}/cosmic-settings.json"
    fi
  '';
}

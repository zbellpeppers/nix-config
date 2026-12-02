{ modules, pkgs, ... }:
let
  # Live COSMIC settings are snapshotted here on every activation.
  settingsBackupDir = "/home/zachary/nix-config/desktop-envs/cosmic/cosmic-ctl-back";
in
{
  # Fixed warm color temperature workaround (declares services.drm-colortemp).
  imports = [ modules."drm-colortemp" ];

  services = {
    displayManager.cosmic-greeter.enable = true;
    desktopManager.cosmic.enable = true;
    system76-scheduler.enable = true;

    # Pin a fixed warm color temperature on all connected displays.
    drm-colortemp.enable = true;
  };

  environment.systemPackages = with pkgs; [
    simple-scan
    cosmic-ext-applet-weather
    cosmic-ext-applet-minimon
    cosmic-ext-ctl
  ];

  # Snapshot live COSMIC settings into the repo on every activation
  system.activationScripts.cosmicSettingsSnapshot = ''
    export HOME="/home/zachary"
    mkdir -p "${settingsBackupDir}"
    ${pkgs.cosmic-ext-ctl}/bin/cosmic-ctl backup -x config "${settingsBackupDir}/cosmic-settings.json"
    if [ -f "${settingsBackupDir}/cosmic-settings.json" ]; then
      chown zachary:users "${settingsBackupDir}/cosmic-settings.json"
    fi
  '';
}

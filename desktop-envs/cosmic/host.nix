{ modules, pkgs, ... }:
let
  # Live COSMIC settings are snapshotted here on every activation. A writable
  # path inside the repo (not a store path) so the backup can be committed and
  # diffed in git over time.
  settingsBackupDir = "/home/zachary/nix-config/desktop-envs/cosmic/cosmic-ctl-back";
in
{
  # Fixed warm color temperature workaround (declares services.drm-colortemp).
  imports = [ modules."drm-colortemp" ];

  services = {
    displayManager.cosmic-greeter.enable = true;
    desktopManager.cosmic.enable = true;
    system76-scheduler.enable = true;

    # Pin a fixed warm color temperature on all connected displays. A
    # workaround for COSMIC resetting gamma LUTs; the daemon re-applies the
    # LUT on every VT switch while the compositor releases DRM master.
    drm-colortemp.enable = true;
  };

  environment.systemPackages = with pkgs; [
    simple-scan
    cosmic-ext-applet-weather
    cosmic-ext-applet-minimon
    cosmic-ext-ctl
  ];

  # Snapshot live COSMIC settings into the repo on every activation so git
  # keeps a running diff of how your panel/theme/audio/settings change over
  # time. We back up the config dir only (-x config): the state dir holds
  # use-derived fields (last-opened settings page, edit history, current audio
  # device) that move without a real setting change and would clutter the diff.
  # cosmic-ctl reads dconf-backed settings without a running session; run it as
  # zachary (HOME) so it reads your settings, not root's, and hand the file back
  # to you so it stays yours to commit.
  system.activationScripts.cosmicSettingsSnapshot = ''
    export HOME="/home/zachary"
    mkdir -p "${settingsBackupDir}"
    ${pkgs.cosmic-ext-ctl}/bin/cosmic-ctl backup -x config "${settingsBackupDir}/cosmic-settings.json"
    if [ -f "${settingsBackupDir}/cosmic-settings.json" ]; then
      chown zachary:users "${settingsBackupDir}/cosmic-settings.json"
    fi
  '';
}

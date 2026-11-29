{ modules, pkgs, ... }:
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
}

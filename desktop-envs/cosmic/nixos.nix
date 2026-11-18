{ modules, ... }:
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
  programs.cosmic-nightlight.enable = true;
}

{pkgs, ...}: {
  services = {
    # oxwm is X11-only; SDDM in X11 mode (wayland.enable defaults off) so
    # the session list offers oxwm. Plasma stays the live desktop — this
    # fragment only takes effect with desktop = "oxwm".
    xserver.enable = true;
    displayManager.sddm.enable = true;
    xserver.windowManager.oxwm.enable = true;
  };

  # flatpak (hosts/king/flatpak) asserts on this; plasma6 sets it itself.
  xdg.portal = {
    enable = true;
    extraPortals = [pkgs.xdg-desktop-portal-gtk];
  };
}

{
  lib,
  pkgs,
  ...
}: {
  services = {
    # oxwm is X11-only; SDDM in X11 mode (wayland.enable defaults off) so
    # the session list offers oxwm. Plasma stays the live desktop — this
    # fragment only takes effect with desktop = "oxwm".
    xserver.enable = true;
    displayManager.sddm.enable = true;
    xserver.windowManager.oxwm.enable = true;
    # Match Plasma's kcminputrc PointerAcceleration=-0.100 (X11 default
    # 0.0 felt faster). Applies to all pointer devices at X start;
    # Plasma overrides it from its own config, so no-op there.
    xserver.config = lib.mkAfter ''
      Section "InputClass"
        Identifier "libinput pointer accel"
        MatchIsPointer "true"
        Option "AccelSpeed" "-0.1"
      EndSection
    '';
  };

  # flatpak (hosts/king/flatpak) asserts on this; plasma6 sets it itself.
  xdg.portal = {
    enable = true;
    extraPortals = [pkgs.xdg-desktop-portal-gtk];
  };
}

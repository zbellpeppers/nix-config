{
  lib,
  pkgs,
  ...
}: {
  # hyprlock (lock screen) authenticates via PAM service "hyprlock";
  # without a declared service PAM falls back to `other` (pam_deny)
  # and no password ever unlocks.
  security.pam.services.hyprlock.enable = true;

  # Thunar File Manager (XWayland)
  programs.thunar = {
    enable = true;
    plugins = with pkgs; [
      thunar-archive-plugin
      thunar-volman
    ];
  };

  programs.hyprland = {
    enable = true;
    xwayland.enable = true;
  };

  services = {
    # Hyprland is Wayland-native: greetd + tuigreet, same uid-1000 pin
    # as oxwm/sway, but no startx/xinit/X11 — tuigreet launches the
    # Hyprland session directly. Plasma/oxwm stay the live desktops —
    # this fragment only takes effect with desktop = "hyprland".
    greetd = {
      enable = true;
      useTextGreeter = true;
      settings.default_session.command = lib.concatStringsSep " " [
        (lib.getExe pkgs.tuigreet)
        "--time"
        "--remember"
        "--remember-session"
        "--user-menu"
        "--user-menu-min-uid 1000"
        "--user-menu-max-uid 1000"
      ];
    };
  };

  # Hyprland portal backend (replaces oxwm's gtk portal default).
  xdg.portal = {
    enable = true;
    extraPortals = [
      pkgs.xdg-desktop-portal-hyprland
      pkgs.xdg-desktop-portal-gtk
    ];
    config.common.default = ["hyprland"];
  };

  # Cursor: Simp1e Breeze at 24px (same as oxwm). Env vars are read
  # at client startup; no Xresources merge under greetd.
  environment = {
    systemPackages = with pkgs; [
      simp1e-cursors
    ];
    sessionVariables = {
      XCURSOR_THEME = "Simp1e-Breeze";
      XCURSOR_SIZE = "24";
      XDG_CURRENT_DESKTOP = "hyprland";
    };
  };
}

{
  lib,
  pkgs,
  ...
}: {
  # swaylock (lock-screen) authenticates via PAM service "swaylock";
  # without a declared service PAM falls back to `other` (pam_deny)
  # and no password ever unlocks.
  security.pam.services.swaylock.enable = true;

  # Thunar File Manager (XWayland)
  programs.thunar = {
    enable = true;
    plugins = with pkgs; [
      thunar-archive-plugin
      thunar-volman
    ];
  };

  services = {
    # Sway is Wayland-native: greetd + tuigreet (same as oxwm, but no
    # startx/xinit/X11 — tuigreet launches the sway .desktop directly).
    # programs.sway wires the xdg-desktop-portal-wlr backend.
    # Plasma stays the live desktop — this fragment only takes effect
    # with desktop = "sway".
    greetd = {
      enable = true;
      useTextGreeter = true;
      settings.default_session.command =
        # Only zachary (uid 1000) is selectable: the user menu is
        # pinned to uid 1000..1000, so queen (1001, SSH-only, no local
        # password) never appears. F3 picks the sway session once;
        # --remember-session keeps it afterwards.
        lib.concatStringsSep " " [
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

  programs.sway = {
    enable = true;
    xwayland.enable = true;
  };

  # Cursor: Simp1e Breeze variant at 32px (default is 24). Env vars
  # are read by the cursor theme at client startup; no Xresources merge
  # happens under greetd, so this is the reliable declarative route.
  environment = {
    systemPackages = with pkgs; [
      simp1e-cursors
    ];
    sessionVariables = {
      XCURSOR_THEME = "Simp1e-Breeze";
      XCURSOR_SIZE = "24";
      XDG_CURRENT_DESKTOP = "sway";
    };
  };
}

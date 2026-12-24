{pkgs, ...}: {
  # Upstream packages only; helper scripts and their deps live in
  # helpers/*.nix, thunar in thunar.nix.
  home.packages = with pkgs; [
    bottom # bar RAM/VRAM-block click target (binary: btm)
    rofi # Mod+S launcher (drun: history-sorted, fuzzy)
    picom # compositing (autostart)
    dunst # notifications (autostart)
    networkmanagerapplet # systray applet (autostart)
    redshift # constant 2000K via config.lua autostart
    pavucontrol # sink/source volume UI (dmenu)
    blueman # bluetooth manager + tray applet (autostart)
    xev # X11 keysym viewer (debug volume keys)
    geeqie # GTK image viewer (keyboard shortcuts, thumbnail list; Shift+P print via CUPS)
    simple-scan # SANE scanner frontend (Super+Shift+X; backend in hosts/king/printer; xsane needs GTK2, broken in nixpkgs)
  ];

  xdg.mimeApps = {
    enable = true;
    defaultApplications = {
      "image/png" = ["geeqie.desktop"];
      "image/jpeg" = ["geeqie.desktop"];
      "image/gif" = ["geeqie.desktop"];
      "image/webp" = ["geeqie.desktop"];
      "image/bmp" = ["geeqie.desktop"];
      "image/tiff" = ["geeqie.desktop"];
    };
  };
}

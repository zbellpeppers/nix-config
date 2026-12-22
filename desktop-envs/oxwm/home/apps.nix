{pkgs, ...}: {
  # Upstream packages only; helper scripts and their deps live in
  # helpers/*.nix, thunar in thunar.nix.
  home.packages = with pkgs; [
    bottom # bar RAM/VRAM-block click target (binary: btm)
    rofi # Mod+D launcher (drun: history-sorted, fuzzy)
    picom # compositing (autostart)
    dunst # notifications (autostart)
    networkmanagerapplet # systray applet (autostart)
    redshift # constant 2000K via config.lua autostart
    pavucontrol # sink/source volume UI (dmenu)
    blueman # bluetooth manager + tray applet (autostart)
    xev # X11 keysym viewer (debug volume keys)
    nsxiv # X11 image viewer (keyboard-first, thumbnail grid)
    simple-scan # SANE scanner frontend (Super+Shift+X; backend in hosts/king/printer; xsane needs GTK2, broken in nixpkgs)
  ];

  xdg.mimeApps = {
    enable = true;
    defaultApplications = {
      "image/png" = ["nsxiv.desktop"];
      "image/jpeg" = ["nsxiv.desktop"];
      "image/gif" = ["nsxiv.desktop"];
      "image/webp" = ["nsxiv.desktop"];
      "image/bmp" = ["nsxiv.desktop"];
      "image/tiff" = ["nsxiv.desktop"];
    };
  };
}

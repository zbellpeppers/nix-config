{pkgs, ...}: {
  # Upstream home packages. X11-only oxwm pieces dropped: picom
  # (Sway composites), redshift → gammastep, maim/xclip → grim/slurp.
  home.packages = with pkgs; [
    bottom # waybar RAM/VRAM click target (binary: btm)
    rofi # Mod+D launcher (drun: history-sorted, fuzzy; Wayland build)
    dunst # notifications (startup; Wayland-native, XWayland fallback)
    networkmanagerapplet # systray applet (startup)
    gammastep # constant 2000K (startup; redshift's Wayland fork)
    blueman # bluetooth manager + tray applet (startup)
    pavucontrol # sink/source volume UI
    grim # screenshot capture (drag-select, via slurp)
    slurp # screenshot region selection
    nsxiv # X11 image viewer (keyboard-first; via XWayland)
    simple-scan # SANE scanner frontend (Super+Shift+X; backend in hosts/king/printer)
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

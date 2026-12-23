{pkgs, ...}: {
  # Upstream home packages. X11-only oxwm pieces dropped: picom
  # (Hyprland composites), redshift -> gammastep, maim/xclip ->
  # grim/slurp/wl-copy, xev (no X11 keysyms). rofi 2.x is
  # Wayland-native, so Mod+D and the dmenu history helper are
  # unchanged.
  home.packages = with pkgs; [
    bottom # waybar RAM/VRAM click target (binary: btm)
    rofi # Mod+D launcher (drun: history-sorted, fuzzy)
    dunst # notifications (exec-once)
    networkmanagerapplet # systray applet (exec-once)
    gammastep # constant 2000K (exec-once; redshift's Wayland fork)
    blueman # bluetooth manager + tray applet (exec-once)
    pavucontrol # sink/source volume UI
    hyprpolkitagent # polkit agent (no SDDM/Plasma agent on Wayland)
    grim # screenshot capture (drag-select, via slurp)
    slurp # screenshot region selection
    wl-clipboard # clipboard for screenshot PNG
    nsxiv # image viewer (keyboard-first; via XWayland)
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

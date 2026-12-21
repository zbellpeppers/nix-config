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
  ];
}

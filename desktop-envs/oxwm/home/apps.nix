{pkgs, ...}: {
  # Upstream packages only; helper scripts and their deps live in
  # helpers/*.nix, thunar in thunar.nix.
  home.packages = with pkgs; [
    bottom # bar RAM/VRAM-block click target (binary: btm)
    rofi # Mod+S launcher (drun: history-sorted, fuzzy)
    picom # compositing (autostart)
    dunst # notifications (autostart)
    networkmanagerapplet # systray applet (autostart)
    gammastep # constant 2000K via autostart.lua (redshift removed from nixpkgs)
    pavucontrol # sink/source volume UI (dmenu)
    blueman # bluetooth manager + tray applet (autostart)
    xev # X11 keysym viewer (debug volume keys)
    geeqie # GTK image viewer (keyboard shortcuts, thumbnail list; Shift+P print via CUPS)
    simple-scan # SANE scanner frontend (Super+Shift+X; backend in hosts/king/printer; xsane needs GTK2, broken in nixpkgs)
  ];

  # oxwm has no default-app concept: this renders ~/.config/mimeapps.list,
  # which xdg-open/Thunar consult. Undeclared types fall back to the first
  # .desktop claiming the MimeType in XDG_DATA_DIRS — declare them all here.
  xdg.mimeApps = {
    enable = true;
    defaultApplications = {
      # Browser: Zen
      "text/html" = ["zen.desktop"];
      "text/xml" = ["zen.desktop"];
      "application/xhtml+xml" = ["zen.desktop"];
      "application/vnd.mozilla.xul+xml" = ["zen.desktop"];
      "x-scheme-handler/http" = ["zen.desktop"];
      "x-scheme-handler/https" = ["zen.desktop"];
      # Files
      "inode/directory" = ["thunar.desktop"];
      # Text: Zed
      "text/plain" = ["dev.zed.Zed.desktop"];
      # Documents: ONLYOFFICE
      "application/pdf" = ["onlyoffice-desktopeditors.desktop"];
      "application/msword" = ["onlyoffice-desktopeditors.desktop"];
      "application/vnd.openxmlformats-officedocument.wordprocessingml.document" = ["onlyoffice-desktopeditors.desktop"];
      "application/vnd.openxmlformats-officedocument.spreadsheetml.sheet" = ["onlyoffice-desktopeditors.desktop"];
      "application/vnd.openxmlformats-officedocument.presentationml.presentation" = ["onlyoffice-desktopeditors.desktop"];
      "application/vnd.oasis.opendocument.text" = ["onlyoffice-desktopeditors.desktop"];
      "application/vnd.oasis.opendocument.spreadsheet" = ["onlyoffice-desktopeditors.desktop"];
      "application/vnd.oasis.opendocument.presentation" = ["onlyoffice-desktopeditors.desktop"];
      "application/rtf" = ["onlyoffice-desktopeditors.desktop"];
      "application/epub+zip" = ["onlyoffice-desktopeditors.desktop"];
      # Media: VLC
      "audio/mpeg" = ["vlc.desktop"];
      "audio/ogg" = ["vlc.desktop"];
      "audio/flac" = ["vlc.desktop"];
      "audio/opus" = ["vlc.desktop"];
      "audio/mp4" = ["vlc.desktop"];
      "video/mp4" = ["vlc.desktop"];
      "video/x-matroska" = ["vlc.desktop"];
      "video/webm" = ["vlc.desktop"];
      "video/avi" = ["vlc.desktop"];
      "video/x-msvideo" = ["vlc.desktop"];
      "video/mpeg" = ["vlc.desktop"];
      "video/quicktime" = ["vlc.desktop"];
      # Images: Geeqie (desktop id is org.geeqie.Geeqie, not geeqie)
      "image/png" = ["org.geeqie.Geeqie.desktop"];
      "image/jpeg" = ["org.geeqie.Geeqie.desktop"];
      "image/gif" = ["org.geeqie.Geeqie.desktop"];
      "image/webp" = ["org.geeqie.Geeqie.desktop"];
      "image/bmp" = ["org.geeqie.Geeqie.desktop"];
      "image/tiff" = ["org.geeqie.Geeqie.desktop"];
    };
  };
}

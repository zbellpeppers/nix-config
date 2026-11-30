# scalpel (https://github.com/scalpelpoe/scalpel) — Path of Exile's First
# Fourth-Party Tool.
#
# How to update:
#   1. Bump `version`.
#   2. Run modules/scalpel/update-hashes.xsh — fetches the AppImage hash
#      (nix-prefetch-url, no build) and writes it back.
#   3. Watch for: desktop file / icon paths in extraInstallCommands and the
#      AppImage layout.

{
  lib,
  appimageTools,
  fetchurl,
}:
let
  pname = "scalpel";
  version = "1.0.7";

  src = fetchurl {
    url = "https://github.com/scalpelpoe/scalpel/releases/download/v${version}/Scalpel.AppImage";
    hash = "sha256-WyLajsf70MPaum4lvzB7c/tq1/Oy/FtRPv0HYpVwRws=";
  };

  appimageContents = appimageTools.extract { inherit pname version src; };
in
appimageTools.wrapType2 {
  inherit pname version src;

  # Verified 2026-11-09 by disassembling the 1.0.5 AppImage
  # (Electron 32.3.3 / Chromium 128) with readelf NEEDED + ldd:
  #
  # The main binary links directly against:
  # glib (glib/gobject/gio), nss (nss3/nssutil3/smime3), nspr, dbus,
  # atk, at-spi2-atk (atk-bridge), at-spi2-core (atspi), cups, libdrm,
  # gtk3, pango, cairo, X11/Xcomposite/Xdamage/Xext/Xfixes/Xrandr,
  # gbm (mesa), expat, xcb and xkbcommon.
  #
  # The AppImage bundles its own copies of libnotify, libXtst, libXss,
  # libappindicator, libindicator, libgconf, libEGL, libGLESv2,
  # libffmpeg and the Vulkan loader, so those do NOT need to come from
  # Nix. libuuid, libxkbfile, libxshmfence and systemd (libudev) are
  # not linked at all.
  #
  # Tray icon note: Electron dlopens the bundled libappindicator for
  # appindicator-based tray icons; that path would additionally need
  # pkgs.gtk2 (libgtk-x11-2.0) and pkgs.libdbusmenu-gtk3. They are
  # intentionally omitted because gtk2 is flagged as broken in current
  # nixpkgs (NixOS 27.05 migration, nixpkgs#410814); without them the
  # tray falls back to the bundled XEmbed implementation (libXtst).
  extraPkgs = pkgs: [
    pkgs.glib
    pkgs.gtk3
    pkgs.nss
    pkgs.nspr
    pkgs.alsa-lib
    pkgs.at-spi2-atk
    pkgs.at-spi2-core
    pkgs.atk
    pkgs.cairo
    pkgs.pango
    pkgs.cups
    pkgs.dbus
    pkgs.expat
    pkgs.libdrm
    pkgs.libxkbcommon
    pkgs.mesa # libgbm
    pkgs.libX11
    pkgs.libXcomposite
    pkgs.libXdamage
    pkgs.libXext
    pkgs.libXfixes
    pkgs.libXrandr
    pkgs.libxcb
  ];

  extraInstallCommands = ''
    # Install the desktop file and icon
    install -m 444 -D ${appimageContents}/${pname}.desktop $out/share/applications/${pname}.desktop
    install -m 444 -D ${appimageContents}/usr/share/icons/hicolor/256x256/apps/${pname}.png \
      $out/share/icons/hicolor/256x256/apps/${pname}.png

    # Fix the Desktop File Exec command (AppImage's own Exec uses AppRun --no-sandbox %U)
    substituteInPlace $out/share/applications/${pname}.desktop \
      --replace 'Exec=AppRun --no-sandbox %U' 'Exec=${pname} --ozone-platform=x11 --no-sandbox %U'
  '';

  meta = {
    description = "Path of Exile's First Fourth-Party Tool";
    homepage = "https://github.com/scalpelpoe/scalpel";
    license = lib.licenses.agpl3Only;
    platforms = [ "x86_64-linux" ];
    mainProgram = "scalpel";
  };
}

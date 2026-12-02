# scalpel (https://github.com/scalpelpoe/scalpel) — Path of Exile's First
# Fourth-Party Tool. See skill `scalpel` for update steps and the verified
# extraPkgs rationale (incl. the tray icon / gtk2 note).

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

  # What the AppImage's main binary links directly (verified 2026-11-09 with
  # readelf/ldd); bundled libs are not needed from Nix.
  # Full analysis + tray icon note: skill `scalpel`.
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
